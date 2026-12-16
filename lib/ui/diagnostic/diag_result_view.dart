import 'dart:io';

import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/diagnostic/diag_models.dart';
import 'package:caraudit/diagnostic/diag_pdf.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

Color diagUrgencyColor(DiagUrgency u) => switch (u) {
      DiagUrgency.green => CaTheme.success,
      DiagUrgency.orange => CaTheme.warning,
      DiagUrgency.red => CaTheme.danger,
    };

/// Résultat d'un diagnostic : urgence, causes probables, vérifications,
/// pièces, et partage de la fiche au garagiste (WhatsApp ou PDF).
class DiagResultView extends StatelessWidget {
  final DiagRecord record;
  const DiagResultView({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    final r = record.result;
    final lang = context.lang;
    final c = diagUrgencyColor(r.urgency);
    Widget title(String s) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(s,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        );
    Widget bullet(String s, {IconData icon = Icons.check, Color? color}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 18, color: color ?? context.muted),
            const SizedBox(width: 8),
            Expanded(child: Text(s, style: const TextStyle(height: 1.35))),
          ]),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        key: const Key('diag-urgency'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: c.withOpacity(.14),
            border: Border.all(color: c, width: 1.5),
            borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(
                switch (r.urgency) {
                  DiagUrgency.green => Icons.check_circle,
                  DiagUrgency.orange => Icons.build_circle,
                  DiagUrgency.red => Icons.report,
                },
                color: c),
            const SizedBox(width: 8),
            Expanded(
                child: Text(diagUrgencyLabel(lang, r.urgency),
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: c, fontSize: 16))),
          ]),
          if (r.urgencyText.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(r.urgencyText),
          ],
          if (r.urgency == DiagUrgency.red) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => const SafetyService().dial('14'),
              icon: const Icon(Icons.call),
              label: Text(context.tr('Appeler la Protection civile (14)')),
            ),
          ],
        ]),
      ),
      if (r.summary.isNotEmpty) ...[
        title(context.tr('Résumé')),
        Text(r.summary)
      ],
      if (r.causes.isNotEmpty) ...[
        title(context.tr('Causes probables')),
        for (var i = 0; i < r.causes.length; i++)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      CircleAvatar(
                          radius: 12,
                          backgroundColor: CaTheme.yellow,
                          foregroundColor: CaTheme.ink,
                          child: Text('${i + 1}',
                              style: const TextStyle(fontSize: 12))),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(r.causes[i].title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700))),
                      Text(diagLikelihoodLabel(lang, r.causes[i].likelihood),
                          style: TextStyle(color: context.muted, fontSize: 12)),
                    ]),
                    if (r.causes[i].why.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(r.causes[i].why),
                    ],
                    if (r.causes[i].check.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                          '${context.tr('À contrôler')} : ${r.causes[i].check}',
                          style: TextStyle(color: context.muted)),
                    ],
                  ]),
            ),
          ),
      ],
      if (r.selfChecks.isNotEmpty) ...[
        title(context.tr('Ce que tu peux vérifier toi-même')),
        for (final s in r.selfChecks) bullet(s),
      ],
      if (r.avoid.isNotEmpty) ...[
        title(context.tr('À éviter')),
        for (final s in r.avoid)
          bullet(s, icon: Icons.do_not_disturb_on, color: CaTheme.danger),
      ],
      if (r.parts.isNotEmpty) ...[
        title(context.tr('Pièces possibles (prix indicatifs)')),
        for (final p in r.parts)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Expanded(child: Text(p.name)),
              Text(diagPriceRange(p),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ),
      ],
      if (record.audioNotes.isNotEmpty) ...[
        title(context.tr('Son du moteur (analyse indicative)')),
        Text(record.audioNotes),
      ],
      if (r.photoNotes.isNotEmpty) ...[
        title(context.tr('Photos')),
        Text(r.photoNotes),
      ],
      if (r.mechanicNotes.isNotEmpty) ...[
        title(context.tr('Notes pour le garagiste')),
        Text(r.mechanicNotes, style: const TextStyle(height: 1.35)),
      ],
      const SizedBox(height: 20),
      FilledButton.icon(
        key: const Key('diag-whatsapp'),
        style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF25D366),
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(48)),
        onPressed: () => const SafetyService()
            .whatsapp(diagGarageText(record, lang), files: [
          if (!kIsWeb)
            for (final p in record.photos)
              if (File(p).existsSync()) p
        ]),
        icon: const Icon(Icons.send),
        label: Text(context.tr('Envoyer au garagiste (WhatsApp)')),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        key: const Key('diag-pdf'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: () async {
          final bytes = await DiagPdf.build(record, lang: lang);
          await Printing.sharePdf(
              bytes: bytes,
              filename: 'diagnostic-caraudit365-${record.id}.pdf');
        },
        icon: const Icon(Icons.picture_as_pdf_outlined),
        label: Text(context.tr('Fiche PDF pour le garagiste')),
      ),
      const SizedBox(height: 12),
      Text(
          context.tr(
              'Pré-diagnostic établi par intelligence artificielle : à confirmer par un professionnel.'),
          textAlign: TextAlign.center,
          style: TextStyle(color: context.muted, fontSize: 12)),
    ]);
  }
}
