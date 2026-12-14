import AVFoundation
import AudioToolbox
import CoreLocation
import CoreMotion
import Flutter
import MessageUI
import QuickLook
import UIKit
import UniformTypeIdentifiers
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var safety: SafetyChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      safety = SafetyChannel(controller: controller)
    }
    // Notifications locales (échéances du carnet) affichées même appli ouverte.
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

/// Équivalent iOS du canal Android "caraudit/safety" (MainActivity.java) et du
/// flux "caraudit/accel". Ce qu'iOS interdit (SMS envoyé sans l'utilisateur,
/// photos sans aperçu, surveillance appli fermée) renvoie « non disponible » :
/// l'application Dart passe alors par la voie manuelle (composeur, partage).
final class SafetyChannel: NSObject, FlutterStreamHandler, CLLocationManagerDelegate,
  UIDocumentPickerDelegate, MFMessageComposeViewControllerDelegate,
  QLPreviewControllerDataSource
{
  private weak var controller: FlutterViewController?
  private let channel: FlutterMethodChannel
  private let accel: FlutterEventChannel
  private let motion = CMMotionManager()

  private var locationManager: CLLocationManager?
  private var pendingLocation: FlutterResult?
  private var locationTimer: Timer?

  private var pendingFile: FlutterResult?
  private var recorder: AVAudioRecorder?
  private var recordStarted: Date?
  private var player: AVAudioPlayer?
  private var ringTimer: Timer?
  private var previewURL: URL?

  private static let maxFile = 25 * 1024 * 1024

  init(controller: FlutterViewController) {
    self.controller = controller
    channel = FlutterMethodChannel(
      name: "caraudit/safety", binaryMessenger: controller.binaryMessenger)
    accel = FlutterEventChannel(
      name: "caraudit/accel", binaryMessenger: controller.binaryMessenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(FlutterMethodNotImplemented)
        return
      }
      self.handle(call, result)
    }
    accel.setStreamHandler(self)
  }

  // MARK: - Méthodes

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "dial":
      let n = (args["number"] as? String ?? "").filter { "+0123456789".contains($0) }
      result(open("tel:\(n)"))
    case "sms":
      composeSms(to: args["number"] as? String, body: args["body"] as? String ?? "", result)
    case "sendSms":
      // iOS n'autorise pas l'envoi d'un SMS sans que l'utilisateur appuie sur
      // « Envoyer » : on ouvre la fenêtre SMS pré-remplie.
      composeSms(to: args["number"] as? String, body: args["body"] as? String ?? "") { ok in
        result((ok as? Bool) == true ? "sent" : "error")
      }
    case "share":
      share(text: args["text"] as? String, files: args["files"] as? [String] ?? [], result)
    case "whatsapp":
      let files = args["files"] as? [String] ?? []
      let text = args["text"] as? String ?? ""
      if files.isEmpty,
        let q = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
        let u = URL(string: "whatsapp://send?text=\(q)"),
        UIApplication.shared.canOpenURL(u)
      {
        UIApplication.shared.open(u)
        result(true)
      } else {
        share(text: text, files: files, result)
      }
    case "openUrl":
      let u = args["url"] as? String ?? ""
      result((u.hasPrefix("https://") || u.hasPrefix("tel:")) && open(u))
    case "openMedia":
      openMedia(args, result)
    case "pickFile":
      pickFile(mime: args["mime"] as? String, result)
    case "videoInfo":
      videoInfo(path: args["path"] as? String, result)
    case "location":
      location(result)
    case "notifPermission":
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) {
        ok, _ in DispatchQueue.main.async { result(ok) }
      }
    case "scheduleReminder":
      scheduleReminder(args, result)
    case "cancelReminder":
      if let id = args["id"] {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
          withIdentifiers: ["reminder_\(id)"])
      }
      result(true)
    case "recStart":
      recStart(result)
    case "recStop":
      result(recStop(cancel: false))
    case "recCancel":
      _ = recStop(cancel: true)
      result(true)
    case "playAudio":
      result(playAudio((args["bytes"] as? FlutterStandardTypedData)?.data))
    case "stopAudio":
      player?.stop()
      player = nil
      result(true)
    case "ringStart":
      ringStart()
      result(true)
    case "ringStop", "callEnded":
      ringStop()
      result(true)
    case "sosPermissions":
      // Position seulement : iOS ne donne ni l'envoi de SMS ni la caméra
      // sans aperçu.
      requestLocationPermission()
      result(["location": locationAllowed()])
    case "fullScreenAllowed", "batteryOptimized":
      result(call.method == "fullScreenAllowed")
    case "openFullScreenSettings", "batterySettings":
      result(open(UIApplication.openSettingsURLString))
    case "sosConfigure", "sosTestBackground":
      // Pas de surveillance appli fermée sur iPhone (interdite par iOS).
      result(false)
    case "capturePhotos":
      result([String]())
    case "jingle":
      result(true)
    default:
      // captureRear… : le code Dart se replie sur image_picker.
      result(FlutterMethodNotImplemented)
    }
  }

  @discardableResult
  private func open(_ s: String) -> Bool {
    guard let u = URL(string: s), UIApplication.shared.canOpenURL(u) else { return false }
    UIApplication.shared.open(u)
    return true
  }

  private func top() -> UIViewController? {
    var c: UIViewController? = controller
    while let p = c?.presentedViewController { c = p }
    return c
  }

  // MARK: - SMS

  private var smsResult: FlutterResult?

  private func composeSms(to: String?, body: String, _ result: @escaping FlutterResult) {
    guard MFMessageComposeViewController.canSendText() else {
      let n = (to ?? "").filter { "+0123456789".contains($0) }
      let b = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
      result(open("sms:\(n)&body=\(b)"))
      return
    }
    let vc = MFMessageComposeViewController()
    if let to = to, !to.isEmpty { vc.recipients = [to] }
    vc.body = body
    vc.messageComposeDelegate = self
    smsResult = result
    top()?.present(vc, animated: true)
  }

  func messageComposeViewController(
    _ c: MFMessageComposeViewController, didFinishWith r: MessageComposeResult
  ) {
    c.dismiss(animated: true)
    smsResult?(r == .sent)
    smsResult = nil
  }

  // MARK: - Partage et fichiers

  private func share(text: String?, files: [String], _ result: @escaping FlutterResult) {
    var items: [Any] = []
    if let t = text, !t.isEmpty { items.append(t) }
    for f in files where FileManager.default.fileExists(atPath: f) {
      items.append(URL(fileURLWithPath: f))
    }
    guard !items.isEmpty, let top = top() else {
      result(false)
      return
    }
    let vc = UIActivityViewController(activityItems: items, applicationActivities: nil)
    // iPad : la feuille de partage doit être ancrée.
    vc.popoverPresentationController?.sourceView = top.view
    vc.popoverPresentationController?.sourceRect = CGRect(
      x: top.view.bounds.midX, y: top.view.bounds.midY, width: 1, height: 1)
    top.present(vc, animated: true)
    result(true)
  }

  private func openMedia(_ args: [String: Any], _ result: @escaping FlutterResult) {
    guard let data = (args["bytes"] as? FlutterStandardTypedData)?.data,
      let name = args["name"] as? String,
      name.range(of: "^[A-Za-z0-9_.-]{1,80}$", options: .regularExpression) != nil
    else {
      result(false)
      return
    }
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("media")
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let url = dir.appendingPathComponent(name)
    do {
      try data.write(to: url)
    } catch {
      result(false)
      return
    }
    previewURL = url
    let ql = QLPreviewController()
    ql.dataSource = self
    top()?.present(ql, animated: true)
    result(true)
  }

  func numberOfPreviewItems(in controller: QLPreviewController) -> Int {
    previewURL == nil ? 0 : 1
  }

  func previewController(_ controller: QLPreviewController, previewItemAt index: Int)
    -> QLPreviewItem
  {
    previewURL! as NSURL
  }

  private func pickFile(mime: String?, _ result: @escaping FlutterResult) {
    pendingFile?(nil)
    pendingFile = result
    var types: [UTType] = [.pdf]
    if let m = mime, m != "application/pdf" {
      types = m.hasSuffix("/*")
        ? [UTType(mimeType: m.replacingOccurrences(of: "/*", with: "/x")) ?? .data, .data]
        : [UTType(mimeType: m) ?? .data]
    }
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
    picker.delegate = self
    top()?.present(picker, animated: true)
  }

  func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let r = pendingFile else { return }
    pendingFile = nil
    guard let url = urls.first else {
      r(nil)
      return
    }
    var out: [String: Any] = ["name": url.lastPathComponent]
    let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
    if size > SafetyChannel.maxFile {
      out["tooLarge"] = true
      r(out)
      return
    }
    if let d = try? Data(contentsOf: url) {
      out["bytes"] = FlutterStandardTypedData(bytes: d)
    }
    r(out)
  }

  func documentPickerWasCancelled(_ c: UIDocumentPickerViewController) {
    pendingFile?(nil)
    pendingFile = nil
  }

  private func videoInfo(path: String?, _ result: @escaping FlutterResult) {
    guard let p = path else {
      result(nil)
      return
    }
    DispatchQueue.global(qos: .userInitiated).async {
      let asset = AVURLAsset(url: URL(fileURLWithPath: p))
      var out: [String: Any] = [
        "durationMs": Int(CMTimeGetSeconds(asset.duration) * 1000)
      ]
      let gen = AVAssetImageGenerator(asset: asset)
      gen.appliesPreferredTrackTransform = true
      gen.maximumSize = CGSize(width: 480, height: 480)
      if let cg = try? gen.copyCGImage(at: CMTime(seconds: 0.5, preferredTimescale: 600),
        actualTime: nil),
        let jpg = UIImage(cgImage: cg).jpegData(compressionQuality: 0.8)
      {
        out["thumb"] = FlutterStandardTypedData(bytes: jpg)
        out["width"] = cg.width
        out["height"] = cg.height
      }
      DispatchQueue.main.async { result(out) }
    }
  }

  // MARK: - Position

  private func locationAllowed() -> Bool {
    let s = CLLocationManager().authorizationStatus
    return s == .authorizedWhenInUse || s == .authorizedAlways
  }

  private func requestLocationPermission() {
    if locationManager == nil {
      locationManager = CLLocationManager()
      locationManager?.delegate = self
    }
    if locationManager?.authorizationStatus == .notDetermined {
      locationManager?.requestWhenInUseAuthorization()
    }
  }

  private func location(_ result: @escaping FlutterResult) {
    guard CLLocationManager.locationServicesEnabled() else {
      result(["error": "disabled"])
      return
    }
    pendingLocation?(["error": "timeout"])
    pendingLocation = result
    requestLocationPermission()
    let s = locationManager?.authorizationStatus ?? .notDetermined
    if s == .denied || s == .restricted {
      finishLocation(["error": "denied"])
      return
    }
    locationManager?.desiredAccuracy = kCLLocationAccuracyBest
    if s != .notDetermined { locationManager?.requestLocation() }
    locationTimer?.invalidate()
    locationTimer = Timer.scheduledTimer(withTimeInterval: 12, repeats: false) { [weak self] _ in
      self?.finishLocation(["error": "timeout"])
    }
  }

  private func finishLocation(_ m: [String: Any]) {
    locationTimer?.invalidate()
    locationTimer = nil
    pendingLocation?(m)
    pendingLocation = nil
  }

  func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
    guard pendingLocation != nil else { return }
    switch m.authorizationStatus {
    case .authorizedWhenInUse, .authorizedAlways: m.requestLocation()
    case .denied, .restricted: finishLocation(["error": "denied"])
    default: break
    }
  }

  func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
    guard let l = locs.last else { return }
    finishLocation([
      "lat": l.coordinate.latitude,
      "lng": l.coordinate.longitude,
      "accuracy": l.horizontalAccuracy,
      "time": Int(l.timestamp.timeIntervalSince1970 * 1000),
    ])
  }

  func locationManager(_ m: CLLocationManager, didFailWithError e: Error) {
    if (e as? CLError)?.code == .denied {
      finishLocation(["error": "denied"])
    } else if (e as? CLError)?.code != .locationUnknown {
      finishLocation(["error": "unavailable"])
    }
  }

  // MARK: - Rappels (échéances du carnet)

  private func scheduleReminder(_ args: [String: Any], _ result: @escaping FlutterResult) {
    guard let id = args["id"], let at = args["at"] as? NSNumber else {
      result(false)
      return
    }
    let date = Date(timeIntervalSince1970: at.doubleValue / 1000)
    guard date > Date() else {
      result(false)
      return
    }
    let content = UNMutableNotificationContent()
    content.title = args["title"] as? String ?? "CarAudit365"
    content.body = args["body"] as? String ?? ""
    content.sound = .default
    let comps = Calendar.current.dateComponents(
      [.year, .month, .day, .hour, .minute], from: date)
    let req = UNNotificationRequest(
      identifier: "reminder_\(id)", content: content,
      trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
    UNUserNotificationCenter.current().add(req) { err in
      DispatchQueue.main.async { result(err == nil) }
    }
  }

  // MARK: - Messages vocaux

  private func recStart(_ result: @escaping FlutterResult) {
    let session = AVAudioSession.sharedInstance()
    session.requestRecordPermission { [weak self] granted in
      DispatchQueue.main.async {
        guard granted, let self = self else {
          result(false)
          return
        }
        do {
          try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
          try session.setActive(true)
          let url = FileManager.default.temporaryDirectory.appendingPathComponent(
            "voice_\(Int(Date().timeIntervalSince1970 * 1000)).m4a")
          let r = try AVAudioRecorder(
            url: url,
            settings: [
              AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
              AVSampleRateKey: 44100,
              AVNumberOfChannelsKey: 1,
              AVEncoderBitRateKey: 64000,
            ])
          guard r.record() else {
            result(false)
            return
          }
          self.recorder = r
          self.recordStarted = Date()
          result(true)
        } catch {
          result(false)
        }
      }
    }
  }

  private func recStop(cancel: Bool) -> [String: Any]? {
    guard let r = recorder else { return nil }
    r.stop()
    recorder = nil
    let ms = Int(Date().timeIntervalSince(recordStarted ?? Date()) * 1000)
    if cancel || ms < 700 {
      try? FileManager.default.removeItem(at: r.url)
      return nil
    }
    return ["path": r.url.path, "ms": ms]
  }

  private func playAudio(_ data: Data?) -> Bool {
    guard let d = data else { return false }
    do {
      try AVAudioSession.sharedInstance().setCategory(.playback)
      try AVAudioSession.sharedInstance().setActive(true)
      player?.stop()
      player = try AVAudioPlayer(data: d)
      return player?.play() ?? false
    } catch {
      return false
    }
  }

  // MARK: - Sonnerie des appels

  private func ringStart() {
    ringStop()
    let tick = {
      AudioServicesPlaySystemSound(1005)
      AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
    }
    tick()
    ringTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: true) { _ in tick() }
  }

  private func ringStop() {
    ringTimer?.invalidate()
    ringTimer = nil
  }

  // MARK: - Accéléromètre (détection de chute, appli ouverte)

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    guard motion.isAccelerometerAvailable else { return nil }
    motion.accelerometerUpdateInterval = 1.0 / 50.0
    motion.startAccelerometerUpdates(to: .main) { data, _ in
      guard let a = data?.acceleration else { return }
      // CoreMotion donne des g ; Android (et le code Dart) attend des m/s².
      events(sqrt(a.x * a.x + a.y * a.y + a.z * a.z) * 9.81)
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    motion.stopAccelerometerUpdates()
    return nil
  }
}
