/// Carnet d'entretien numérique : une intervention sur un véhicule (VIN).
///
/// Aucune donnée nominative du propriétaire (loi 18-07) : seuls le VIN, le
/// type d'intervention, la date, le kilométrage, le garage et le coût sont
/// enregistrés. La photo de facture reste privée (auteur + modération).
enum MaintenanceType {
  oil('Vidange', 'oil'),
  brakes('Freins', 'brakes'),
  tires('Pneus', 'tires'),
  timing('Distribution', 'timing'),
  battery('Batterie', 'battery'),
  service('Révision', 'service'),
  inspection('Contrôle technique', 'inspection'),
  body('Carrosserie', 'body'),
  repair('Réparation', 'repair'),
  accident('Sinistre / accident', 'accident'),
  theft('Vol déclaré', 'theft'),
  other('Autre', 'other');

  /// Événements qui comptent comme « historique » (et non entretien courant).
  bool get isIncident => this == accident || this == theft;

  final String label;
  final String code;
  const MaintenanceType(this.label, this.code);

  static MaintenanceType of(String? c) =>
      values.firstWhere((t) => t.code == c, orElse: () => other);
}

enum ModerationStatus {
  pending('pending'),
  approved('approved'),
  rejected('rejected');

  final String code;
  const ModerationStatus(this.code);
  static ModerationStatus of(String? c) =>
      values.firstWhere((s) => s.code == c, orElse: () => pending);
}

class MaintenanceEntry {
  final String id;
  final String vin;
  final String uid;
  final MaintenanceType type;
  final DateTime date;
  final int mileage;
  final String? garage;
  final int? cost;
  final String? notes;
  final bool hasInvoice;
  final ModerationStatus status;

  const MaintenanceEntry({
    required this.id,
    required this.vin,
    required this.uid,
    required this.type,
    required this.date,
    required this.mileage,
    this.garage,
    this.cost,
    this.notes,
    this.hasInvoice = false,
    this.status = ModerationStatus.pending,
  });

  static const maxNotes = 500;
  static const maxGarage = 80;

  Map<String, Object?> toMap() => {
        'vin': vin,
        'uid': uid,
        'type': type.code,
        'date': date,
        'mileage': mileage,
        'garage': garage,
        'cost': cost,
        'notes': notes,
        'hasInvoice': hasInvoice,
        'status': status.code,
      };

  factory MaintenanceEntry.fromMap(String id, Map<String, dynamic> m) {
    final d = m['date'];
    return MaintenanceEntry(
      id: id,
      vin: m['vin'] as String? ?? '',
      uid: m['uid'] as String? ?? '',
      type: MaintenanceType.of(m['type'] as String?),
      date: d is DateTime
          ? d
          : (d != null && (d as dynamic).toDate is Function)
              ? (d as dynamic).toDate() as DateTime
              : DateTime.fromMillisecondsSinceEpoch(0),
      mileage: (m['mileage'] as num?)?.toInt() ?? 0,
      garage: m['garage'] as String?,
      cost: (m['cost'] as num?)?.toInt(),
      notes: m['notes'] as String?,
      hasInvoice: m['hasInvoice'] == true,
      status: ModerationStatus.of(m['status'] as String?),
    );
  }

  /// Erreur de saisie (texte français à traduire), ou null si valide.
  static String? validate(
      {required int? mileage, required DateTime? date, String? notes, String? garage}) {
    if (mileage == null || mileage < 0 || mileage > 2000000) {
      return 'Kilométrage invalide.';
    }
    if (date == null || date.isAfter(DateTime.now().add(const Duration(days: 1)))) {
      return 'Date invalide.';
    }
    if ((notes ?? '').length > maxNotes) return 'Texte trop long.';
    if ((garage ?? '').length > maxGarage) return 'Texte trop long.';
    return null;
  }
}

/// Entrées incohérentes : kilométrage qui baisse alors que la date avance.
/// Utile à la modération et au rapport.
List<MaintenanceEntry> mileageInconsistencies(List<MaintenanceEntry> entries) {
  final sorted = [...entries]..sort((a, b) => a.date.compareTo(b.date));
  final out = <MaintenanceEntry>[];
  var maxKm = -1;
  for (final e in sorted) {
    if (e.mileage < maxKm) out.add(e);
    if (e.mileage > maxKm) maxKm = e.mileage;
  }
  return out;
}
