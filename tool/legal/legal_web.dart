// Génère worker/src/legal.js : pages juridiques servies par le Worker
// (URL de la politique de confidentialité exigée par Google Play).
//   dart run tool/legal/legal_web.dart
import 'dart:convert';
import 'dart:io';

import 'package:caraudit/ui/account/legal_texts.dart';

void main() {
  final out = <String, dynamic>{};
  for (final k in LegalDocKind.values) {
    for (final lang in ['fr', 'ar', 'en', 'zh']) {
      final d = LegalDoc.of(k, lang);
      out['${k.name}_$lang'] = {
        'title': d.title,
        'updated': d.updated,
        'notice': LegalDoc.notice(lang),
        'sections': [
          for (final s in d.sections) [s.$1, s.$2]
        ],
      };
    }
  }
  File('worker/src/legal.js').writeAsStringSync(
      '// Généré par tool/legal/legal_web.dart depuis lib/ui/account/legal_texts*.dart.\n'
      '// Ne pas modifier à la main.\n'
      'export const LEGAL = ${const JsonEncoder.withIndent(' ').convert(out)};\n');
}
