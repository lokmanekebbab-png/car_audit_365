import 'package:caraudit/ui/account/legal_texts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('les trois pages juridiques sont complètes', () {
    for (final k in LegalDocKind.values) {
      final d = LegalDoc.of(k);
      expect(d.sections.length, greaterThan(5), reason: d.title);
      for (final (t, b) in d.sections) {
        expect(t.trim(), isNotEmpty);
        expect(b.trim(), isNotEmpty, reason: t);
      }
    }
    final all = privacyPolicy.sections.map((s) => s.$2).join('\n');
    expect(all, contains('18-07'));
    expect(all, contains(CompanyInfo.dpo));
    expect(all, contains(CompanyInfo.rc));
    final terms = termsOfUse.sections.map((s) => s.$2).join('\n');
    expect(terms, contains(CompanyInfo.nif));
    expect(terms, contains('Chargily'));
  });
}
