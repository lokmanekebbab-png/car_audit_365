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
  test('les pages juridiques existent dans les 4 langues', () {
    for (final lang in ['fr', 'ar', 'en', 'zh']) {
      for (final k in LegalDocKind.values) {
        final d = LegalDoc.of(k, lang);
        expect(d.sections.length, LegalDoc.of(k).sections.length,
            reason: '$lang ${k.name}');
        final all = d.sections.map((s) => s.$2).join('\n');
        if (k != LegalDocKind.cookies) expect(all, contains(CompanyInfo.rc));
        expect(all, contains(CompanyInfo.dpo.split('@').last));
      }
      expect(LegalDoc.notice(lang).isEmpty, lang == 'fr');
    }
    expect(
        LegalDoc.of(LegalDocKind.terms, 'ar').title, isNot(termsOfUse.title));
  });
}
