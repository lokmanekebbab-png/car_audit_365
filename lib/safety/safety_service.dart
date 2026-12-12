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
  Future<bool> dial(String number) => _bool('dial', {'number': number});

  /// Ouvre l'application SMS avec le message pré-rempli.
  Future<bool> sms(String body, {String? number}) =>
      _bool('sms', {'body': body, 'number': number});

  /// Ouvre la feuille de partage Android (WhatsApp, Messenger, mail…).
  Future<bool> share(String text) => _bool('share', {'text': text});

  Future<GeoResult> location() async {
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
  Stream<double> accelerometer() =>
      _accel.receiveBroadcastStream().map((e) => (e as num).toDouble());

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
