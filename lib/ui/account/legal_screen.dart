import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/ui/account/legal_texts.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:flutter/material.dart';

/// Politique de confidentialité, conditions d'utilisation et cookies.
/// Textes disponibles en fr, ar, en et zh ; la version française fait foi.
class LegalScreen extends StatelessWidget {
  final LegalDocKind kind;
  const LegalScreen({super.key, required this.kind});

  @override
  Widget build(BuildContext context) {
    final lang = context.lang.name;
    final doc = LegalDoc.of(kind, lang);
    final notice = LegalDoc.notice(lang);
    return Scaffold(
      appBar: AppBar(title: Text(doc.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('${doc.title} | CARAUDIT365 | ALGERIA',
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(doc.updated,
              style: TextStyle(color: context.muted, fontSize: 13)),
          if (notice.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(notice,
                style: TextStyle(
                    color: context.muted,
                    fontSize: 13,
                    fontStyle: FontStyle.italic)),
          ],
          const SizedBox(height: 20),
          for (final (t, b) in doc.sections) ...[
            Text(t,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            SelectableText(b, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }
}
