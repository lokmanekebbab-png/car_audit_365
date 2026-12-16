/// Statistiques de consommation à partir des pleins du carnet.
///
/// Méthode « plein à plein » : entre deux pleins complets, les litres versés
/// (pleins partiels compris) divisés par les kilomètres parcourus donnent la
/// consommation réelle. Calcul séparé par énergie (essence, gasoil, GPL).
library;

import 'maintenance_model.dart';

/// Un intervalle entre deux pleins complets.
class FuelSegment {
  final FuelEnergy energy;
  final DateTime date; // date du plein qui ferme l'intervalle
  final int fromKm;
  final int toKm;
  final double liters;
  final int amount; // DA

  const FuelSegment(
      {required this.energy,
      required this.date,
      required this.fromKm,
      required this.toKm,
      required this.liters,
      required this.amount});

  int get km => toKm - fromKm;
  double get lPer100 => liters / km * 100;
  double get daPer100 => amount / km * 100;
}

/// Résultat par énergie.
class EnergyStats {
  final FuelEnergy energy;
  final List<FuelSegment> segments; // du plus ancien au plus récent
  final double liters; // tous les pleins
  final int amount; // tous les pleins
  final int fills;

  const EnergyStats(
      {required this.energy,
      required this.segments,
      required this.liters,
      required this.amount,
      required this.fills});

  int get km => segments.fold(0, (a, s) => a + s.km);

  /// Moyenne pondérée par les kilomètres (null si moins de 2 pleins complets).
  double? get avgLPer100 {
    final k = km;
    if (k <= 0) return null;
    return segments.fold(0.0, (a, s) => a + s.liters) / k * 100;
  }

  double? get avgDaPer100 {
    final k = km;
    if (k <= 0) return null;
    return segments.fold(0, (a, s) => a + s.amount) / k * 100;
  }

  double? get lastLPer100 => segments.isEmpty ? null : segments.last.lPer100;
  double? get bestLPer100 => segments.isEmpty
      ? null
      : segments.map((s) => s.lPer100).reduce((a, b) => a < b ? a : b);

  /// Hausse de la dernière consommation par rapport à la moyenne des
  /// précédentes (0,18 = +18 %). Null s'il n'y a pas assez de pleins.
  double? get lastDrift {
    if (segments.length < 3) return null;
    final prev = segments.sublist(0, segments.length - 1);
    final k = prev.fold(0, (a, s) => a + s.km);
    if (k <= 0) return null;
    final avg = prev.fold(0.0, (a, s) => a + s.liters) / k * 100;
    return segments.last.lPer100 / avg - 1;
  }
}

class FuelStats {
  final Map<FuelEnergy, EnergyStats> byEnergy;

  /// Dépense carburant par mois ('2026-03' → DA), tous pleins confondus.
  final Map<String, int> monthly;
  final int totalAmount;
  final double totalLiters;
  final int fills;

  /// Kilomètres parcourus par mois en moyenne (d'après les relevés des pleins).
  final double? kmPerMonth;

  const FuelStats(
      {required this.byEnergy,
      required this.monthly,
      required this.totalAmount,
      required this.totalLiters,
      required this.fills,
      required this.kmPerMonth});

  bool get isEmpty => fills == 0;

  /// Énergie principale (la plus utilisée en litres).
  EnergyStats? get main {
    if (byEnergy.isEmpty) return null;
    final l = byEnergy.values.toList()
      ..sort((a, b) => b.liters.compareTo(a.liters));
    return l.first;
  }

  /// Seuil d'alerte : +15 % par rapport à la moyenne.
  static const driftAlert = 0.15;

  /// Énergie dont la consommation vient d'augmenter anormalement.
  EnergyStats? get drifting {
    for (final e in byEnergy.values) {
      final d = e.lastDrift;
      if (d != null && d >= driftAlert) return e;
    }
    return null;
  }

  /// Économie réalisée grâce au GPL (DA), en comparant le coût aux 100 km
  /// au GPL et à l'essence sur les kilomètres faits au GPL.
  int? get lpgSavings {
    final g = byEnergy[FuelEnergy.gpl];
    final e = byEnergy[FuelEnergy.essence];
    final gc = g?.avgDaPer100, ec = e?.avgDaPer100;
    if (gc == null || ec == null || ec <= gc) return null;
    return ((ec - gc) * g!.km / 100).round();
  }

  /// Fin de série : 6 derniers mois, du plus ancien au plus récent.
  List<MapEntry<String, int>> lastMonths(DateTime now, [int n = 6]) => [
        for (var i = n - 1; i >= 0; i--)
          () {
            final d = DateTime(now.year, now.month - i);
            final k = monthKey(d);
            return MapEntry(k, monthly[k] ?? 0);
          }()
      ];

  static String monthKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';
}

FuelStats computeFuelStats(List<Expense> expenses, {String? cardFuel}) {
  final fuel = expenses.where((x) => x.kind == ExpenseKind.fuel).toList();
  final monthly = <String, int>{};
  var total = 0;
  var liters = 0.0;
  for (final x in fuel) {
    total += x.amount;
    liters += x.liters ?? 0;
    monthly.update(FuelStats.monthKey(x.date), (v) => v + x.amount,
        ifAbsent: () => x.amount);
  }
  final byEnergy = <FuelEnergy, EnergyStats>{};
  final fills = fuel.where((x) => x.isFill).toList();
  final groups = <FuelEnergy, List<Expense>>{};
  for (final x in fills) {
    (groups[x.energy ?? FuelEnergy.forCard(cardFuel)] ??= []).add(x);
  }
  for (final g in groups.entries) {
    // Ordre : kilométrage puis date (les pleins sans relevé restent comptés
    // dans les dépenses mais pas dans la consommation).
    final withKm = g.value.where((x) => x.mileage != null).toList()
      ..sort((a, b) {
        final c = a.mileage!.compareTo(b.mileage!);
        return c != 0 ? c : a.date.compareTo(b.date);
      });
    final segs = <FuelSegment>[];
    Expense? lastFull;
    var accL = 0.0;
    var accA = 0;
    for (final x in withKm) {
      if (lastFull == null) {
        if (x.fullTank) lastFull = x;
        continue;
      }
      accL += x.liters!;
      accA += x.amount;
      if (!x.fullTank) continue;
      final km = x.mileage! - lastFull.mileage!;
      // Intervalle plausible : 20 à 3 000 km, 2 à 40 L/100.
      if (km >= 20 && km <= 3000) {
        final l100 = accL / km * 100;
        if (l100 >= 2 && l100 <= 40) {
          segs.add(FuelSegment(
              energy: g.key,
              date: x.date,
              fromKm: lastFull.mileage!,
              toKm: x.mileage!,
              liters: accL,
              amount: accA));
        }
      }
      lastFull = x;
      accL = 0;
      accA = 0;
    }
    byEnergy[g.key] = EnergyStats(
        energy: g.key,
        segments: segs,
        liters: g.value.fold(0.0, (a, x) => a + x.liters!),
        amount: g.value.fold(0, (a, x) => a + x.amount),
        fills: g.value.length);
  }
  // Kilomètres par mois, d'après le premier et le dernier relevé.
  double? kmPerMonth;
  final read = fuel.where((x) => x.mileage != null).toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  if (read.length >= 2) {
    final days = read.last.date.difference(read.first.date).inDays;
    final km = read.last.mileage! - read.first.mileage!;
    if (days >= 14 && km > 0) kmPerMonth = km / days * 30.4;
  }
  return FuelStats(
      byEnergy: byEnergy,
      monthly: monthly,
      totalAmount: total,
      totalLiters: liters,
      fills: fuel.length,
      kmPerMonth: kmPerMonth);
}
