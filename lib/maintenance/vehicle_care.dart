/// Santé du véhicule : contrôle mensuel guidé, note sur 100 par grande
/// partie (mécanique à tôlerie) et conseils personnalisés.
///
/// Tout est calculé sur le téléphone à partir du carnet (interventions,
/// pleins, échéances) et des contrôles du propriétaire, enregistrés dans son
/// espace privé (users/{uid}/private/care_{vin}).
library;

import 'fuel_stats.dart';
import 'maintenance_model.dart';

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

/// Grandes parties du véhicule, avec leur poids dans la note globale.
enum CareArea {
  engine('engine', 'Moteur', 24),
  brakes('brakes', 'Freins', 18),
  tires('tires', 'Pneus', 14),
  battery('battery', 'Batterie', 10),
  body('body', 'Carrosserie et tôlerie', 10),
  visibility('visibility', 'Éclairage et visibilité', 10),
  interior('interior', 'Intérieur', 7),
  aircon('aircon', 'Climatisation', 7);

  final String code;
  final String label;
  final int weight;
  const CareArea(this.code, this.label, this.weight);
}

/// État d'un point de contrôle.
enum CheckState {
  ok('ok', 'Bon'),
  watch('watch', 'À surveiller'),
  bad('bad', 'À réparer');

  final String code;
  final String label;
  const CheckState(this.code, this.label);
  static CheckState? of(String? c) {
    for (final s in values) {
      if (s.code == c) return s;
    }
    return null;
  }
}

/// Un point du contrôle mensuel (5 minutes, sans outil).
class CheckItem {
  final String code;
  final CareArea area;
  final String label;
  final String how;
  const CheckItem(this.code, this.area, this.label, this.how);
}

const kCheckItems = <CheckItem>[
  CheckItem('oil_level', CareArea.engine, "Niveau d'huile moteur",
      'Moteur froid, voiture à plat : la jauge doit être entre MIN et MAX.'),
  CheckItem('coolant', CareArea.engine, 'Liquide de refroidissement',
      'Moteur froid seulement : le niveau du vase doit être entre MIN et MAX.'),
  CheckItem('leaks', CareArea.engine, 'Taches sous la voiture',
      "Regarde le sol où la voiture a dormi : huile, eau ou liquide coloré ?"),
  CheckItem('warning_lights', CareArea.engine, 'Voyants au tableau de bord',
      'Au démarrage, tous les voyants doivent s\'éteindre après quelques secondes.'),
  CheckItem('brake_fluid', CareArea.brakes, 'Liquide de frein',
      'Le niveau du bocal doit être proche du MAX. S\'il baisse, fais contrôler les freins.'),
  CheckItem('brake_feel', CareArea.brakes, 'Freinage',
      'Pas de bruit métallique, pas de vibration, la voiture ne tire pas d\'un côté.'),
  CheckItem('tyre_pressure', CareArea.tires, 'Pression des pneus',
      'À froid, à la station : compare avec l\'étiquette dans la portière conducteur.'),
  CheckItem('tyre_tread', CareArea.tires, 'Usure des pneus',
      'Les témoins d\'usure (1,6 mm) ne doivent pas être atteints, pas de hernie ni de coupure.'),
  CheckItem('spare', CareArea.tires, 'Roue de secours et cric',
      'Roue gonflée, cric et clé présents dans le coffre.'),
  CheckItem('battery_start', CareArea.battery, 'Démarrage du moteur',
      'Le moteur démarre du premier coup, sans démarreur qui « traîne ».'),
  CheckItem('battery_terminals', CareArea.battery, 'Cosses de la batterie',
      'Pas de poudre blanche ou verte sur les bornes, câbles bien serrés.'),
  CheckItem('rust', CareArea.body, 'Rouille',
      'Bas de caisse, passages de roue, bas des portières et du hayon.'),
  CheckItem('dents', CareArea.body, 'Chocs, rayures et peinture',
      'Fais le tour : nouvelles rayures, peinture qui cloque ou se décolore ?'),
  CheckItem('lights', CareArea.visibility, 'Feux et clignotants',
      'Allume tout devant un mur : codes, phares, stop, clignotants, recul.'),
  CheckItem('wipers', CareArea.visibility, 'Essuie-glaces et lave-glace',
      'Les balais essuient sans traces ni bruit, le réservoir est plein.'),
  CheckItem('windshield', CareArea.visibility, 'Pare-brise',
      'Un impact se répare tant qu\'il est plus petit qu\'une pièce de 20 DA.'),
  CheckItem('seatbelts', CareArea.interior, 'Ceintures et sièges',
      'Chaque ceinture se bloque d\'un coup sec et s\'enroule bien.'),
  CheckItem('cabin', CareArea.interior, 'Habitacle',
      'Propreté, odeur d\'humidité, tapis mouillés, buée qui ne part pas.'),
  CheckItem('ac_cold', CareArea.aircon, 'Climatisation',
      'Air bien froid en 2 minutes, sans mauvaise odeur. Fais-la tourner même en hiver.'),
];

CheckItem? checkItem(String code) {
  for (final i in kCheckItems) {
    if (i.code == code) return i;
  }
  return null;
}

/// Un contrôle fait par le propriétaire.
class CareCheck {
  final DateTime date;
  final int? km;
  final Map<String, CheckState> items;

  /// Pressions mesurées (bar) : avant gauche, avant droit, arrière gauche,
  /// arrière droit ; et pressions recommandées avant / arrière.
  final List<double?> pressures;
  final double? recFront;
  final double? recRear;

  /// Tension de la batterie, moteur coupé (volts).
  final double? batteryVolts;

  const CareCheck(
      {required this.date,
      this.km,
      this.items = const {},
      this.pressures = const [null, null, null, null],
      this.recFront,
      this.recRear,
      this.batteryVolts});

  /// Pression trop basse d'au moins 0,2 bar sur une roue.
  bool get lowPressure {
    for (var i = 0; i < pressures.length; i++) {
      final p = pressures[i];
      final rec = i < 2 ? recFront : recRear;
      if (p != null && rec != null && p < rec - 0.15) return true;
    }
    return false;
  }

  /// État de la batterie d'après sa tension (moteur coupé depuis 1 h).
  static CheckState? voltsState(double? v) => v == null
      ? null
      : v >= 12.4
          ? CheckState.ok
          : v >= 12.2
              ? CheckState.watch
              : CheckState.bad;

  /// États effectifs : mesures comprises.
  Map<String, CheckState> get effective {
    final m = {...items};
    if (lowPressure && m['tyre_pressure'] != CheckState.bad) {
      m['tyre_pressure'] = CheckState.watch;
    }
    final v = voltsState(batteryVolts);
    if (v != null &&
        (m['battery_start'] == null || v.index > m['battery_start']!.index)) {
      m['battery_start'] = v;
    }
    return m;
  }

  Map<String, Object?> toMap() => {
        'date': date.toIso8601String(),
        'km': km,
        'items': {for (final e in items.entries) e.key: e.value.code},
        'pressures': pressures,
        'recFront': recFront,
        'recRear': recRear,
        'batteryVolts': batteryVolts,
      };

  factory CareCheck.fromMap(Map<String, dynamic> m) {
    double? d(Object? v) => (v as num?)?.toDouble();
    final p = (m['pressures'] as List?) ?? const [];
    return CareCheck(
      date: _date(m['date']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      km: (m['km'] as num?)?.toInt(),
      items: {
        for (final e in ((m['items'] as Map?) ?? const {}).entries)
          if (CheckState.of(e.value as String?) != null)
            '${e.key}': CheckState.of(e.value as String?)!
      },
      pressures: [for (var i = 0; i < 4; i++) i < p.length ? d(p[i]) : null],
      recFront: d(m['recFront']),
      recRear: d(m['recRear']),
      batteryVolts: d(m['batteryVolts']),
    );
  }
}

/// Priorité d'un conseil.
enum AdviceLevel { urgent, soon, tip }

/// Conseil personnalisé (texte en français, traduit à l'affichage ;
/// [args] remplit les {…}).
class CareAdvice {
  final CareArea area;
  final AdviceLevel level;
  final String title;
  final String body;
  final Map<String, Object> args;
  const CareAdvice(this.area, this.level, this.title, this.body,
      [this.args = const {}]);
}

class AreaHealth {
  final CareArea area;
  final int score; // 0–100
  /// Faux si on n'a ni contrôle récent ni intervention pour cette partie.
  final bool known;
  const AreaHealth(this.area, this.score, this.known);
}

class HealthReport {
  final int score; // 0–100
  final List<AreaHealth> areas;
  final List<CareAdvice> advice; // le plus urgent d'abord
  final CareCheck? lastCheck;
  final DateTime? nextCheck;

  const HealthReport(
      {required this.score,
      required this.areas,
      required this.advice,
      required this.lastCheck,
      required this.nextCheck});

  static String labelFor(int s) => s >= 85
      ? 'Très bon état'
      : s >= 70
          ? 'Bon état'
          : s >= 50
              ? 'À surveiller'
              : 'Entretien nécessaire';
}

/// Partie du véhicule concernée par une intervention.
CareArea? areaOf(MaintenanceType t) => switch (t) {
      MaintenanceType.oil ||
      MaintenanceType.filters ||
      MaintenanceType.timing ||
      MaintenanceType.engine ||
      MaintenanceType.cooling ||
      MaintenanceType.transmission ||
      MaintenanceType.clutch ||
      MaintenanceType.exhaust ||
      MaintenanceType.ignition ||
      MaintenanceType.fuelSystem ||
      MaintenanceType.lpg ||
      MaintenanceType.fluids ||
      MaintenanceType.service =>
        CareArea.engine,
      MaintenanceType.brakes ||
      MaintenanceType.suspension ||
      MaintenanceType.steering =>
        CareArea.brakes,
      MaintenanceType.tires => CareArea.tires,
      MaintenanceType.battery || MaintenanceType.electrical => CareArea.battery,
      MaintenanceType.body || MaintenanceType.accident => CareArea.body,
      MaintenanceType.lighting ||
      MaintenanceType.glass ||
      MaintenanceType.wipers =>
        CareArea.visibility,
      MaintenanceType.interior => CareArea.interior,
      MaintenanceType.aircon => CareArea.aircon,
      _ => null,
    };

/// Intervalle conseillé entre deux contrôles.
const kCheckEveryDays = 30;

HealthReport computeHealth({
  required List<MaintenanceEntry> entries,
  required CarnetStats stats,
  FuelStats? fuel,
  VehicleCard? card,
  List<CareCheck> checks = const [],
  DateTime? today,
}) {
  final now = today ?? DateTime.now();
  final km = stats.lastKm;
  final penalty = {for (final a in CareArea.values) a: 0};
  final known = <CareArea>{};
  final advice = <CareAdvice>[];
  void hit(CareArea a, int p) => penalty[a] = penalty[a]! + p;

  // 1. Dernier contrôle du propriétaire (valable 90 jours).
  final sortedChecks = [...checks]..sort((a, b) => b.date.compareTo(a.date));
  final last = sortedChecks.isEmpty ? null : sortedChecks.first;
  if (last != null && now.difference(last.date).inDays <= 90) {
    for (final e in last.effective.entries) {
      final item = checkItem(e.key);
      if (item == null) continue;
      known.add(item.area);
      if (e.value == CheckState.watch) {
        hit(item.area, 12);
        advice.add(CareAdvice(
            item.area,
            AdviceLevel.soon,
            item.label,
            'Noté « à surveiller » au dernier contrôle. {how}',
            {'how': item.how}));
      } else if (e.value == CheckState.bad) {
        hit(item.area, 35);
        advice.add(CareAdvice(item.area, AdviceLevel.urgent, item.label,
            'Noté « à réparer » au dernier contrôle : montre-le à un garagiste rapidement.'));
      }
    }
    if (last.lowPressure) {
      advice.add(const CareAdvice(
          CareArea.tires,
          AdviceLevel.soon,
          'Pneus sous-gonflés',
          'Un pneu sous-gonflé s\'use plus vite, freine moins bien et augmente la consommation. Regonfle à froid.'));
    }
    final v = CareCheck.voltsState(last.batteryVolts);
    if (v != null && v != CheckState.ok) {
      advice.add(CareAdvice(
          CareArea.battery,
          v == CheckState.bad ? AdviceLevel.urgent : AdviceLevel.soon,
          'Batterie faible ({v} V)',
          'Une batterie en bon état affiche au moins 12,4 V moteur coupé. Fais-la tester (gratuit chez la plupart des vendeurs de batteries).',
          {'v': last.batteryVolts!.toStringAsFixed(1)}));
    }
  }

  // 2. Échéances du carnet en retard ou proches.
  for (final d in stats.due) {
    final t = MaintenanceType.values.where((t) => t.label == d.label);
    final area =
        t.isEmpty ? CareArea.engine : (areaOf(t.first) ?? CareArea.engine);
    if (d.overdue) {
      hit(area, 25);
      advice.add(CareAdvice(
          area,
          AdviceLevel.urgent,
          '{what} : échéance dépassée',
          'Prévue dans ton carnet et pas encore faite.',
          {'what': d.label}));
    } else if (d.soon) {
      hit(area, 5);
      advice.add(CareAdvice(
          area,
          AdviceLevel.soon,
          '{what} : bientôt',
          'Échéance proche dans ton carnet : prends rendez-vous.',
          {'what': d.label}));
    }
  }

  // 3. Règles d'entretien générales selon le kilométrage et l'âge.
  MaintenanceEntry? lastOf(Set<MaintenanceType> t) {
    final l = entries.where((e) => t.contains(e.type)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return l.isEmpty ? null : l.first;
  }

  for (final e in entries) {
    final a = areaOf(e.type);
    if (a != null && now.difference(e.date).inDays < 365 * 2) known.add(a);
  }
  final hasDue = stats.due.map((d) => d.label).toSet();
  final carYear = card?.firstRegistration?.year ?? card?.year;
  final carAge = carYear == null ? null : now.year - carYear;

  // Vidange : 10 000 km ou 1 an (gasoil et essence modernes : jusqu'à 15 000).
  final oil = lastOf({MaintenanceType.oil, MaintenanceType.service});
  if (!hasDue.contains(MaintenanceType.oil.label)) {
    if (oil == null) {
      advice.add(const CareAdvice(
          CareArea.engine,
          AdviceLevel.tip,
          'Note ta dernière vidange',
          'Ajoute-la dans le carnet (date et kilométrage) : l\'appli te dira quand faire la prochaine.'));
    } else {
      final kmSince = km - oil.mileage;
      final days = now.difference(oil.date).inDays;
      if (kmSince >= 10000 || days >= 365) {
        hit(CareArea.engine, 20);
        advice.add(CareAdvice(
            CareArea.engine,
            AdviceLevel.urgent,
            'Vidange à faire',
            'Dernière vidange il y a {km} km / {m} mois. Huile + filtre à huile, tous les 10 000 km ou chaque année.',
            {'km': kmSince, 'm': (days / 30.4).floor()}));
      } else if (kmSince >= 8500 || days >= 330) {
        hit(CareArea.engine, 5);
        advice.add(CareAdvice(
            CareArea.engine,
            AdviceLevel.soon,
            'Vidange bientôt',
            'Dernière vidange il y a {km} km. Prévois-la dans les prochaines semaines.',
            {'km': kmSince}));
      }
    }
  }

  // Distribution : vers 90 000 km ou 6 ans (selon constructeur).
  final timing = lastOf({MaintenanceType.timing});
  final timingKm = km - (timing?.mileage ?? 0);
  final timingAge = timing == null ? carAge : now.year - timing.date.year;
  if (!hasDue.contains(MaintenanceType.timing.label) &&
      (timingKm >= 90000 || (timingAge != null && timingAge >= 6)) &&
      km > 0) {
    hit(CareArea.engine, timing == null ? 10 : 20);
    advice.add(CareAdvice(
        CareArea.engine,
        timing == null ? AdviceLevel.soon : AdviceLevel.urgent,
        'Courroie de distribution',
        timing == null
            ? 'Aucun changement noté dans le carnet. À {km} km, vérifie sur tes factures si elle a été changée (certains moteurs ont une chaîne, sans entretien) : une courroie qui casse peut détruire le moteur.'
            : 'Changée il y a {d} km. La plupart des constructeurs demandent de la changer vers 90 000 km ou 6 ans, avec la pompe à eau.',
        {'km': km, 'd': timingKm}));
  }

  // Freins : contrôle tous les 20 000 km, liquide tous les 2 ans.
  final brakes = lastOf({MaintenanceType.brakes});
  if (brakes != null && km - brakes.mileage >= 40000) {
    hit(CareArea.brakes, 10);
    advice.add(CareAdvice(
        CareArea.brakes,
        AdviceLevel.soon,
        'Contrôle des freins',
        'Plaquettes et disques vus il y a {km} km. Fais-les contrôler, et le liquide de frein tous les 2 ans.',
        {'km': km - brakes.mileage}));
  }

  // Batterie : 4 à 5 ans de vie, moins avec la chaleur.
  final battery = lastOf({MaintenanceType.battery});
  final batAge = battery == null ? carAge : now.year - battery.date.year;
  if (batAge != null && batAge >= 4) {
    hit(CareArea.battery, 12);
    advice.add(CareAdvice(
        CareArea.battery,
        AdviceLevel.soon,
        'Batterie de {n} ans ou plus',
        'La chaleur de l\'été algérien use les batteries : au-delà de 4 ans, fais-la tester avant qu\'elle ne te lâche.',
        {'n': batAge}));
  }

  // Pneus : 5 ans maximum, même peu usés.
  final tires = lastOf({MaintenanceType.tires});
  final tireAge = tires == null ? carAge : now.year - tires.date.year;
  if (tireAge != null && tireAge >= 5) {
    hit(CareArea.tires, 12);
    advice.add(CareAdvice(
        CareArea.tires,
        AdviceLevel.soon,
        'Pneus de {n} ans ou plus',
        'Le caoutchouc durcit et craquelle avec le soleil : au-delà de 5 ans, fais vérifier les pneus (date DOT sur le flanc).',
        {'n': tireAge}));
  }

  // Climatisation : recharge et filtre d'habitacle tous les 2 ans.
  final ac = lastOf({MaintenanceType.aircon});
  if (ac != null && now.difference(ac.date).inDays > 730) {
    hit(CareArea.aircon, 8);
    advice.add(const CareAdvice(
        CareArea.aircon,
        AdviceLevel.tip,
        'Entretien de la climatisation',
        'Recharge, désinfection et filtre d\'habitacle tous les 2 ans, idéalement avant l\'été.'));
  }

  // Consommation qui augmente.
  final drift = fuel?.drifting;
  if (drift != null) {
    hit(CareArea.engine, 10);
    advice.add(CareAdvice(
        CareArea.engine,
        AdviceLevel.soon,
        'Consommation en hausse de {p} %',
        'Vérifie d\'abord la pression des pneus, puis le filtre à air, les bougies (essence) ou les injecteurs (gasoil). Un frein qui frotte fait aussi consommer plus.',
        {'p': (drift.lastDrift! * 100).round()}));
  }

  // Contrôle mensuel.
  final nextCheck = last?.date.add(const Duration(days: kCheckEveryDays));
  if (last == null) {
    advice.add(const CareAdvice(
        CareArea.tires,
        AdviceLevel.tip,
        'Fais ton premier contrôle',
        '5 minutes, sans outil : huile, pneus, feux, batterie… La note de santé devient plus précise.'));
  } else if (nextCheck != null && !nextCheck.isAfter(now)) {
    advice.add(const CareAdvice(
        CareArea.tires,
        AdviceLevel.soon,
        'Contrôle du mois à faire',
        'Pression des pneus et niveaux : une fois par mois et avant chaque long trajet.'));
  }

  final areas = [
    for (final a in CareArea.values)
      AreaHealth(a, (100 - penalty[a]!).clamp(0, 100), known.contains(a))
  ];
  final w = CareArea.values.fold(0, (s, a) => s + a.weight);
  var score =
      (areas.fold(0, (s, h) => s + h.score * h.area.weight) / w).round();
  // Une partie « à réparer » ne peut pas cacher dans la moyenne.
  final worst = areas.map((a) => a.score).reduce((a, b) => a < b ? a : b);
  if (worst < 50 && score > worst + 30) score = worst + 30;
  advice.sort((a, b) => a.level.index.compareTo(b.level.index));
  return HealthReport(
      score: score,
      areas: areas,
      advice: advice,
      lastCheck: last,
      nextCheck: nextCheck);
}

// ------------------------------------------------------- Fiches pratiques

class CareGuide {
  final String code;
  final CareArea area;
  final String title;
  final List<String> tips;
  const CareGuide(this.code, this.area, this.title, this.tips);
}

/// Fiches pratiques rédigées par CarAudit365 (plus tard : garagistes et
/// créateurs du métier).
const kCareGuides = <CareGuide>[
  CareGuide('oil', CareArea.engine, 'Vidange et filtres', [
    'Huile et filtre à huile tous les 10 000 km ou chaque année, le premier atteint.',
    'Utilise l\'huile indiquée dans le manuel (ex. 5W30, 10W40) : la bonne norme compte plus que la marque.',
    'Filtre à air tous les 20 000 km, plus souvent si tu roules dans le sable ou la poussière.',
    'Garde chaque facture : elle augmente la valeur de revente.',
  ]),
  CareGuide('cooling', CareArea.engine, 'Refroidissement et chaleur', [
    'Ne jamais ouvrir le bouchon du radiateur moteur chaud.',
    'Utilise du liquide de refroidissement, pas de l\'eau seule : il protège aussi de la corrosion.',
    'Si l\'aiguille de température monte : coupe la clim, mets le chauffage à fond et arrête-toi dès que possible.',
    'Fais contrôler le ventilateur et les durites avant l\'été.',
  ]),
  CareGuide('timing', CareArea.engine, 'Courroie de distribution', [
    'Change-la au kilométrage ou à l\'âge indiqué par le constructeur (souvent 60 000 à 120 000 km ou 5 à 6 ans).',
    'Change la pompe à eau et les galets en même temps : la main-d\'œuvre est la même.',
    'À l\'achat d\'une voiture d\'occasion sans facture, considère qu\'elle est à faire.',
  ]),
  CareGuide('fuel', CareArea.engine, 'Consommer moins', [
    'Pneus bien gonflés : jusqu\'à 3 % d\'économie.',
    'Accélère doucement et passe les rapports tôt (vers 2 000 tr/min en gasoil, 2 500 en essence).',
    'Anticipe : relâche l\'accélérateur au lieu de freiner au dernier moment.',
    'Vide le coffre et retire la galerie de toit quand tu ne t\'en sers pas.',
    'Au-delà de 90 km/h, la clim fenêtres fermées consomme moins que les fenêtres ouvertes.',
  ]),
  CareGuide('lpg', CareArea.engine, 'Rouler au GPL (Sirghaz)', [
    'Fais installer le kit uniquement par un installateur agréé, avec réception au service des mines.',
    'Démarre et roule un peu à l\'essence chaque semaine pour garder le circuit essence en bon état.',
    'Contrôle le réservoir GPL et les filtres GPL tous les 20 000 km.',
    'Les bougies s\'usent plus vite au GPL : contrôle-les plus souvent.',
  ]),
  CareGuide('brakes', CareArea.brakes, 'Freins', [
    'Fais contrôler plaquettes et disques tous les 20 000 km.',
    'Bruit métallique, vibration ou pédale molle : va au garage sans attendre.',
    'Le liquide de frein se change tous les 2 ans, il absorbe l\'humidité.',
    'En descente longue, utilise le frein moteur (rapport inférieur) pour ne pas surchauffer les freins.',
  ]),
  CareGuide('tires', CareArea.tires, 'Pneus', [
    'Contrôle la pression une fois par mois, à froid, roue de secours comprise.',
    'Ajoute 0,2 à 0,3 bar pour un long trajet chargé (voir étiquette de portière).',
    'Permute avant et arrière tous les 10 000 km pour une usure égale.',
    'Une usure d\'un seul côté = parallélisme à refaire.',
    'Remplace les pneus à 1,6 mm de gomme ou après 5 à 6 ans, même s\'ils semblent bons.',
  ]),
  CareGuide('battery', CareArea.battery, 'Batterie', [
    'Une batterie dure 4 à 5 ans, moins avec la chaleur.',
    'Moteur coupé, elle doit afficher au moins 12,4 V ; moins de 12,2 V = à recharger ou changer.',
    'Nettoie les cosses oxydées avec de l\'eau chaude et du bicarbonate, puis graisse-les.',
    'Si la voiture dort plus de 2 semaines, fais-la tourner 20 minutes ou débranche la borne négative.',
  ]),
  CareGuide('body', CareArea.body, 'Carrosserie et tôlerie', [
    'Lave la voiture toutes les 2 semaines, et le dessous après la pluie, la mer ou le sel.',
    'Traite un point de rouille dès qu\'il apparaît : ponçage, antirouille, peinture.',
    'Une cire 2 à 3 fois par an protège la peinture du soleil.',
    'Gare-toi à l\'ombre ou sous une housse : le soleil décolore la peinture et craquelle le tableau de bord.',
    'Après un accident, demande une facture détaillée de tôlerie et garde les photos avant / après.',
  ]),
  CareGuide('sand', CareArea.body, 'Sable, poussière et vent', [
    'Après un vent de sable, rince la voiture à l\'eau avant de l\'essuyer, pour ne pas rayer la peinture.',
    'Change plus souvent le filtre à air et le filtre d\'habitacle.',
    'Ne fais pas fonctionner les essuie-glaces à sec sur un pare-brise couvert de sable.',
  ]),
  CareGuide('visibility', CareArea.visibility, 'Éclairage et visibilité', [
    'Vérifie tous les feux une fois par mois devant un mur ou une vitrine.',
    'Change les balais d\'essuie-glace chaque année, avant l\'hiver.',
    'Fais réparer un impact de pare-brise vite : la chaleur le transforme en fissure.',
    'Des phares jaunis se rénovent (polissage) : la lumière peut doubler.',
  ]),
  CareGuide('interior', CareArea.interior, 'Intérieur', [
    'Aspire régulièrement : le sable abîme la moquette et les rails des sièges.',
    'Un pare-soleil protège le tableau de bord et garde l\'habitacle plus frais.',
    'Odeur d\'humidité ou buée persistante : vérifie les joints et le filtre d\'habitacle.',
  ]),
  CareGuide('aircon', CareArea.aircon, 'Climatisation', [
    'Fais tourner la clim 10 minutes chaque semaine, même en hiver, pour garder les joints souples.',
    'Recharge et désinfection tous les 2 ans, avant l\'été.',
    'Coupe la clim 2 minutes avant d\'arriver et laisse la ventilation : moins d\'odeurs et de moisissures.',
  ]),
  CareGuide('trip', CareArea.tires, 'Avant un long trajet', [
    'Pression des pneus (roue de secours comprise), niveaux d\'huile, de refroidissement et de lave-glace.',
    'Feux, essuie-glaces, freins : tout doit être parfait.',
    'Gilet, triangle, extincteur, trousse de secours, eau et chargeur de téléphone.',
    'Pause toutes les 2 heures. En été, roule tôt le matin ou le soir.',
  ]),
  CareGuide('sell', CareArea.body, 'Préparer la vente', [
    'Un carnet complet avec factures et photos rassure l\'acheteur et fait monter le prix.',
    'Fais le contrôle mensuel juste avant : la note de santé apparaît dans le PDF du carnet.',
    'Un lavage complet et un intérieur propre valent souvent plus qu\'ils ne coûtent.',
    'Prépare carte grise, contrôle technique et vignette à jour.',
  ]),
];
