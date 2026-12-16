/// Offres de rapports vendues dans l'application (prix en dinars).
///
/// Pour changer un prix, il suffit de modifier cette liste.
class ReportOffer {
  final int reports;
  final int totalPrice;

  /// Prix total sans remise, pour afficher le prix barré.
  final int? fullPrice;
  final bool popular;

  const ReportOffer({
    required this.reports,
    required this.totalPrice,
    this.fullPrice,
    this.popular = false,
  });

  int get pricePerReport => (totalPrice / reports).round();

  int? get discountPercent =>
      fullPrice == null ? null : (100 - totalPrice * 100 / fullPrice!).round();

  String get label =>
      reports == 1 ? 'Vérifier 1 voiture' : 'Vérifier $reports voitures';
}

const List<ReportOffer> kReportOffers = [
  ReportOffer(reports: 1, totalPrice: 5000),
  ReportOffer(reports: 2, totalPrice: 9000, fullPrice: 10000, popular: true),
  ReportOffer(reports: 5, totalPrice: 22000, fullPrice: 25000),
];

/// Durée de validité d'un rapport acheté et non utilisé.
const Duration kCreditValidity = Duration(days: 183);

String formatDa(int amount) {
  final s = amount.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('\u00A0');
    b.write(s[i]);
  }
  // Isolé de gauche à droite : reste lisible dans un texte en arabe.
  return '\u2066$b\u00A0DA\u2069';
}

/// Diagnostic IA : réservé aux véhicules avec carnet payé. Prix fixés par le
/// serveur (worker/src/lib.js DIAG_OFFERS) : 1 = 150 DA, 5 = 600 DA.
const Map<int, int> kDiagOffers = {1: 150, 5: 600};
