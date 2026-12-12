import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'market_models.dart';

/// Source des données du Marketplace.
///
/// Version actuelle : catalogue de démonstration (exemples fictifs) gardé
/// en mémoire. La version Firebase (annonces, boutiques, modération par
/// l'admin) remplacera cette classe sans changer les écrans.
class MarketRepository {
  final DateTime Function() clock;
  MarketRepository({DateTime Function()? clock})
      : clock = clock ?? DateTime.now {
    _listings.addAll(_demoListings(this.clock()));
  }

  final List<CarListing> _listings = [];

  List<PartShop> get shops => _demoShops;
  List<PartProduct> get products => _demoProducts;
  List<Showroom> get showrooms => _demoShowrooms;
  List<InspectionCenter> get centers => _demoCenters;
  List<CarListing> get allListings => List.unmodifiable(_listings);

  PartShop? shop(String id) => shops.where((s) => s.id == id).firstOrNull;
  Showroom? showroom(String id) =>
      showrooms.where((s) => s.id == id).firstOrNull;
  CarListing? listing(String id) =>
      _listings.where((l) => l.id == id).firstOrNull;

  List<PartProduct> searchParts(PartFilter f) =>
      products.where((p) => f.matches(p, shop(p.shopId))).toList();

  List<CarListing> searchCars(CarFilter f) {
    final now = clock();
    final r = _listings.where((l) => f.matches(l, now)).toList()
      ..sort((a, b) {
        if (a.sponsored != b.sponsored) return a.sponsored ? -1 : 1;
        return b.createdAt.compareTo(a.createdAt);
      });
    return r;
  }

  List<CarListing> showroomCars(String showroomId) => _listings
      .where((l) => l.showroomId == showroomId && l.status.public)
      .toList();

  List<String> get productBrands =>
      (products.map((p) => p.brand).toSet().toList()..sort());

  /// Ajoute une annonce déposée par l'utilisateur (statut « En attente de
  /// vérification »). Rien n'est publié tant que l'inspection n'est pas
  /// validée.
  CarListing submit(CarListing l) {
    _listings.add(l);
    return l;
  }

  /// Un rapport ne peut servir qu'au véhicule inspecté : son empreinte de VIN
  /// doit correspondre.
  static bool reportMatches(InspectionReport r, String vin) =>
      r.vinHash == vinFingerprint(vin);
}

String vinFingerprint(String vin) =>
    sha256.convert(utf8.encode(vin.trim().toUpperCase())).toString();

final marketRepositoryProvider =
    Provider<MarketRepository>((ref) => MarketRepository());

/// Annonces favorites (identifiants).
class FavoritesNotifier extends StateNotifier<Set<String>> {
  FavoritesNotifier() : super(const {});
  void toggle(String id) =>
      state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};
}

final marketFavoritesProvider =
    StateNotifierProvider<FavoritesNotifier, Set<String>>(
        (ref) => FavoritesNotifier());

/// Annonces déposées par l'utilisateur sur cet appareil.
class MyListingsNotifier extends StateNotifier<List<CarListing>> {
  final MarketRepository repo;
  MyListingsNotifier(this.repo) : super(const []);

  void add(CarListing l) {
    repo.submit(l);
    state = [...state, l];
  }
}

final myListingsProvider =
    StateNotifierProvider<MyListingsNotifier, List<CarListing>>(
        (ref) => MyListingsNotifier(ref.watch(marketRepositoryProvider)));

// ───────────────────────── Données de démonstration ─────────────────────────
// Exemples fictifs : noms, numéros et annonces inventés pour la maquette.

const _demoShops = [
  PartShop(
      id: 'shop-cirta',
      name: 'Cirta Pièces Auto',
      kind: ShopKind.store,
      wilaya: 'Constantine',
      commune: 'El Khroub',
      phone: '+213 31 00 00 01',
      whatsapp: '+213 555 00 00 01',
      about:
          'Pièces de rechange toutes marques, livraison dans l\'Est algérien.',
      rating: 4.7,
      reviews: 128,
      verified: true),
  PartShop(
      id: 'shop-atlas',
      name: 'Atlas Lubrifiants',
      kind: ShopKind.importer,
      wilaya: 'Alger',
      commune: 'Rouiba',
      phone: '+213 23 00 00 02',
      whatsapp: '+213 555 00 00 02',
      about: 'Importateur d\'huiles et lubrifiants, distribution nationale.',
      rating: 4.5,
      reviews: 64,
      verified: true),
  PartShop(
      id: 'shop-sahel',
      name: 'Sahel Pneus & Jantes',
      kind: ShopKind.wholesaler,
      wilaya: 'Oran',
      commune: 'Es Sénia',
      phone: '+213 41 00 00 03',
      about: 'Grossiste pneumatiques et jantes.',
      rating: 4.2,
      reviews: 39),
  PartShop(
      id: 'shop-karim',
      name: 'Karim B.',
      kind: ShopKind.individual,
      wilaya: 'Sétif',
      commune: 'Sétif',
      phone: '+213 555 00 00 04',
      about: 'Vendeur particulier (accessoires uniquement).',
      rating: 4.0,
      reviews: 5),
];

const _clio4 =
    Fitment('Renault', model: 'Clio 4', yearFrom: 2012, yearTo: 2019);
const _symbol = Fitment('Renault', model: 'Symbol', yearFrom: 2013);
const _logan = Fitment('Dacia', model: 'Logan', yearFrom: 2012);
const _sandero = Fitment('Dacia', model: 'Sandero', yearFrom: 2012);
const _golf7 =
    Fitment('Volkswagen', model: 'Golf 7', yearFrom: 2013, yearTo: 2020);
const _p208 = Fitment('Peugeot', model: '208', yearFrom: 2012);
const _accent = Fitment('Hyundai', model: 'Accent', yearFrom: 2011);

const _demoProducts = [
  PartProduct(
      id: 'p1',
      title: 'Kit plaquettes de frein avant',
      brand: 'Bosch',
      category: PartCategory.spareParts,
      subCategory: 'Freinage',
      oemRef: '410608481R',
      makerRef: '0 986 494 595',
      price: 4900,
      stock: 14,
      shopId: 'shop-cirta',
      fits: [_clio4, _symbol, _logan, _sandero],
      description: 'Plaquettes avant avec témoin d\'usure.'),
  PartProduct(
      id: 'p2',
      title: 'Disques de frein avant (paire)',
      brand: 'Brembo',
      category: PartCategory.spareParts,
      subCategory: 'Freinage',
      oemRef: '402060010R',
      makerRef: '09.A727.11',
      price: 11500,
      stock: 6,
      shopId: 'shop-cirta',
      fits: [_clio4, _logan, _sandero]),
  PartProduct(
      id: 'p3',
      title: 'Kit de distribution + pompe à eau',
      brand: 'SKF',
      category: PartCategory.spareParts,
      subCategory: 'Moteur',
      oemRef: '119A09453R',
      makerRef: 'VKMC 06134',
      price: 18900,
      stock: 3,
      shopId: 'shop-cirta',
      fits: [
        Fitment('Renault', model: 'Clio 4', yearFrom: 2012, engine: '1.5 dCi'),
        Fitment('Dacia', model: 'Logan', yearFrom: 2012, engine: '1.5 dCi'),
      ]),
  PartProduct(
      id: 'p4',
      title: 'Amortisseurs avant (paire)',
      brand: 'Monroe',
      category: PartCategory.spareParts,
      subCategory: 'Suspension',
      makerRef: 'G16740',
      condition: ItemCondition.newItem,
      price: 14200,
      stock: 0,
      shopId: 'shop-cirta',
      fits: [_golf7]),
  PartProduct(
      id: 'p5',
      title: 'Huile moteur 5W-30 · 5 L',
      brand: 'Total',
      category: PartCategory.oils,
      subCategory: 'Huile moteur',
      makerRef: 'Quartz Ineo ECS',
      price: 6800,
      stock: 40,
      shopId: 'shop-atlas'),
  PartProduct(
      id: 'p6',
      title: 'Liquide de frein DOT 4 · 1 L',
      brand: 'Castrol',
      category: PartCategory.oils,
      subCategory: 'Liquide de frein',
      price: 1600,
      stock: 25,
      shopId: 'shop-atlas'),
  PartProduct(
      id: 'p7',
      title: 'Filtre à huile',
      brand: 'Mann-Filter',
      category: PartCategory.consumables,
      subCategory: 'Filtres',
      oemRef: '152089599R',
      makerRef: 'W 75/3',
      price: 950,
      stock: 60,
      shopId: 'shop-cirta',
      fits: [_clio4, _symbol, _logan, _sandero]),
  PartProduct(
      id: 'p8',
      title: 'Batterie 12 V 70 Ah',
      brand: 'Varta',
      category: PartCategory.consumables,
      subCategory: 'Batteries',
      makerRef: 'E39',
      price: 17500,
      stock: 8,
      shopId: 'shop-cirta'),
  PartProduct(
      id: 'p9',
      title: 'Bougies d\'allumage (x4)',
      brand: 'NGK',
      category: PartCategory.consumables,
      subCategory: 'Bougies',
      makerRef: 'BKR6E',
      price: 2400,
      stock: 30,
      shopId: 'shop-cirta',
      fits: [_p208, _accent]),
  PartProduct(
      id: 'p10',
      title: 'Tapis de sol caoutchouc (jeu de 4)',
      brand: 'CarAudit Select',
      category: PartCategory.accessories,
      subCategory: 'Tapis',
      condition: ItemCondition.newItem,
      price: 3500,
      stock: 12,
      shopId: 'shop-karim'),
  PartProduct(
      id: 'p11',
      title: 'Autoradio Android 9" CarPlay',
      brand: 'Pioneer',
      category: PartCategory.accessories,
      subCategory: 'Multimédia',
      condition: ItemCondition.refurbished,
      price: 32000,
      stock: 2,
      shopId: 'shop-karim'),
  PartProduct(
      id: 'p12',
      title: 'Pneu 185/65 R15 88H',
      brand: 'Michelin',
      category: PartCategory.tyres,
      subCategory: 'Pneus',
      makerRef: 'Primacy 4+',
      price: 13900,
      stock: 24,
      shopId: 'shop-sahel'),
  PartProduct(
      id: 'p13',
      title: 'Jantes alu 16" (jeu de 4)',
      brand: 'OZ Racing',
      category: PartCategory.tyres,
      subCategory: 'Jantes',
      condition: ItemCondition.used,
      price: 68000,
      stock: 1,
      shopId: 'shop-sahel',
      fits: [_golf7]),
  PartProduct(
      id: 'p14',
      title: 'Valise diagnostic OBD2 Bluetooth',
      brand: 'Launch',
      category: PartCategory.tools,
      subCategory: 'Valises OBD',
      price: 9800,
      stock: 10,
      shopId: 'shop-atlas'),
];

const _demoShowrooms = [
  Showroom(
      id: 'sr-prestige',
      name: 'AUTO PRESTIGE',
      city: 'Constantine',
      address: 'Zone d\'activités, Constantine',
      phone: '+213 31 00 00 10',
      whatsapp: '+213 555 00 00 10',
      about:
          'Showroom multimarque : véhicules neufs et occasions récentes, reprise et financement.',
      verified: true,
      rating: 4.8,
      brands: ['Peugeot', 'Volkswagen', 'Hyundai'],
      promotions: [
        'Entretien offert la première année sur les véhicules neufs',
        'Reprise de votre ancien véhicule après inspection',
      ],
      financing: true,
      financingNote: 'Financement possible via les banques partenaires.',
      reviews: [
        ShowroomReview('Samir', 5,
            'Accueil sérieux, rapport d\'inspection remis avant l\'achat.'),
        ShowroomReview('Nadia', 5, 'Véhicule conforme à l\'annonce.'),
        ShowroomReview(
            'Yacine', 4, 'Bon suivi, délai de livraison un peu long.'),
      ],
      galleryPhotos: 36,
      galleryVideos: 4),
  Showroom(
      id: 'sr-elbahia',
      name: 'EL BAHIA MOTORS',
      city: 'Oran',
      address: 'Boulevard du front de mer, Oran',
      phone: '+213 41 00 00 11',
      whatsapp: '+213 555 00 00 11',
      about: 'Distributeur de véhicules neufs, flotte entreprise.',
      verified: true,
      rating: 4.5,
      brands: ['Renault', 'Dacia', 'Fiat'],
      promotions: ['Remise flotte dès 3 véhicules'],
      financing: true,
      reviews: [ShowroomReview('Amine', 4, 'Bons prix sur les utilitaires.')],
      galleryPhotos: 18,
      galleryVideos: 2),
];

const _demoCenters = [
  InspectionCenter('Centre partenaire Constantine', 'Constantine',
      'Nouvelle ville Ali Mendjeli',
      mobile: true),
  InspectionCenter('Centre partenaire Alger', 'Alger', 'Bab Ezzouar',
      mobile: true),
  InspectionCenter('Centre partenaire Oran', 'Oran', 'Bir El Djir'),
  InspectionCenter('Centre partenaire Sétif', 'Sétif', 'Cité El Hidhab'),
];

InspectionReport _report(String id, String vin, DateTime date, int km,
        {List<String> reserves = const [], int photos = 24, int videos = 3}) =>
    InspectionReport(
      id: id,
      date: date,
      mileage: km,
      center: 'Centre partenaire Constantine',
      vinHash: vinFingerprint(vin),
      results: {
        for (final a in InspectionArea.values)
          a: (reserves.isNotEmpty &&
                  (a == InspectionArea.body || a == InspectionArea.interior))
              ? CheckResult.reserve
              : CheckResult.ok,
      },
      reserves: reserves,
      photos: photos,
      videos: videos,
    );

List<CarListing> _demoListings(DateTime now) {
  DateTime ago(int days) => now.subtract(Duration(days: days));
  CarListing car(
    String id,
    CarSpace space,
    String make,
    String model,
    String version,
    String vin,
    int year,
    int km,
    Fuel fuel,
    String cc,
    Gearbox g,
    BodyType b,
    int hp,
    int price,
    String wilaya, {
    String commune = '',
    SellerType seller = SellerType.individual,
    String sellerName = 'Particulier',
    String? showroom,
    ListingStatus status = ListingStatus.published,
    bool docs = true,
    InspectionReport? insp,
    String condition = 'Bon état général',
    List<String> history = const [],
    bool sponsored = false,
    int created = 3,
  }) =>
      CarListing(
        id: id,
        space: space,
        make: make,
        model: model,
        version: version,
        vin: vin,
        year: year,
        mileage: km,
        fuel: fuel,
        displacement: cc,
        gearbox: g,
        body: b,
        powerHp: hp,
        price: price,
        wilaya: wilaya,
        commune: commune,
        sellerType: seller,
        sellerName: sellerName,
        showroomId: showroom,
        sellerVerified: true,
        phone: '+213 555 00 00 20',
        status: status,
        documentsChecked: docs,
        inspection: insp,
        condition: condition,
        history: history,
        photoCount: 24,
        videoCount: 3,
        createdAt: ago(created),
        sponsored: sponsored,
      );

  const v1 = 'VF3MCYHZRPS012345', v2 = 'WVWZZZCDZPW012345';
  const v3 = 'VF15RBJ0D62012345', v4 = 'KMHCT41DAMU012345';
  const v5 = 'UU1DJF00X65012345', v6 = 'VF3LCYHZPPS054321';
  const v7 = 'WVWZZZAWZNU012345', v8 = 'VF1RJA00X68012345';
  return [
    car(
        'l1',
        CarSpace.recent,
        'Peugeot',
        '3008',
        'GT Line 1.5 BlueHDi',
        v1,
        2024,
        15000,
        Fuel.diesel,
        '1.5',
        Gearbox.automatic,
        BodyType.suv,
        130,
        7450000,
        'Constantine',
        commune: 'Constantine',
        seller: SellerType.pro,
        sellerName: 'AUTO PRESTIGE',
        showroom: 'sr-prestige',
        insp: _report('r1', v1, ago(6), 15000),
        history: ['Révision 15 000 km chez le concessionnaire (facture)'],
        sponsored: true,
        created: 2),
    car(
        'l2',
        CarSpace.recent,
        'Volkswagen',
        'Golf 8',
        'Life 1.0 TSI',
        v2,
        2023,
        28000,
        Fuel.petrol,
        '1.0',
        Gearbox.manual,
        BodyType.hatchback,
        110,
        5650000,
        'Constantine',
        commune: 'El Khroub',
        seller: SellerType.pro,
        sellerName: 'AUTO PRESTIGE',
        showroom: 'sr-prestige',
        insp: _report('r2', v2, ago(12), 28000),
        history: [
          'Vidange 20 000 km (facture)',
          'Remplacement plaquettes avant (facture)'
        ],
        created: 5),
    car(
        'l3',
        CarSpace.used,
        'Renault',
        'Clio 4',
        'Limited 1.5 dCi',
        v3,
        2017,
        112000,
        Fuel.diesel,
        '1.5',
        Gearbox.manual,
        BodyType.hatchback,
        90,
        2350000,
        'Alger',
        commune: 'Bab Ezzouar',
        insp: _report('r3', v3, ago(20), 112000, reserves: [
          'Rayure profonde porte arrière droite',
          'Usure siège conducteur'
        ]),
        condition: 'Bon état, deux réserves esthétiques',
        history: ['Distribution changée à 100 000 km (facture)'],
        created: 8),
    car(
        'l4',
        CarSpace.used,
        'Hyundai',
        'Accent',
        'GLS 1.6',
        v4,
        2019,
        76000,
        Fuel.petrol,
        '1.6',
        Gearbox.automatic,
        BodyType.sedan,
        123,
        2900000,
        'Oran',
        commune: 'Bir El Djir',
        insp: _report('r4', v4, ago(30), 76000),
        created: 10),
    car(
        'l5',
        CarSpace.used,
        'Dacia',
        'Logan',
        'Ambiance 1.4 MPI',
        v5,
        2013,
        168000,
        Fuel.lpg,
        '1.4',
        Gearbox.manual,
        BodyType.sedan,
        75,
        1450000,
        'Sétif',
        insp: _report('r5', v5, ago(45), 168000,
            reserves: ['Traces de corrosion bas de caisse']),
        condition: 'État correct pour l\'âge',
        created: 14),
    car(
        'l6',
        CarSpace.newCars,
        'Peugeot',
        '208',
        'Allure 1.2 PureTech',
        v6,
        2026,
        0,
        Fuel.petrol,
        '1.2',
        Gearbox.automatic,
        BodyType.hatchback,
        100,
        4390000,
        'Constantine',
        seller: SellerType.pro,
        sellerName: 'AUTO PRESTIGE',
        showroom: 'sr-prestige',
        insp: _report('r6', v6, ago(3), 0, photos: 20, videos: 1),
        condition: 'Neuf, zéro kilomètre',
        created: 1),
    car(
        'l7',
        CarSpace.newCars,
        'Volkswagen',
        'Polo',
        'Life 1.0 TSI',
        v7,
        2026,
        0,
        Fuel.petrol,
        '1.0',
        Gearbox.manual,
        BodyType.hatchback,
        95,
        4150000,
        'Constantine',
        seller: SellerType.pro,
        sellerName: 'AUTO PRESTIGE',
        showroom: 'sr-prestige',
        insp: _report('r7', v7, ago(4), 0, photos: 20, videos: 1),
        condition: 'Neuf, zéro kilomètre',
        created: 4),
    car(
        'l8',
        CarSpace.newCars,
        'Renault',
        'Symbol',
        'Life 1.6',
        v8,
        2026,
        0,
        Fuel.petrol,
        '1.6',
        Gearbox.manual,
        BodyType.sedan,
        115,
        3200000,
        'Oran',
        seller: SellerType.pro,
        sellerName: 'EL BAHIA MOTORS',
        showroom: 'sr-elbahia',
        insp: _report('r8', v8, ago(2), 0, photos: 20, videos: 1),
        condition: 'Neuf, zéro kilomètre',
        created: 2),
    // Annonce non vérifiée : jamais affichée au public.
    car(
        'l9',
        CarSpace.used,
        'Kia',
        'Picanto',
        '1.0',
        'KNABE511AET012345',
        2015,
        98000,
        Fuel.petrol,
        '1.0',
        Gearbox.manual,
        BodyType.hatchback,
        66,
        1300000,
        'Blida',
        status: ListingStatus.awaitingVerification,
        docs: false,
        created: 1),
  ];
}
