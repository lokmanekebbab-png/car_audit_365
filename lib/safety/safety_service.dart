import 'dart:typed_data';
import 'package:caraudit/helpers/web/web_bridge.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// Position obtenue par le GPS du téléphone.
class GeoFix {
  final double lat;
  final double lng;
  final double accuracy;
  final DateTime time;
  const GeoFix(this.lat, this.lng, this.accuracy, this.time);

  String get mapsUrl =>
      'https://maps.google.com/?q=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';
}

/// Raison pour laquelle la position n'a pas pu être obtenue.
enum GeoError { denied, disabled, timeout, unavailable }

class GeoResult {
  final GeoFix? fix;
  final GeoError? error;
  const GeoResult.ok(GeoFix this.fix) : error = null;
  const GeoResult.fail(GeoError this.error) : fix = null;
}

/// Numéro d'urgence algérien (sources : DGSN, Gendarmerie nationale,
/// Protection civile).
class EmergencyNumber {
  final String number;
  final String label;
  const EmergencyNumber(this.number, this.label);
}

const kPolice = EmergencyNumber('17', 'Police secours');
const kPoliceGreen = EmergencyNumber('1548', 'Police (DGSN) numéro vert');
const kGendarmerie = EmergencyNumber('1055', 'Gendarmerie nationale');
const kCivilProtection = EmergencyNumber('14', 'Protection civile');

/// Type de signalement.
enum IncidentType { wanted, theft, accident, other }

/// Appels, SMS, partage et position via le code Android de l'application.
/// Aucun message ne part sans que l'utilisateur appuie lui-même sur Envoyer
/// ou Appeler.
class SafetyService {
  static const _ch = MethodChannel('caraudit/safety');
  static const _accel = EventChannel('caraudit/accel');

  const SafetyService();

  /// Ouvre le composeur avec le numéro (l'utilisateur appuie sur Appeler).
  Future<bool> dial(String number) async => kIsWeb
      ? WebBridge.open('tel:$number', newTab: false)
      : await _bool('dial', {'number': number});

  /// Ouvre l'application SMS avec le message pré-rempli.
  Future<bool> sms(String body, {String? number}) async => kIsWeb
      ? WebBridge.open('sms:${number ?? ''}?body=${Uri.encodeComponent(body)}',
          newTab: false)
      : await _bool('sms', {'body': body, 'number': number});

  /// Ouvre une page web (https) dans le navigateur, ou le composeur (tel:).
  Future<bool> openUrl(String url) async => kIsWeb
      ? WebBridge.open(url, newTab: !url.startsWith('tel:'))
      : await _bool('openUrl', {'url': url});

  /// Choisit un document (PDF par défaut) ; null si annulé.
  Future<({String name, Uint8List? bytes, bool tooLarge})?> pickFile(
      {String mime = 'application/pdf'}) async {
    if (kIsWeb) {
      final f = await WebBridge.pickFile(mime);
      if (f == null) return null;
      return (name: f.name, bytes: f.bytes, tooLarge: f.bytes.length > 5000000);
    }
    try {
      final m = await _ch
          .invokeMapMethod<String, dynamic>('pickFile', {'mime': mime});
      if (m == null) return null;
      return (
        name: '${m['name'] ?? 'document.pdf'}',
        bytes: m['bytes'] as Uint8List?,
        tooLarge: m['tooLarge'] == true,
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Ouvre un média privé (vidéo, photo) dans le lecteur du téléphone.
  /// Durée et image d'aperçu (JPEG) d'une vidéo locale (Reels).
  Future<({int durationMs, Uint8List? thumb})?> videoInfo(String path) async {
    try {
      final m = await _ch
          .invokeMapMethod<String, dynamic>('videoInfo', {'path': path});
      if (m == null) return null;
      return (
        durationMs: (m['durationMs'] as num?)?.toInt() ?? 0,
        thumb: m['thumb'] as Uint8List?,
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> openMedia(List<int> bytes, String name, String mime) async =>
      kIsWeb
          ? WebBridge.download(bytes, name, mime)
          : await _bool('openMedia',
              {'bytes': Uint8List.fromList(bytes), 'name': name, 'mime': mime});

  /// Ouvre WhatsApp avec le message pré-rempli (choix du contact dans WhatsApp).
  Future<bool> whatsapp(String text, {List<String> files = const []}) async =>
      kIsWeb
          ? WebBridge.open('https://wa.me/?text=${Uri.encodeComponent(text)}')
          : await _bool('whatsapp', {'text': text, 'files': files});

  /// Ouvre la feuille de partage Android (WhatsApp, Messenger, mail…).
  Future<bool> share(String text, {List<String> files = const []}) async =>
      kIsWeb
          ? await WebBridge.share(text)
          : await _bool('share', {'text': text, 'files': files});

  Future<GeoResult> location() async {
    if (kIsWeb) return parseLocation(await WebBridge.location());
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('location');
      return parseLocation(m);
    } on MissingPluginException {
      return const GeoResult.fail(GeoError.unavailable);
    } on PlatformException {
      return const GeoResult.fail(GeoError.unavailable);
    }
  }

  /// Norme de l'accélération (m/s²), environ 50 mesures par seconde.
  Stream<double> accelerometer() => kIsWeb
      ? const Stream<double>.empty()
      : _accel.receiveBroadcastStream().map((e) => (e as num).toDouble());

  Future<bool> _bool(String method, Map<String, Object?> args) async {
    try {
      return await _ch.invokeMethod<bool>(method, args) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static GeoResult parseLocation(Map<String, dynamic>? m) {
    if (m == null) return const GeoResult.fail(GeoError.unavailable);
    final err = m['error'];
    if (err != null) {
      return GeoResult.fail(switch (err) {
        'denied' => GeoError.denied,
        'disabled' => GeoError.disabled,
        'timeout' => GeoError.timeout,
        _ => GeoError.unavailable,
      });
    }
    return GeoResult.ok(GeoFix(
      (m['lat'] as num).toDouble(),
      (m['lng'] as num).toDouble(),
      (m['accuracy'] as num?)?.toDouble() ?? 0,
      DateTime.fromMillisecondsSinceEpoch((m['time'] as num).toInt()),
    ));
  }
}

/// Texte du signalement, en arabe et en français (langues des services
/// algériens), prêt à envoyer par SMS ou à partager.
String buildIncidentMessage({
  required IncidentType type,
  GeoFix? fix,
  String? vin,
  String? vehicle,
  String? plate,
  String? details,
  List<String> stolenCountries = const [],
  DateTime? now,
}) {
  final t = now ?? DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  final when =
      '${two(t.day)}/${two(t.month)}/${t.year} ${two(t.hour)}:${two(t.minute)}';
  final (String ar, String fr) = switch (type) {
    IncidentType.wanted => (
        'تنبيه: مركبة مُبلّغ عنها كمسروقة',
        'ALERTE : véhicule signalé volé'
      ),
    IncidentType.theft => ('بلاغ سرقة', 'Signalement de vol'),
    IncidentType.accident => ('بلاغ حادث', "Signalement d'accident"),
    IncidentType.other => ('بلاغ عن حادثة', "Signalement d'incident"),
  };
  final b = StringBuffer()
    ..writeln('$ar / $fr')
    ..writeln('التاريخ / Date : $when');
  if (vehicle != null && vehicle.isNotEmpty) {
    b.writeln('المركبة / Véhicule : $vehicle');
  }
  if (vin != null && vin.isNotEmpty) b.writeln('VIN : $vin');
  if (plate != null && plate.isNotEmpty) {
    b.writeln('الترقيم / Immatriculation : $plate');
  }
  if (stolenCountries.isNotEmpty) {
    b.writeln('مسروقة في / Volé en : ${stolenCountries.join(', ')}');
  }
  if (fix != null) {
    b
      ..writeln('الموقع / Position : ${fix.mapsUrl}')
      ..writeln('(± ${fix.accuracy.round()} m)');
  } else {
    b.writeln('الموقع / Position : غير متوفر / indisponible');
  }
  if (details != null && details.trim().isNotEmpty) {
    b.writeln('التفاصيل / Détails : ${details.trim()}');
  }
  b.write('— CarAudit365');
  return b.toString();
}

/// Version courte pour SMS : texte simple sans accents ni arabe, 160
/// caractères maximum, pour partir en SMS classique et non en MMS.
String buildIncidentSms({
  required IncidentType type,
  GeoFix? fix,
  String? vin,
  String? plate,
  String? details,
  DateTime? now,
}) {
  final t = now ?? DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  final head = switch (type) {
    IncidentType.wanted => 'ALERTE vehicule vole',
    IncidentType.theft => 'VOL',
    IncidentType.accident => 'ACCIDENT',
    IncidentType.other => 'INCIDENT',
  };
  final parts = <String>[
    '$head ${two(t.day)}/${two(t.month)} ${two(t.hour)}:${two(t.minute)}',
    if (vin != null && vin.isNotEmpty) 'VIN $vin',
    if (plate != null && plate.trim().isNotEmpty) 'Imm ${plate.trim()}',
    if (fix != null)
      'maps.google.com/?q=${fix.lat.toStringAsFixed(5)},${fix.lng.toStringAsFixed(5)}'
    else
      'position inconnue',
  ];
  var msg = parts.join(' - ');
  final d = _gsmSafe(details ?? '').trim();
  if (d.isNotEmpty) {
    final room = 160 - msg.length - 3;
    if (room > 10)
      msg = '$msg - ${d.length > room ? '${d.substring(0, room - 1)}.' : d}';
  }
  return msg.length > 160 ? msg.substring(0, 160) : msg;
}

const _gsmAllowed =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 .,;:!?\'"()+-/@%&*=\n';

/// Retire accents et caractères hors alphabet SMS de base.
String _gsmSafe(String s) {
  const map = {
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'á': 'a',
    'ç': 'c',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'î': 'i',
    'ï': 'i',
    'í': 'i',
    'ô': 'o',
    'ö': 'o',
    'ó': 'o',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ú': 'u',
    'ÿ': 'y',
    'œ': 'oe',
    'À': 'A',
    'Â': 'A',
    'Ç': 'C',
    'É': 'E',
    'È': 'E',
    'Ê': 'E',
    'Î': 'I',
    'Ô': 'O',
    'Ù': 'U',
    'Û': 'U',
    '’': "'",
    '‘': "'",
    '«': '"',
    '»': '"',
    '–': '-',
    '—': '-',
    '…': '...',
  };
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final m = map[ch] ?? ch;
    if (m.split('').every(_gsmAllowed.contains)) b.write(m);
  }
  return b.toString().replaceAll(RegExp(r'\s+'), ' ');
}
