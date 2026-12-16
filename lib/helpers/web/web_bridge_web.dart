import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

class WebBridge {
  /// Ouvre une adresse (https, tel:, sms:, mailto:, wa.me…).
  static bool open(String url, {bool newTab = true}) {
    final external = url.startsWith('http');
    if (newTab && external) {
      web.window.open(url, '_blank', 'noopener');
    } else {
      web.window.location.href = url;
    }
    return true;
  }

  /// Feuille de partage du navigateur (téléphone), sinon copie du texte.
  static Future<bool> share(String text) async {
    try {
      await web.window.navigator.share(web.ShareData(text: text)).toDart;
      return true;
    } catch (_) {
      try {
        await web.window.navigator.clipboard.writeText(text).toDart;
        return true;
      } catch (_) {
        return false;
      }
    }
  }

  /// Télécharge un fichier (rapport PDF, facture…).
  static bool download(List<int> bytes, String name, String mime) {
    final blob = web.Blob(
        [Uint8List.fromList(bytes).toJS].toJS, web.BlobPropertyBag(type: mime));
    final url = web.URL.createObjectURL(blob);
    final a = web.HTMLAnchorElement()
      ..href = url
      ..download = name;
    web.document.body?.append(a);
    a.click();
    a.remove();
    Timer(const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
    return true;
  }

  /// Position GPS du navigateur (demande l'autorisation).
  static Future<Map<String, dynamic>?> location() {
    final done = Completer<Map<String, dynamic>?>();
    try {
      web.window.navigator.geolocation.getCurrentPosition(
        ((web.GeolocationPosition p) {
          done.complete({
            'lat': p.coords.latitude,
            'lng': p.coords.longitude,
            'accuracy': p.coords.accuracy,
            'time': p.timestamp,
          });
        }).toJS,
        ((web.GeolocationPositionError e) {
          done.complete({
            'error': switch (e.code) {
              1 => 'denied',
              3 => 'timeout',
              _ => 'unavailable'
            }
          });
        }).toJS,
        web.PositionOptions(enableHighAccuracy: true, timeout: 20000),
      );
    } catch (_) {
      done.complete({'error': 'unavailable'});
    }
    return done.future;
  }

  /// Choix d'un fichier sur l'ordinateur ou le téléphone.
  static Future<({String name, Uint8List bytes})?> pickFile(String accept) {
    final done = Completer<({String name, Uint8List bytes})?>();
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = accept;
    input.onchange = ((web.Event _) {
      final f = input.files?.item(0);
      if (f == null) {
        done.complete(null);
        return;
      }
      f.arrayBuffer().toDart.then((b) {
        done.complete((name: f.name, bytes: b.toDart.asUint8List()));
      }, onError: (_) => done.complete(null));
    }).toJS;
    input.click();
    return done.future;
  }

  // --------------------------------------------- Lecture de texte (OCR)
  static Future<void>? _tesseract;

  static Future<void> _loadTesseract() => _tesseract ??= () {
        final done = Completer<void>();
        final script = web.HTMLScriptElement()
          ..src =
              'https://cdn.jsdelivr.net/npm/tesseract.js@5.1.1/dist/tesseract.min.js'
          ..async = true;
        script.onload = ((web.Event _) => done.complete()).toJS;
        script.onerror = ((web.Event _) {
          _tesseract = null;
          done.completeError(StateError('tesseract'));
        }).toJS;
        web.document.head!.append(script);
        return done.future;
      }();

  /// Texte d'une photo (Tesseract.js, dans le navigateur ; « eng » ou « ara »).
  static Future<String> ocr(String imageUrl, String lang) async {
    await _loadTesseract();
    final t = globalContext['Tesseract'] as JSObject;
    final res = await (t.callMethod<JSPromise<JSObject>>(
            'recognize'.toJS, imageUrl.toJS, lang.toJS))
        .toDart;
    final data = res['data'] as JSObject;
    return (data['text'] as JSString?)?.toDart ?? '';
  }

  /// Lit un son (adresse « data: » ou https).
  static void playAudio(String url) {
    web.HTMLAudioElement()
      ..src = url
      ..play();
  }

  // ------------------------------------------- Son du moteur (micro, WAV)
  static web.AudioContext? _ctx;
  static web.MediaStream? _stream;
  static web.ScriptProcessorNode? _proc;
  static final List<Float32List> _chunks = [];
  static double _level = 0;
  static bool _running = false;
  static Timer? _maxTimer;

  /// Démarre le micro du navigateur (autorisation demandée).
  static Future<bool> recStart(int maxSeconds) async {
    await recStop(true);
    try {
      final stream = await web.window.navigator.mediaDevices
          .getUserMedia(web.MediaStreamConstraints(audio: true.toJS))
          .toDart;
      final ctx = web.AudioContext();
      final src = ctx.createMediaStreamSource(stream);
      final proc = ctx.createScriptProcessor(4096, 1, 1);
      _chunks.clear();
      proc.onaudioprocess = ((web.AudioProcessingEvent e) {
        if (!_running) return;
        final data = e.inputBuffer.getChannelData(0).toDart;
        _chunks.add(Float32List.fromList(data));
        var peak = 0.0;
        for (final v in data) {
          final a = v.abs();
          if (a > peak) peak = a;
        }
        _level = peak.clamp(0.0, 1.0);
      }).toJS;
      src.connect(proc);
      proc.connect(ctx.destination);
      _ctx = ctx;
      _stream = stream;
      _proc = proc;
      _running = true;
      _maxTimer = Timer(Duration(seconds: maxSeconds), () => _running = false);
      return true;
    } catch (_) {
      return false;
    }
  }

  static ({double level, bool running}) recLevel() =>
      (level: _running ? _level : 0.0, running: _running);

  /// Arrête le micro et renvoie un WAV 16 kHz mono (comme sur Android).
  static Future<({Uint8List wav, int ms})?> recStop(bool cancel) async {
    final ctx = _ctx;
    final rate = ctx?.sampleRate ?? 48000;
    _running = false;
    _maxTimer?.cancel();
    _proc?.disconnect();
    final tracks = _stream?.getTracks().toDart ?? const [];
    for (final t in tracks) {
      t.stop();
    }
    if (ctx != null) {
      try {
        await ctx.close().toDart;
      } catch (_) {}
    }
    _ctx = null;
    _stream = null;
    _proc = null;
    if (cancel || _chunks.isEmpty) {
      _chunks.clear();
      return null;
    }
    final total = _chunks.fold<int>(0, (n, c) => n + c.length);
    final all = Float32List(total);
    var o = 0;
    for (final c in _chunks) {
      all.setAll(o, c);
      o += c.length;
    }
    _chunks.clear();
    final ms = (total / rate * 1000).round();
    if (ms < 1000) return null;
    return (wav: _wav16k(all, rate.toDouble()), ms: ms);
  }

  static Uint8List _wav16k(Float32List input, double rate) {
    const out = 16000;
    final n = (input.length * out / rate).floor();
    final pcm = Int16List(n);
    final step = rate / out;
    for (var i = 0; i < n; i++) {
      final v = input[(i * step).floor()].clamp(-1.0, 1.0);
      pcm[i] = (v * 32767).round();
    }
    final b = ByteData(44 + n * 2);
    void str(int at, String s) {
      for (var i = 0; i < s.length; i++) {
        b.setUint8(at + i, s.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    b.setUint32(4, 36 + n * 2, Endian.little);
    str(8, 'WAVE');
    str(12, 'fmt ');
    b.setUint32(16, 16, Endian.little);
    b.setUint16(20, 1, Endian.little);
    b.setUint16(22, 1, Endian.little);
    b.setUint32(24, out, Endian.little);
    b.setUint32(28, out * 2, Endian.little);
    b.setUint16(32, 2, Endian.little);
    b.setUint16(34, 16, Endian.little);
    str(36, 'data');
    b.setUint32(40, n * 2, Endian.little);
    for (var i = 0; i < n; i++) {
      b.setInt16(44 + i * 2, pcm[i], Endian.little);
    }
    return b.buffer.asUint8List();
  }
}
