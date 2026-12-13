// Marketplace CarAudit365 : modèles de données.
//
// Trois univers :
//  - CarAudit365 Parts    : pièces, huiles, consommables, accessoires…
//  - CarAudit365 Cars     : véhicules neufs, d'occasion, de moins de 3 ans
//  - CarAudit365 Showroom : vitrines des professionnels
//
// Règle d'or : aucune annonce de véhicule n'est publiée sans vérification
// préalable (identification + documents + inspection physique).

/// Univers 1 : catégories de la boutique de pièces.
enum PartCategory {
  spareParts('Pièces de rechange',
      'Freinage, moteur, suspension, transmission, électricité.'),
  oils('Huiles et lubrifiants',
      'Huiles moteur, boîte, liquide de frein, refroidissement.'),
  consumables('Consommables', 'Filtres, bougies, essuie-glaces, batteries.'),
  accessories('Accessoires', 'Multimédia, tapis, éclairage, équipements.'),
  tyres('Pneumatiques et jantes', 'Pneus, jantes, valves et accessoires.'),
  tools('Outillage et diagnostic',
      'Valises OBD, outils et équipements de garage.');

  final String label;
  final String description;
  const PartCategory(this.label, this.description);

  /// Sous-catégories proposées dans les filtres.
  List<String> get subCategories => switch (this) {
        PartCategory.spareParts => const [
            'Freinage',
            'Moteur',
            'Suspension',
            'Transmission',
            'Électricité'
          ],
        PartCategory.oils => const [
            'Huile moteur',
            'Huile de boîte',
            'Liquide de frein',
            'Liquide de refroidissement'
          ],
        PartCategory.consumables => const [
            'Filtres',
            'Bougies',
            'Essuie-glaces',
            'Batteries'
          ],
        PartCategory.accessories => const [
            'Multimédia',
            'Tapis',
            'Éclairage',
            'Équipements'
          ],
        PartCategory.tyres => const ['Pneus', 'Jantes', 'Valves'],
        PartCategory.tools => const [
            'Valises OBD',
            'Outils',
            'Équipement garage'
          ],
      };
}

enum ItemCondition {
  newItem('Neuf'),
  used('Occasion'),
  refurbished('Reconditionné');

  final String label;
  const ItemCondition(this.label);
}

/// Qui vend dans la boutique de pièces.
enum ShopKind {
  store('Magasin de pièces'),
  importer('Importateur / distributeur'),
  wholesaler('Grossiste'),
  manufacturer('Fabricant'),
  individual('Vendeur particulier');

  final String label;
  const ShopKind(this.label);
}

/// Compatibilité d'une pièce avec un véhicule.
class Fitment {
  final String make;
  final String model; // '' = tous les modèles de la marque
  final int? yearFrom;
  final int? yearTo;
  final String? engine; // ex. « 1.5 dCi »
  const Fitment(this.make,
      {this.model = '', this.yearFrom, this.yearTo, this.engine});

  bool matches({String? make, String? model, int? year, String? engine}) {
    if (make != null && make.toLowerCase() != this.make.toLowerCase()) {
      return false;
    }
    if (model != null &&
        this.model.isNotEmpty &&
        model.toLowerCase() != this.model.toLowerCase()) {
      return false;
    }
    if (year != null) {
      if (yearFrom != null && year < yearFrom!) return false;
      if (yearTo != null && year > yearTo!) return false;
    }
    if (engine != null &&
        this.engine != null &&
        !engine.toLowerCase().contains(this.engine!.toLowerCase())) {
      return false;
    }
    return true;
  }

  String get label {
    final y = yearFrom == null
        ? ''
        : ' ${yearFrom!}–${yearTo == null ? '' : yearTo!}';
    return '$make${model.isEmpty ? '' : ' $model'}'
        '${engine == null ? '' : ' $engine'}$y';
  }
}

class PartShop {
  final String id;
  final String name;
  final ShopKind kind;
  final String wilaya;
  final String commune;
  final String phone;
  final String? whatsapp;
  final String about;
  final double rating;
  final int reviews;
  final bool verified;
  const PartShop({
    required this.id,
    required this.name,
    required this.kind,
    required this.wilaya,
    required this.commune,
    required this.phone,
    this.whatsapp,
    required this.about,
    required this.rating,
    required this.reviews,
    this.verified = false,
  });
}

class PartProduct {
  final String id;
  final String title;
  final String brand; // marque du produit (Bosch, Total…)
  final PartCategory category;
  final String subCategory;
  final String? oemRef;
  final String? makerRef;
  final ItemCondition condition;
  final int price; // DA
  final int stock;
  final String shopId;
  final List<Fitment> fits; // vide = universel
  final String description;
  const PartProduct({
    required this.id,
    required this.title,
    required this.brand,
    required this.category,
    required this.subCategory,
    this.oemRef,
    this.makerRef,
    this.condition = ItemCondition.newItem,
    required this.price,
    required this.stock,
    required this.shopId,
    this.fits = const [],
    this.description = '',
  });

  bool get universal => fits.isEmpty;
  bool get inStock => stock > 0;

  bool fitsVehicle({String? make, String? model, int? year, String? engine}) =>
      universal ||
      fits.any((f) =>
          f.matches(make: make, model: model, year: year, engine: engine));
}

/// Filtres de la boutique de pièces.
class PartFilter {
  final String query;
  final String? productBrand;
  final PartCategory? category;
  final String? subCategory;
  final String? vehicleMake;
  final String? vehicleModel;
  final int? vehicleYear;
  final String? vehicleEngine;
  final String? oemRef;
  final String? makerRef;
  final ItemCondition? condition;
  final int? minPrice;
  final int? maxPrice;
  final String? wilaya;
  final bool inStockOnly;

  const PartFilter({
    this.query = '',
    this.productBrand,
    this.category,
    this.subCategory,
    this.vehicleMake,
    this.vehicleModel,
    this.vehicleYear,
    this.vehicleEngine,
    this.oemRef,
    this.makerRef,
    this.condition,
    this.minPrice,
    this.maxPrice,
    this.wilaya,
    this.inStockOnly = false,
  });

  int get activeCount => [
        productBrand,
        category,
        subCategory,
        vehicleMake,
        vehicleModel,
        vehicleYear,
        vehicleEngine,
        oemRef,
        makerRef,
        condition,
        minPrice,
        maxPrice,
        wilaya,
        inStockOnly ? true : null,
      ].where((e) => e != null).length;

  bool matches(PartProduct p, PartShop? shop) {
    String n(String? s) => (s ?? '').toLowerCase().replaceAll(' ', '');
    if (query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      final hay = '${p.title} ${p.brand} ${p.subCategory} ${p.oemRef ?? ''} '
              '${p.makerRef ?? ''} ${p.fits.map((f) => f.label).join(' ')}'
          .toLowerCase();
      if (!q.split(RegExp(r'\s+')).every(hay.contains)) return false;
    }
    if (productBrand != null && p.brand != productBrand) return false;
    if (category != null && p.category != category) return false;
    if (subCategory != null && p.subCategory != subCategory) return false;
    if ((vehicleMake ?? vehicleModel ?? vehicleYear ?? vehicleEngine) != null &&
        !p.fitsVehicle(
            make: vehicleMake,
            model: vehicleModel,
            year: vehicleYear,
            engine: vehicleEngine)) {
      return false;
    }
    if (oemRef != null && !n(p.oemRef).contains(n(oemRef))) return false;
    if (makerRef != null && !n(p.makerRef).contains(n(makerRef))) return false;
    if (condition != null && p.condition != condition) return false;
    if (minPrice != null && p.price < minPrice!) return false;
    if (maxPrice != null && p.price > maxPrice!) return false;
    if (wilaya != null && shop?.wilaya != wilaya) return false;
    if (inStockOnly && !p.inStock) return false;
    return true;
  }
}

// ───────────────────────── Univers 2 : véhicules ─────────────────────────

/// Les quatre espaces de vente.
enum CarSpace {
  newCars('01', 'Véhicules neufs',
      'Véhicules zéro kilomètre, vendus par concessionnaires ou professionnels autorisés.'),
  used('02', "Véhicules d'occasion",
      'Véhicules de particuliers et professionnels, avec historique et rapport de vérification.'),
  recent('03', 'Véhicules de moins de 3 ans',
      'Véhicules récents, de moins de 36 mois, avec kilométrage et historique documentés.'),
  showroom('04', 'Showroom automobile',
      'Vitrines des concessionnaires, distributeurs et vendeurs automobiles professionnels.');

  final String number;
  final String label;
  final String description;
  const CarSpace(this.number, this.label, this.description);
}

enum SellerType {
  individual('Particulier'),
  pro('Professionnel');

  final String label;
  const SellerType(this.label);
}

enum Fuel {
  petrol('Essence'),
  diesel('Diesel'),
  hybrid('Hybride'),
  electric('Électrique'),
  lpg('GPL');

  final String label;
  const Fuel(this.label);
}

enum Gearbox {
  manual('Manuelle'),
  automatic('Automatique');

  final String label;
  const Gearbox(this.label);
}

enum BodyType {
  sedan('Berline'),
  hatchback('Citadine'),
  suv('SUV'),
  estate('Break'),
  coupe('Coupé'),
  pickup('Pick-up'),
  van('Utilitaire');

  final String label;
  const BodyType(this.label);
}

/// Statuts d'une annonce, du brouillon à la vente.
enum ListingStatus {
  draft('Brouillon'),
  awaitingVerification('En attente de vérification'),
  inspectionScheduled('Inspection programmée'),
  inspectionDone('Inspection réalisée'),
  validating('Validation en cours'),
  published('Publiée'),
  refused('Refusée'),
  sold('Vendue');

  final String label;
  const ListingStatus(this.label);

  /// Seules les annonces publiées sont visibles du public.
  bool get public => this == ListingStatus.published;
}

/// Badges affichés sur les annonces. Un badge ne signifie JAMAIS que le
/// véhicule est exempt de défauts.
enum ListingBadge {
  verified('Véhicule vérifié',
      'Inspection physique réalisée et rapport disponible.'),
  documents('Documents contrôlés', 'Documents examinés et identité vérifiée.'),
  reserves('Réserves constatées', 'Anomalies relevées dans le rapport.');

  final String label;
  final String description;
  const ListingBadge(this.label, this.description);
}

/// Points de contrôle de l'inspection physique.
enum InspectionArea {
  body('Carrosserie et peinture'),
  chassis('Châssis et structure'),
  engine('Moteur et transmission'),
  electronics('Électronique et diagnostic'),
  mileage('Kilométrage et cohérence des informations'),
  interior('Intérieur et extérieur'),
  documents('Documents');

  final String label;
  const InspectionArea(this.label);
}

enum CheckResult { ok, reserve, notChecked }

class InspectionReport {
  final String id;
  final DateTime date;
  final int mileage; // km relevés le jour de l'inspection
  final String center;
  final String
      vinHash; // empreinte du VIN : le rapport ne sert qu'à ce véhicule
  final Map<InspectionArea, CheckResult> results;
  final List<String> reserves;
  final int photos;
  final int videos;

  const InspectionReport({
    required this.id,
    required this.date,
    required this.mileage,
    required this.center,
    required this.vinHash,
    required this.results,
    this.reserves = const [],
    this.photos = 0,
    this.videos = 0,
  });

  /// Durée de validité du badge « Véhicule vérifié ».
  static const Duration validity = Duration(days: 90);

  DateTime get expiresAt => date.add(validity);
  bool validAt(DateTime now) => now.isBefore(expiresAt);
}

class CarListing {
  final String id;
  final CarSpace space; // newCars, used ou recent (showroom = vendeur pro)
  final String make;
  final String model;
  final String version;
  final String vin; // jamais affiché en entier
  final int year;
  final int mileage;
  final Fuel fuel;
  final String displacement; // « 1.5 »
  final Gearbox gearbox;
  final BodyType body;
  final int powerHp;
  final String color;
  final int price; // DA
  final String wilaya;
  final String commune;
  final SellerType sellerType;
  final String sellerName;
  final String? showroomId;
  final bool sellerVerified;
  final String phone;
  final ListingStatus status;
  final bool documentsChecked;
  final InspectionReport? inspection;
  final String condition; // état général
  final List<String> history; // entretiens, réparations, factures
  final int photoCount;
  final int videoCount;
  final List<String> photos; // clés serveur « mp/… » (vendeur)
  final List<String> videos;
  final DateTime createdAt;
  final bool sponsored;

  /// Boost payé : en tête de liste (« Sponsorisé ») jusqu'à cette date.
  final DateTime? boostUntil;

  /// Compte du vendeur (annonces en ligne). Null = exemple de démonstration :
  /// pas de messagerie possible.
  final String? ownerUid;

  /// VIN masqué enregistré en ligne (le VIN complet reste privé).
  final String? storedMaskedVin;

  const CarListing({
    required this.id,
    required this.space,
    required this.make,
    required this.model,
    this.version = '',
    required this.vin,
    required this.year,
    required this.mileage,
    required this.fuel,
    required this.displacement,
    required this.gearbox,
    required this.body,
    required this.powerHp,
    this.color = '',
    required this.price,
    required this.wilaya,
    this.commune = '',
    required this.sellerType,
    required this.sellerName,
    this.showroomId,
    this.sellerVerified = false,
    this.phone = '',
    required this.status,
    this.documentsChecked = false,
    this.inspection,
    this.condition = '',
    this.history = const [],
    this.photoCount = 0,
    this.videoCount = 0,
    this.photos = const [],
    this.videos = const [],
    required this.createdAt,
    this.sponsored = false,
    this.boostUntil,
    this.ownerUid,
    this.storedMaskedVin,
  });

  String get title => '$make $model';
  int get powerKw => (powerHp * 0.7355).round();
  bool get isNew => space == CarSpace.newCars;

  /// Âge en mois (catégorie « moins de 3 ans » = moins de 36 mois).
  int ageMonths(DateTime now) => (now.year - year) * 12 + now.month - 1;
  bool lessThan3Years(DateTime now) => ageMonths(now) < 36;

  /// VIN partiellement masqué : seuls les 3 premiers et 4 derniers visibles.
  String get maskedVin => vin.isEmpty && storedMaskedVin != null
      ? storedMaskedVin!
      : vin.length < 8
          ? '•••'
          : '${vin.substring(0, 3)}${'•' * (vin.length - 7)}${vin.substring(vin.length - 4)}';

  List<ListingBadge> badgesAt(DateTime now) => [
        if (inspection != null && inspection!.validAt(now))
          ListingBadge.verified,
        if (documentsChecked) ListingBadge.documents,
        if (inspection != null && inspection!.reserves.isNotEmpty)
          ListingBadge.reserves,
      ];

  bool verifiedAt(DateTime now) =>
      inspection != null && inspection!.validAt(now) && documentsChecked;

  CarListing copyWith({ListingStatus? status}) => CarListing(
        id: id,
        space: space,
        make: make,
        model: model,
        version: version,
        vin: vin,
        year: year,
        mileage: mileage,
        fuel: fuel,
        displacement: displacement,
        gearbox: gearbox,
        body: body,
        powerHp: powerHp,
        color: color,
        price: price,
        wilaya: wilaya,
        commune: commune,
        sellerType: sellerType,
        sellerName: sellerName,
        showroomId: showroomId,
        sellerVerified: sellerVerified,
        phone: phone,
        status: status ?? this.status,
        documentsChecked: documentsChecked,
        inspection: inspection,
        condition: condition,
        history: history,
        photoCount: photoCount,
        videoCount: videoCount,
        photos: photos,
        videos: videos,
        createdAt: createdAt,
        sponsored: sponsored,
        boostUntil: boostUntil,
        ownerUid: ownerUid,
        storedMaskedVin: storedMaskedVin,
      );

  /// Même annonce avec d'autres photos/vidéos.
  CarListing copyWithMedia(List<String> photos, List<String> videos) =>
      CarListing(
        id: id,
        space: space,
        make: make,
        model: model,
        version: version,
        vin: vin,
        year: year,
        mileage: mileage,
        fuel: fuel,
        displacement: displacement,
        gearbox: gearbox,
        body: body,
        powerHp: powerHp,
        color: color,
        price: price,
        wilaya: wilaya,
        commune: commune,
        sellerType: sellerType,
        sellerName: sellerName,
        showroomId: showroomId,
        sellerVerified: sellerVerified,
        phone: phone,
        status: status,
        documentsChecked: documentsChecked,
        inspection: inspection,
        condition: condition,
        history: history,
        photoCount: photos.isEmpty ? photoCount : photos.length,
        videoCount: videos.isEmpty ? videoCount : videos.length,
        photos: photos,
        videos: videos,
        createdAt: createdAt,
        sponsored: sponsored,
        boostUntil: boostUntil,
        ownerUid: ownerUid,
        storedMaskedVin: storedMaskedVin,
      );

  /// Document public Firestore (market_listings/{id}) : sans le VIN complet.
  Map<String, dynamic> toPublicMap() => {
        'space': space.name,
        'make': make,
        'model': model,
        'version': version,
        'maskedVin': maskedVin,
        'year': year,
        'mileage': mileage,
        'fuel': fuel.name,
        'displacement': displacement,
        'gearbox': gearbox.name,
        'body': body.name,
        'powerHp': powerHp,
        'color': color,
        'price': price,
        'wilaya': wilaya,
        'commune': commune,
        'sellerType': sellerType.name,
        'sellerName': sellerName,
        'phone': phone,
        'ownerUid': ownerUid,
        'status': status.name,
        'documentsChecked': documentsChecked,
        'condition': condition,
        'history': history,
        'photoCount': photoCount,
        'videoCount': videoCount,
        'photos': photos,
        'videos': videos,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  static T _enum<T extends Enum>(List<T> v, Object? name, T def) =>
      v.where((e) => e.name == name).firstOrNull ?? def;

  static bool _boosted(Object? v) =>
      _tsToDate(v)?.isAfter(DateTime.now()) ?? false;

  static DateTime _date(Object? v) => v is int
      ? DateTime.fromMillisecondsSinceEpoch(v)
      : (v is DateTime ? v : _tsToDate(v) ?? DateTime(2000));

  /// Firestore Timestamp sans dépendance : objet avec toDate().
  static DateTime? _tsToDate(Object? v) {
    try {
      return (v as dynamic)?.toDate() as DateTime?;
    } catch (_) {
      return null;
    }
  }

  factory CarListing.fromMap(String id, Map<String, dynamic> m) {
    InspectionReport? insp;
    final i = m['inspection'];
    if (i is Map) {
      final res = i['results'];
      insp = InspectionReport(
        id: '$id-insp',
        date: _date(i['date']),
        mileage: (i['mileage'] as num?)?.toInt() ?? 0,
        center: '${i['center'] ?? ''}',
        vinHash: '${i['vinHash'] ?? ''}',
        results: {
          for (final a in InspectionArea.values)
            a: switch (res is Map ? res[a.name] : 'ok') {
              'reserve' => CheckResult.reserve,
              'notChecked' => CheckResult.notChecked,
              _ => CheckResult.ok,
            },
        },
        reserves: [for (final r in (i['reserves'] as List? ?? const [])) '$r'],
        photos: (i['photos'] as num?)?.toInt() ?? 0,
        videos: (i['videos'] as num?)?.toInt() ?? 0,
      );
    }
    return CarListing(
      id: id,
      space: _enum(CarSpace.values, m['space'], CarSpace.used),
      make: '${m['make'] ?? ''}',
      model: '${m['model'] ?? ''}',
      version: '${m['version'] ?? ''}',
      vin: '',
      storedMaskedVin: m['maskedVin'] as String?,
      year: (m['year'] as num?)?.toInt() ?? 0,
      mileage: (m['mileage'] as num?)?.toInt() ?? 0,
      fuel: _enum(Fuel.values, m['fuel'], Fuel.petrol),
      displacement: '${m['displacement'] ?? ''}',
      gearbox: _enum(Gearbox.values, m['gearbox'], Gearbox.manual),
      body: _enum(BodyType.values, m['body'], BodyType.sedan),
      powerHp: (m['powerHp'] as num?)?.toInt() ?? 0,
      color: '${m['color'] ?? ''}',
      price: (m['price'] as num?)?.toInt() ?? 0,
      wilaya: '${m['wilaya'] ?? ''}',
      commune: '${m['commune'] ?? ''}',
      sellerType:
          _enum(SellerType.values, m['sellerType'], SellerType.individual),
      sellerName: '${m['sellerName'] ?? ''}',
      sellerVerified: m['sellerVerified'] == true,
      phone: '${m['phone'] ?? ''}',
      status: _enum(ListingStatus.values, m['status'],
          ListingStatus.awaitingVerification),
      documentsChecked: m['documentsChecked'] == true,
      inspection: insp,
      condition: '${m['condition'] ?? ''}',
      history: [for (final h in (m['history'] as List? ?? const [])) '$h'],
      photoCount: (m['photoCount'] as num?)?.toInt() ?? 0,
      videoCount: (m['videoCount'] as num?)?.toInt() ?? 0,
      photos: [for (final p in (m['photos'] as List? ?? const [])) '$p'],
      videos: [for (final p in (m['videos'] as List? ?? const [])) '$p'],
      createdAt: _date(m['createdAt']),
      sponsored: m['sponsored'] == true || _boosted(m['boostUntil']),
      boostUntil: _tsToDate(m['boostUntil']),
      ownerUid: m['ownerUid'] as String?,
    );
  }
}

/// Moteur de recherche automobile.
class CarFilter {
  final String query;
  final bool? isNew; // État : neuf / occasion
  final bool? under3Years; // Catégorie : moins / plus de 3 ans
  final String? make;
  final String? model;
  final int? yearMin;
  final int? yearMax;
  final int? kmMin;
  final int? kmMax;
  final Fuel? fuel;
  final String? displacement;
  final Gearbox? gearbox;
  final BodyType? body;
  final int? powerMin; // ch
  final int? priceMin;
  final int? priceMax;
  final String? wilaya;
  final SellerType? seller;
  final bool verifiedOnly;

  const CarFilter({
    this.query = '',
    this.isNew,
    this.under3Years,
    this.make,
    this.model,
    this.yearMin,
    this.yearMax,
    this.kmMin,
    this.kmMax,
    this.fuel,
    this.displacement,
    this.gearbox,
    this.body,
    this.powerMin,
    this.priceMin,
    this.priceMax,
    this.wilaya,
    this.seller,
    // Recommandation : le public ne voit que les véhicules vérifiés.
    this.verifiedOnly = true,
  });

  int get activeCount => [
        isNew,
        under3Years,
        make,
        model,
        yearMin,
        yearMax,
        kmMin,
        kmMax,
        fuel,
        displacement,
        gearbox,
        body,
        powerMin,
        priceMin,
        priceMax,
        wilaya,
        seller,
      ].where((e) => e != null).length;

  CarFilter forSpace(CarSpace s) => switch (s) {
        CarSpace.newCars => copy(isNew: true, under3Years: null),
        CarSpace.used => copy(isNew: false, under3Years: null),
        CarSpace.recent => copy(isNew: false, under3Years: true),
        CarSpace.showroom => copy(seller: SellerType.pro),
      };

  CarFilter copy({
    Object? isNew = _keep,
    Object? under3Years = _keep,
    Object? seller = _keep,
  }) =>
      CarFilter(
        query: query,
        isNew: isNew == _keep ? this.isNew : isNew as bool?,
        under3Years:
            under3Years == _keep ? this.under3Years : under3Years as bool?,
        make: make,
        model: model,
        yearMin: yearMin,
        yearMax: yearMax,
        kmMin: kmMin,
        kmMax: kmMax,
        fuel: fuel,
        displacement: displacement,
        gearbox: gearbox,
        body: body,
        powerMin: powerMin,
        priceMin: priceMin,
        priceMax: priceMax,
        wilaya: wilaya,
        seller: seller == _keep ? this.seller : seller as SellerType?,
        verifiedOnly: verifiedOnly,
      );

  bool matches(CarListing l, DateTime now) {
    if (!l.status.public) return false;
    if (verifiedOnly && !l.verifiedAt(now)) return false;
    if (query.trim().isNotEmpty) {
      final hay = '${l.make} ${l.model} ${l.version} ${l.wilaya} '
              '${l.fuel.label} ${l.body.label}'
          .toLowerCase();
      if (!query
          .trim()
          .toLowerCase()
          .split(RegExp(r'\s+'))
          .every(hay.contains)) {
        return false;
      }
    }
    if (isNew != null && l.isNew != isNew) return false;
    if (under3Years != null && l.lessThan3Years(now) != under3Years) {
      return false;
    }
    if (make != null && l.make != make) return false;
    if (model != null && l.model != model) return false;
    if (yearMin != null && l.year < yearMin!) return false;
    if (yearMax != null && l.year > yearMax!) return false;
    if (kmMin != null && l.mileage < kmMin!) return false;
    if (kmMax != null && l.mileage > kmMax!) return false;
    if (fuel != null && l.fuel != fuel) return false;
    if (displacement != null && l.displacement != displacement) return false;
    if (gearbox != null && l.gearbox != gearbox) return false;
    if (body != null && l.body != body) return false;
    if (powerMin != null && l.powerHp < powerMin!) return false;
    if (priceMin != null && l.price < priceMin!) return false;
    if (priceMax != null && l.price > priceMax!) return false;
    if (wilaya != null && l.wilaya != wilaya) return false;
    if (seller != null && l.sellerType != seller) return false;
    return true;
  }
}

const Object _keep = Object();

class ShowroomReview {
  final String author;
  final int stars;
  final String text;
  const ShowroomReview(this.author, this.stars, this.text);
}

class Showroom {
  final String id;
  final String name;
  final String city; // wilaya
  final String address;
  final String phone;
  final String whatsapp;
  final String about;
  final bool verified;
  final double rating;
  final List<String> brands;
  final List<String> promotions;
  final bool financing;
  final String? financingNote;
  final List<ShowroomReview> reviews;
  final int galleryPhotos;
  final int galleryVideos;

  const Showroom({
    required this.id,
    required this.name,
    required this.city,
    required this.address,
    required this.phone,
    required this.whatsapp,
    required this.about,
    this.verified = false,
    required this.rating,
    this.brands = const [],
    this.promotions = const [],
    this.financing = false,
    this.financingNote,
    this.reviews = const [],
    this.galleryPhotos = 0,
    this.galleryVideos = 0,
  });
}

/// Centre de contrôle partenaire.
class InspectionCenter {
  final String name;
  final String wilaya;
  final String address;
  final bool mobile; // propose l'inspection à domicile
  const InspectionCenter(this.name, this.wilaya, this.address,
      {this.mobile = false});
}

/// Étapes du processus obligatoire de vérification.
const List<(String, String)> kVerificationSteps = [
  (
    "Dépôt de l'annonce",
    'Le vendeur crée son compte, renseigne les caractéristiques du véhicule, le prix et les documents nécessaires.'
  ),
  (
    'Identification du véhicule',
    'Vérification du VIN, de la carte grise, de l\'identité du vendeur et de la concordance des informations.'
  ),
  (
    'Prise de rendez-vous',
    'Le vendeur choisit un centre de contrôle partenaire CarAudit365 ou demande une inspection mobile.'
  ),
  (
    'Inspection physique',
    'Carrosserie, châssis, moteur, électronique, kilométrage, intérieur, extérieur et documents.'
  ),
  (
    'Photos et vidéos obligatoires',
    'Photos normalisées, vidéos de fonctionnement, relevé kilométrique et anomalies constatées.'
  ),
  (
    'Rapport CarAudit365',
    'Résultats, observations, photos, vidéos et réserves éventuelles.'
  ),
  (
    'Validation et publication',
    "L'annonce est publiée avec son statut de vérification et un lien vers le rapport."
  ),
];

/// Particulier / professionnel : droits de chaque espace vendeur.
const List<(String, String, String)> kSellerRights = [
  ('Déposer une annonce', 'Oui', 'Oui'),
  ('Vérification obligatoire', 'Oui', 'Oui'),
  ('Ajouter photos et vidéos', 'Oui', 'Oui'),
  ('Consulter les rapports', 'Oui', 'Oui'),
  ('Gérer plusieurs véhicules', 'Limité', 'Oui'),
  ('Créer un showroom', 'Non', 'Oui'),
  ('Gérer les collaborateurs', 'Non', 'Oui'),
  ('Statistiques commerciales', 'Basiques', 'Avancées'),
  ('Gestion du stock', 'Non', 'Oui'),
  ('Badge vendeur vérifié', 'Oui', 'Oui'),
];

/// Modèle économique (affiché dans l'espace professionnel).
const List<(String, String)> kRevenueModel = [
  ('Vente de pièces', 'Commission sur transaction'),
  (
    'Vente automobile particulier',
    'Frais de vérification + options de visibilité'
  ),
  ('Vente automobile professionnel', 'Abonnement mensuel'),
  ('Showroom automobile', 'Abonnement Premium'),
  ('Inspection véhicule', 'Facturation par inspection'),
  ('Annonces sponsorisées', 'Publicité payante'),
  ('Mise en avant', 'Paiement pour visibilité supplémentaire'),
  ('Rapport CarAudit365', 'Vente de rapports complémentaires'),
];

/// Motifs de signalement d'une annonce.
const List<String> kReportReasons = [
  'Annonce frauduleuse',
  'Véhicule déjà vendu',
  'Prix ou caractéristiques incohérents',
  'Photos ne correspondant pas au véhicule',
  'Autre',
];
