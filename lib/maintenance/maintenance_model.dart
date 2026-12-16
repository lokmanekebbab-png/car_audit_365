/// Carnet d'entretien numérique (CarAudit365 Care).
///
/// Aucune donnée nominative du propriétaire dans la base partagée
/// (loi 18-07) : les interventions ne portent que le VIN, la date, le
/// kilométrage, les travaux, les pièces et les coûts. La plaque, le nom et la
/// fiche complète du véhicule restent dans l'espace privé de l'utilisateur.
/// Les photos et vidéos sont privées (auteur + modération).
library;

DateTime? _date(Object? d) {
  if (d == null) return null;
  if (d is DateTime) return d;
  if (d is String) return DateTime.tryParse(d);
  try {
    return (d as dynamic).toDate() as DateTime;
  } catch (_) {
    return null;
  }
}

int? _int(Object? v) => (v as num?)?.toInt();
String? _str(Object? v, [int max = 200]) {
  final s = (v as String?)?.trim();
  if (s == null || s.isEmpty) return null;
  return s.length > max ? s.substring(0, max) : s;
}

/// Catégories d'intervention (cahier des charges) + événements.
enum MaintenanceType {
  oil('Vidange', 'oil'),
  filters('Filtration', 'filters'),
  brakes('Freins', 'brakes'),
  tires('Pneus', 'tires'),
  timing('Distribution', 'timing'),
  engine('Moteur', 'engine'),
  cooling('Refroidissement', 'cooling'),
  transmission('Transmission', 'transmission'),
  suspension('Suspension', 'suspension'),
  battery('Batterie', 'battery'),
  aircon('Climatisation', 'aircon'),
  electrical('Électricité', 'electrical'),
  body('Carrosserie', 'body'),
  diagnostic('Diagnostic', 'diagnostic'),
  service('Révision', 'service'),
  inspection('Contrôle technique', 'inspection'),
  repair('Réparation', 'repair'),
  accident('Sinistre / accident', 'accident'),
  theft('Vol déclaré', 'theft'),
  clutch('Embrayage', 'clutch'),
  exhaust('Échappement', 'exhaust'),
  steering('Direction / géométrie', 'steering'),
  ignition('Allumage / bougies', 'ignition'),
  fuelSystem('Injection / alimentation', 'fuel'),
  lpg('GPL / Sirghaz', 'lpg'),
  lighting('Éclairage', 'lighting'),
  glass('Vitrage / pare-brise', 'glass'),
  wipers('Essuie-glaces', 'wipers'),
  interior('Intérieur / sellerie', 'interior'),
  fluids('Niveaux et liquides', 'fluids'),
  recall('Rappel constructeur', 'recall'),
  other('Autre', 'other');

  final String label;
  final String code;
  const MaintenanceType(this.label, this.code);

  /// Événements qui comptent comme « historique » (et non entretien).
  bool get isIncident => this == accident || this == theft;

  /// Entretien courant (le reste = intervention mécanique).
  bool get isRoutine => const {
        oil,
        filters,
        tires,
        battery,
        aircon,
        service,
        inspection,
        wipers,
        lighting,
        fluids
      }.contains(this);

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

/// Qui garantit l'intervention.
enum Verification {
  owner('owner', 'Déclaré par le propriétaire'),
  pro('pro', 'Vérifié par un professionnel');

  final String code;
  final String label;
  const Verification(this.code, this.label);
  static Verification of(String? c) =>
      values.firstWhere((v) => v.code == c, orElse: () => owner);
}

/// Pièce remplacée (et suivi de sa durée de vie).
class Part {
  final String name;
  final String? ref; // référence OEM ou fabricant
  final String? brand;
  final int qty;
  final int? unitPrice; // DA
  final int? warrantyMonths;
  final int? nextDueKm;
  final DateTime? nextDueDate;

  const Part({
    required this.name,
    this.ref,
    this.brand,
    this.qty = 1,
    this.unitPrice,
    this.warrantyMonths,
    this.nextDueKm,
    this.nextDueDate,
  });

  int get total => (unitPrice ?? 0) * qty;

  Map<String, Object?> toMap() => {
        'name': name,
        'ref': ref,
        'brand': brand,
        'qty': qty,
        'unitPrice': unitPrice,
        'warrantyMonths': warrantyMonths,
        'nextDueKm': nextDueKm,
        'nextDueDate': nextDueDate,
      };

  factory Part.fromMap(Map<String, dynamic> m) => Part(
        name: _str(m['name'], 80) ?? '?',
        ref: _str(m['ref'], 60),
        brand: _str(m['brand'], 60),
        qty: _int(m['qty']) ?? 1,
        unitPrice: _int(m['unitPrice']),
        warrantyMonths: _int(m['warrantyMonths']),
        nextDueKm: _int(m['nextDueKm']),
        nextDueDate: _date(m['nextDueDate']),
      );
}

enum MediaPhase {
  before('before', 'Avant'),
  during('during', 'Pendant'),
  after('after', 'Après'),
  control('control', 'Vidéos de contrôle');

  final String code;
  final String label;
  const MediaPhase(this.code, this.label);
  static MediaPhase of(String? c) =>
      values.firstWhere((p) => p.code == c, orElse: () => after);
}

/// Catégorie d'une photo ou d'une vidéo (cahier des charges).
const kMediaCategories = [
  'Extérieur',
  'Carrosserie',
  'Habitacle',
  'Compteur',
  'Moteur',
  'Pneumatiques',
  'Freinage',
  'Dessous du véhicule',
  'Pièces remplacées',
  'Documents',
  'Démarrage à froid',
  'Ralenti',
  'Bruit anormal',
  'Fuite',
  'Climatisation',
  'Équipements',
  'Essai routier',
];

/// Photo ou vidéo d'une intervention, avec ses métadonnées de preuve.
class MediaItem {
  final String key; // clé du fichier (stockage privé)
  final bool video;
  final MediaPhase phase;
  final String category;
  final DateTime capturedAt;
  final int? mileage;

  /// true = prise en direct dans l'application ; false = fichier importé.
  final bool live;
  final String sha256;
  final double? lat;
  final double? lng;
  final int size;
  final String? note;

  const MediaItem({
    required this.key,
    required this.video,
    required this.phase,
    required this.category,
    required this.capturedAt,
    required this.live,
    required this.sha256,
    required this.size,
    this.mileage,
    this.lat,
    this.lng,
    this.note,
  });

  Map<String, Object?> toMap() => {
        'key': key,
        'video': video,
        'phase': phase.code,
        'category': category,
        'capturedAt': capturedAt,
        'mileage': mileage,
        'live': live,
        'sha256': sha256,
        'lat': lat,
        'lng': lng,
        'size': size,
        'note': note,
      };

  factory MediaItem.fromMap(Map<String, dynamic> m) => MediaItem(
        key: m['key'] as String? ?? '',
        video: m['video'] == true,
        phase: MediaPhase.of(m['phase'] as String?),
        category: _str(m['category'], 40) ?? 'Extérieur',
        capturedAt:
            _date(m['capturedAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
        mileage: _int(m['mileage']),
        live: m['live'] == true,
        sha256: m['sha256'] as String? ?? '',
        lat: (m['lat'] as num?)?.toDouble(),
        lng: (m['lng'] as num?)?.toDouble(),
        size: _int(m['size']) ?? 0,
        note: _str(m['note'], 200),
      );
}

class MaintenanceEntry {
  final String id;
  final String vin;
  final String uid;
  final MaintenanceType type;
  final DateTime date;
  final int mileage;
  final String? garage;

  /// Coût total (pièces + main-d'œuvre), en DA.
  final int? cost;
  final String? notes; // description des travaux
  final bool hasInvoice;
  final ModerationStatus status;
  final List<Part> parts;
  final int? labourCost;
  final double? durationHours;
  final int? warrantyMonths;
  final int? nextDueKm;
  final DateTime? nextDueDate;
  final List<MediaItem> media;
  final Verification verification;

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
    this.parts = const [],
    this.labourCost,
    this.durationHours,
    this.warrantyMonths,
    this.nextDueKm,
    this.nextDueDate,
    this.media = const [],
    this.verification = Verification.owner,
  });

  static const maxNotes = 1000;
  static const maxGarage = 80;
  static const maxParts = 30;
  static const maxMedia = 40;

  int get partsCost => parts.fold(0, (a, p) => a + p.total);

  /// Total calculé si non saisi directement.
  int get totalCost => cost ?? (partsCost + (labourCost ?? 0));

  int get photoCount => media.where((m) => !m.video).length;
  int get videoCount => media.where((m) => m.video).length;

  MaintenanceEntry copyWith(
          {String? id, List<MediaItem>? media, ModerationStatus? status}) =>
      MaintenanceEntry(
        id: id ?? this.id,
        vin: vin,
        uid: uid,
        type: type,
        date: date,
        mileage: mileage,
        garage: garage,
        cost: cost,
        notes: notes,
        hasInvoice: hasInvoice,
        status: status ?? this.status,
        parts: parts,
        labourCost: labourCost,
        durationHours: durationHours,
        warrantyMonths: warrantyMonths,
        nextDueKm: nextDueKm,
        nextDueDate: nextDueDate,
        media: media ?? this.media,
        verification: verification,
      );

  Map<String, Object?> toMap() => {
        'vin': vin,
        'uid': uid,
        'type': type.code,
        'date': date,
        'mileage': mileage,
        'garage': garage,
        'cost': totalCost == 0 && cost == null ? null : totalCost,
        'notes': notes,
        'hasInvoice': hasInvoice,
        'status': status.code,
        'parts': [for (final p in parts) p.toMap()],
        'labourCost': labourCost,
        'durationHours': durationHours,
        'warrantyMonths': warrantyMonths,
        'nextDueKm': nextDueKm,
        'nextDueDate': nextDueDate,
        'media': [for (final m in media) m.toMap()],
        'verification': verification.code,
      };

  factory MaintenanceEntry.fromMap(String id, Map<String, dynamic> m) =>
      MaintenanceEntry(
        id: id,
        vin: m['vin'] as String? ?? '',
        uid: m['uid'] as String? ?? '',
        type: MaintenanceType.of(m['type'] as String?),
        date: _date(m['date']) ?? DateTime.fromMillisecondsSinceEpoch(0),
        mileage: _int(m['mileage']) ?? 0,
        garage: m['garage'] as String?,
        cost: _int(m['cost']),
        notes: m['notes'] as String?,
        hasInvoice: m['hasInvoice'] == true,
        status: ModerationStatus.of(m['status'] as String?),
        parts: [
          for (final p in (m['parts'] as List? ?? const []))
            if (p is Map) Part.fromMap(Map<String, dynamic>.from(p))
        ],
        labourCost: _int(m['labourCost']),
        durationHours: (m['durationHours'] as num?)?.toDouble(),
        warrantyMonths: _int(m['warrantyMonths']),
        nextDueKm: _int(m['nextDueKm']),
        nextDueDate: _date(m['nextDueDate']),
        media: [
          for (final x in (m['media'] as List? ?? const []))
            if (x is Map) MediaItem.fromMap(Map<String, dynamic>.from(x))
        ],
        verification: Verification.of(m['verification'] as String?),
      );

  /// Erreur de saisie (texte français à traduire), ou null si valide.
  static String? validate(
      {required int? mileage,
      required DateTime? date,
      String? notes,
      String? garage,
      int parts = 0,
      int media = 0}) {
    if (mileage == null || mileage < 0 || mileage > 2000000) {
      return 'Kilométrage invalide.';
    }
    if (date == null ||
        date.isAfter(DateTime.now().add(const Duration(days: 1)))) {
      return 'Date invalide.';
    }
    if ((notes ?? '').length > maxNotes) return 'Texte trop long.';
    if ((garage ?? '').length > maxGarage) return 'Texte trop long.';
    if (parts > maxParts || media > maxMedia) return 'Trop d\'éléments.';
    return null;
  }
}

/// Entrées incohérentes : kilométrage qui baisse alors que la date avance.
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

// ------------------------------------------------------------- Fiche véhicule

/// Fiche d'identité privée d'un véhicule (espace de l'utilisateur).
class VehicleCard {
  final String vin;
  final String? make;
  final String? model;
  final String? version;
  final int? year;
  final DateTime? firstRegistration;
  final String? plate; // privé : jamais dans la base partagée

  /// Le propriétaire accepte que sa voiture soit trouvée par sa plaque
  /// (base CarAudit365 plaque → VIN, sans nom ni plaque en clair).
  final bool plateSearchable;
  final String? fuel;
  final String? displacement;
  final String? engine; // ex. « 1.5 dCi 90 ch »
  final int? powerHp;
  final String? gearbox;
  final String? color;
  final int? currentKm;
  final int? owners;
  final String? status;
  final List<MediaItem> photos;
  final DateTime createdAt;
  // Échéances (rappels locaux) : contrôle technique, assurance, vignette.
  final DateTime? ctExpiry;
  final DateTime? insuranceExpiry;
  final DateTime? vignetteExpiry;

  const VehicleCard({
    required this.vin,
    required this.createdAt,
    this.make,
    this.model,
    this.version,
    this.year,
    this.firstRegistration,
    this.plate,
    this.plateSearchable = false,
    this.fuel,
    this.displacement,
    this.engine,
    this.powerHp,
    this.gearbox,
    this.color,
    this.currentKm,
    this.owners,
    this.status,
    this.photos = const [],
    this.ctExpiry,
    this.insuranceExpiry,
    this.vignetteExpiry,
  });

  String get title {
    final t = [make, model, version]
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .join(' ');
    return t.isEmpty ? 'VIN $vin' : t;
  }

  Map<String, Object?> toMap() => {
        'vin': vin,
        'make': make,
        'model': model,
        'version': version,
        'year': year,
        'firstRegistration': firstRegistration,
        'plate': plate,
        'plateSearchable': plateSearchable,
        'fuel': fuel,
        'displacement': displacement,
        'engine': engine,
        'powerHp': powerHp,
        'gearbox': gearbox,
        'color': color,
        'currentKm': currentKm,
        'owners': owners,
        'status': status,
        'photos': [for (final p in photos) p.toMap()],
        'createdAt': createdAt,
        'ctExpiry': ctExpiry,
        'insuranceExpiry': insuranceExpiry,
        'vignetteExpiry': vignetteExpiry,
      };

  factory VehicleCard.fromMap(Map<String, dynamic> m) => VehicleCard(
        vin: m['vin'] as String? ?? '',
        make: _str(m['make'], 40),
        model: _str(m['model'], 40),
        version: _str(m['version'], 40),
        year: _int(m['year']),
        firstRegistration: _date(m['firstRegistration']),
        plate: _str(m['plate'], 20),
        plateSearchable: m['plateSearchable'] == true,
        fuel: _str(m['fuel'], 20),
        displacement: _str(m['displacement'], 10),
        engine: _str(m['engine'], 60),
        powerHp: _int(m['powerHp']),
        gearbox: _str(m['gearbox'], 20),
        color: _str(m['color'], 30),
        currentKm: _int(m['currentKm']),
        owners: _int(m['owners']),
        status: _str(m['status'], 30),
        photos: [
          for (final x in (m['photos'] as List? ?? const []))
            if (x is Map) MediaItem.fromMap(Map<String, dynamic>.from(x))
        ],
        createdAt: _date(m['createdAt']) ?? DateTime.now(),
        ctExpiry: _date(m['ctExpiry']),
        insuranceExpiry: _date(m['insuranceExpiry']),
        vignetteExpiry: _date(m['vignetteExpiry']),
      );
}

// ------------------------------------------------------------------ Dépenses

enum ExpenseKind {
  fuel('fuel', 'Carburant'),
  insurance('insurance', 'Assurance'),
  toll('toll', 'Péage / stationnement'),
  washing('washing', 'Lavage'),
  tax('tax', 'Vignette / taxes'),
  other('other', 'Autre');

  final String code;
  final String label;
  const ExpenseKind(this.code, this.label);
  static ExpenseKind of(String? c) =>
      values.firstWhere((k) => k.code == c, orElse: () => other);
}

/// Énergie d'un plein (une voiture GPL roule aussi à l'essence).
enum FuelEnergy {
  essence('essence', 'Essence', 47),
  diesel('diesel', 'Gasoil', 31),
  gpl('gpl', 'GPL / Sirghaz', 12);

  final String code;
  final String label;

  /// Prix Naftal au litre (DA) depuis le 1er janvier 2026, proposé par
  /// défaut ; l'utilisateur peut le modifier.
  final double defaultPrice;
  const FuelEnergy(this.code, this.label, this.defaultPrice);
  static FuelEnergy? of(String? c) {
    for (final e in values) {
      if (e.code == c) return e;
    }
    return null;
  }

  /// Énergie par défaut d'après le carburant de la fiche véhicule.
  static FuelEnergy forCard(String? fuel) => switch (fuel) {
        'Diesel' => diesel,
        'GPL' => gpl,
        _ => essence,
      };

  /// Énergies proposées pour ce véhicule.
  static List<FuelEnergy> choicesFor(String? fuel) => switch (fuel) {
        'Diesel' => const [diesel],
        'GPL' => const [gpl, essence],
        'Essence' || 'Hybride' => const [essence, gpl],
        _ => values,
      };
}

/// Dépense hors atelier (privée). Un plein de carburant porte en plus les
/// litres, le kilométrage au compteur et « plein complet » pour calculer la
/// consommation réelle.
class Expense {
  final String id;
  final String vin;
  final ExpenseKind kind;
  final DateTime date;
  final int amount; // DA
  final String? note;
  final double? liters;
  final int? mileage;
  final bool fullTank;
  final FuelEnergy? energy;

  const Expense(
      {required this.id,
      required this.vin,
      required this.kind,
      required this.date,
      required this.amount,
      this.note,
      this.liters,
      this.mileage,
      this.fullTank = true,
      this.energy});

  bool get isFill => kind == ExpenseKind.fuel && liters != null && liters! > 0;

  /// Prix au litre payé (DA).
  double? get pricePerLiter => isFill ? amount / liters! : null;

  Expense withId(String id) => Expense(
      id: id,
      vin: vin,
      kind: kind,
      date: date,
      amount: amount,
      note: note,
      liters: liters,
      mileage: mileage,
      fullTank: fullTank,
      energy: energy);

  Map<String, Object?> toMap() => {
        'vin': vin,
        'kind': kind.code,
        'date': date,
        'amount': amount,
        'note': note,
        if (liters != null) 'liters': liters,
        if (mileage != null) 'mileage': mileage,
        if (kind == ExpenseKind.fuel) 'fullTank': fullTank,
        if (energy != null) 'energy': energy!.code,
      };

  factory Expense.fromMap(String id, Map<String, dynamic> m) {
    final l = (m['liters'] as num?)?.toDouble();
    final km = _int(m['mileage']);
    return Expense(
      id: id,
      vin: m['vin'] as String? ?? '',
      kind: ExpenseKind.of(m['kind'] as String?),
      date: _date(m['date']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      amount: _int(m['amount']) ?? 0,
      note: _str(m['note'], 120),
      liters: l != null && l > 0 && l < 500 ? l : null,
      mileage: km != null && km >= 0 && km <= 2000000 ? km : null,
      fullTank: m['fullTank'] != false,
      energy: FuelEnergy.of(m['energy'] as String?),
    );
  }
}

// --------------------------------------------------------- Tableau de bord

/// Échéance à venir (pièce ou intervention).
class DueItem {
  final String label;
  final int? km;
  final DateTime? date;
  final int? kmLeft;
  final int? daysLeft;
  const DueItem(this.label, {this.km, this.date, this.kmLeft, this.daysLeft});

  bool get overdue =>
      (kmLeft != null && kmLeft! <= 0) || (daysLeft != null && daysLeft! <= 0);
  bool get soon =>
      !overdue &&
      ((kmLeft != null && kmLeft! <= 1000) ||
          (daysLeft != null && daysLeft! <= 30));

  /// Pour trier : la plus proche d'abord (1 jour ≈ 40 km).
  double get urgency {
    final a = kmLeft?.toDouble() ?? double.infinity;
    final b = daysLeft == null ? double.infinity : daysLeft! * 40.0;
    return a < b ? a : b;
  }
}

class CarnetStats {
  final int routine;
  final int mechanical;
  final int incidents;
  final int photos;
  final int videos;
  final int lastKm;
  final int totalWorkshop;
  final int totalExpenses;
  final Map<String, int> byCategory;
  final Map<int, int> byYear;
  final List<DueItem> due;

  const CarnetStats({
    required this.routine,
    required this.mechanical,
    required this.incidents,
    required this.photos,
    required this.videos,
    required this.lastKm,
    required this.totalWorkshop,
    required this.totalExpenses,
    required this.byCategory,
    required this.byYear,
    required this.due,
  });

  int get total => totalWorkshop + totalExpenses;

  /// Coût d'entretien par kilomètre (atelier seulement), sur la période suivie.
  double? costPerKm(int firstKm) {
    final d = lastKm - firstKm;
    return d > 0 ? totalWorkshop / d : null;
  }
}

CarnetStats computeStats(List<MaintenanceEntry> entries, List<Expense> expenses,
    {int? currentKm, DateTime? today}) {
  final now = today ?? DateTime.now();
  final lastKm = [
    currentKm ?? 0,
    ...entries.map((e) => e.mileage),
    ...expenses.map((x) => x.mileage ?? 0)
  ].fold(0, (a, b) => a > b ? a : b);
  final byCategory = <String, int>{};
  final byYear = <int, int>{};
  var workshop = 0;
  for (final e in entries) {
    final c = e.totalCost;
    if (c <= 0) continue;
    workshop += c;
    byCategory.update(e.type.label, (v) => v + c, ifAbsent: () => c);
    byYear.update(e.date.year, (v) => v + c, ifAbsent: () => c);
  }
  var other = 0;
  for (final x in expenses) {
    other += x.amount;
    byCategory.update(x.kind.label, (v) => v + x.amount,
        ifAbsent: () => x.amount);
    byYear.update(x.date.year, (v) => v + x.amount, ifAbsent: () => x.amount);
  }
  // Échéances : la plus récente intervention de chaque catégorie / pièce.
  final latest = <String, DueItem>{};
  final sorted = [...entries]..sort((a, b) => a.date.compareTo(b.date));
  DueItem make(String label, int? km, DateTime? d) => DueItem(label,
      km: km,
      date: d,
      kmLeft: km == null ? null : km - lastKm,
      daysLeft: d == null ? null : d.difference(now).inDays);
  for (final e in sorted) {
    if (e.nextDueKm != null || e.nextDueDate != null) {
      latest[e.type.label] = make(e.type.label, e.nextDueKm, e.nextDueDate);
    }
    for (final p in e.parts) {
      if (p.nextDueKm != null || p.nextDueDate != null) {
        latest['part:${p.name.toLowerCase()}'] =
            make(p.name, p.nextDueKm, p.nextDueDate);
      }
    }
  }
  final due = latest.values.toList()
    ..sort((a, b) => a.urgency.compareTo(b.urgency));
  return CarnetStats(
    routine: entries.where((e) => e.type.isRoutine).length,
    mechanical:
        entries.where((e) => !e.type.isRoutine && !e.type.isIncident).length,
    incidents: entries.where((e) => e.type.isIncident).length,
    photos: entries.fold(0, (a, e) => a + e.photoCount),
    videos: entries.fold(0, (a, e) => a + e.videoCount),
    lastKm: lastKm,
    totalWorkshop: workshop,
    totalExpenses: other,
    byCategory: byCategory,
    byYear: byYear,
    due: due,
  );
}
