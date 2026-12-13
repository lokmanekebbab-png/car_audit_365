import 'package:caraudit/marketplace/market_models.dart';
import 'package:caraudit/marketplace/pro_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('numéros fiscaux algériens', () {
    expect(validNif('002425007462253'), isTrue);
    expect(validNif('0024 2500 7462 253'), isTrue);
    expect(validNif('12345'), isFalse);
    expect(validNis('002425010025170'), isTrue);
    expect(validRc('24B0074622-00/25'), isTrue);
    expect(validRc('abc'), isFalse);
    expect(validDzMobile('0555 12 34 56'), isTrue);
    expect(validDzMobile('+213661000000'), isTrue);
    expect(validDzMobile('0212345678'), isFalse);
  });

  test('particulier : 1 voiture tous les 90 jours, 10 pièces par mois', () {
    final now = DateTime.utc(2026, 12, 12);
    expect(const SellerQuota().canSellCar(now), isTrue);
    final q = SellerQuota(lastCarAt: now.subtract(const Duration(days: 30)));
    expect(q.canSellCar(now), isFalse);
    expect(q.nextCarAt(), DateTime.utc(2027, 2, 10));
    expect(
        SellerQuota(lastCarAt: now.subtract(const Duration(days: 90)))
            .canSellCar(now),
        isTrue);
    final p = SellerQuota(partsPeriod: 202612, partsCount: 9);
    expect(p.partsLeft(now), 1);
    expect(p.partsLeft(DateTime.utc(2027, 1, 2)), 10);
  });

  test('commissions par catégorie', () {
    expect(commissionFor(PartCategory.spareParts, 10000), 500);
    expect(commissionFor(PartCategory.oils, 3000), 150);
    expect(commissionFor(PartCategory.tyres, 20000), 600);
    expect(commissionFor(PartCategory.tools, 1000), 30);
  });

  test('abonnement pro actif dès le paiement (documents envoyés), suspendu si refusé', () {
    final now = DateTime(2026, 12, 12);
    ProAccount p(ProStatus s, DateTime? until) => ProAccount(
        uid: 'u',
        businessName: 'X',
        activity: ProActivity.parts,
        rc: '',
        nif: '',
        nis: '',
        wilaya: '',
        status: s,
        paidUntil: until);
    expect(p(ProStatus.pending, now.add(const Duration(days: 5))).active(now),
        isTrue);
    expect(p(ProStatus.pending, null).active(now), isFalse);
    expect(p(ProStatus.rejected, now.add(const Duration(days: 5))).active(now),
        isFalse);
    expect(p(ProStatus.approved, null).active(now), isFalse);
    expect(p(ProStatus.approved, now.add(const Duration(days: 5))).active(now),
        isTrue);
    expect(p(ProStatus.approved, now.add(const Duration(days: 5))).daysLeft(now),
        5);
  });

  test('avis : moyenne', () {
    SellerReview r(int n) => SellerReview(
        id: '$n',
        kind: 'order',
        sellerUid: 's',
        buyerUid: 'b',
        buyerName: 'B',
        rating: n,
        createdAt: DateTime(2026));
    final a = SellerRating.of([r(5), r(4), r(3)]);
    expect(a.average, 4);
    expect(a.count, 3);
  });
}
