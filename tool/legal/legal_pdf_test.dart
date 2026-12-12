import 'dart:io';

import 'package:caraudit/ui/account/legal_texts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Génère les 3 PDF juridiques dans les 4 langues (fr, ar, en, zh).
/// flutter test tool/legal/legal_pdf_test.dart
/// CJK_FONT_DIR doit contenir sc-r.ttf et sc-b.ttf (Noto Sans SC).
/// Sortie : tool/legal/out/ (la version française fait foi).
void main() {
  test('pdf juridiques', () async {
    pw.Font f(String p) =>
        pw.Font.ttf(File(p).readAsBytesSync().buffer.asByteData());
    final roboto = f('assets/fonts/Roboto-Regular.ttf');
    final robotoB = f('assets/fonts/Roboto-Bold.ttf');
    final ar = f('assets/fonts/NotoNaskhArabic-Regular.ttf');
    final arB = f('assets/fonts/NotoNaskhArabic-Bold.ttf');
    final cjkDir = Platform.environment['CJK_FONT_DIR'];
    final logo = pw.MemoryImage(
        File('assets/images/logo_caraudit365.png').readAsBytesSync());
    const yellow = PdfColor.fromInt(0xFFFFD428);
    const names = {
      LegalDocKind.privacy: 'Politique_de_confidentialite',
      LegalDocKind.terms: 'Conditions_utilisation',
      LegalDocKind.cookies: 'Cookies',
    };
    Directory('tool/legal/out').createSync(recursive: true);

    for (final lang in ['fr', 'ar', 'en', 'zh']) {
      if (lang == 'zh' && cjkDir == null) continue;
      final rtl = lang == 'ar';
      final theme = switch (lang) {
        'ar' => pw.ThemeData.withFont(
            base: ar, bold: arB, fontFallback: [roboto, robotoB]),
        'zh' => pw.ThemeData.withFont(
            base: roboto,
            bold: robotoB,
            fontFallback: [f('$cjkDir/sc-r.ttf'), f('$cjkDir/sc-b.ttf')]),
        _ => pw.ThemeData.withFont(base: roboto, bold: robotoB),
      };
      for (final k in LegalDocKind.values) {
        final d = LegalDoc.of(k, lang);
        final notice = LegalDoc.notice(lang);
        final doc = pw.Document(
            title: '${d.title} | CARAUDIT365 | ALGERIA',
            author: CompanyInfo.name,
            theme: theme);
        doc.addPage(pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
          margin: const pw.EdgeInsets.fromLTRB(48, 36, 48, 32),
          header: (ctx) => pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 16),
            padding: const pw.EdgeInsets.only(bottom: 8),
            decoration: const pw.BoxDecoration(
                border:
                    pw.Border(bottom: pw.BorderSide(color: yellow, width: 2))),
            child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Image(logo, height: 34),
                  pw.Text('CARAUDIT365 | ALGERIA',
                      style: const pw.TextStyle(
                          fontSize: 8, color: PdfColors.grey700)),
                ]),
          ),
          footer: (ctx) => pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('${CompanyInfo.name} · ${CompanyInfo.support}',
                    style: const pw.TextStyle(
                        fontSize: 7, color: PdfColors.grey600)),
                pw.Text('${ctx.pageNumber}/${ctx.pagesCount}',
                    style: const pw.TextStyle(
                        fontSize: 7, color: PdfColors.grey600)),
              ]),
          build: (ctx) => [
            pw.Text(d.title,
                style:
                    pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text(d.updated,
                style:
                    const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            if (notice.isNotEmpty) ...[
              pw.SizedBox(height: 8),
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                color: const PdfColor.fromInt(0xFFFFF6D6),
                child: pw.Text(notice, style: const pw.TextStyle(fontSize: 9)),
              ),
            ],
            pw.SizedBox(height: 14),
            for (final (t, b) in d.sections) ...[
              pw.Text(t,
                  style: pw.TextStyle(
                      fontSize: 12.5, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 5),
              for (final line in b.split('\n'))
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 3),
                  child: rtl && _ltrValue(line) != null
                      ? pw.Row(children: [
                          pw.Text('${_ltrValue(line)!.$1}: ',
                              style: const pw.TextStyle(fontSize: 10)),
                          pw.Text(_ltrValue(line)!.$2,
                              textDirection: pw.TextDirection.ltr,
                              style: const pw.TextStyle(fontSize: 10)),
                        ])
                      : pw.Text(line.replaceAll(RegExp('[\u2066\u2069]'), ''),
                          style:
                              const pw.TextStyle(fontSize: 10, lineSpacing: 2),
                          textAlign:
                              rtl ? pw.TextAlign.right : pw.TextAlign.justify),
                ),
              pw.SizedBox(height: 10),
            ],
          ],
        ));
        File('tool/legal/out/CarAudit365_${names[k]}_${lang.toUpperCase()}.pdf')
            .writeAsBytesSync(await doc.save());
      }
    }
  });
}

/// « libellé arabe : valeur latine » (téléphone, e-mail…) : la valeur est
/// écrite de gauche à droite pour que les numéros ne soient pas inversés.
(String, String)? _ltrValue(String line) {
  final clean = line.replaceAll(RegExp('[\u2066\u2069]'), '');
  final i = clean.indexOf(': ');
  if (i < 0) return null;
  final value = clean.substring(i + 2);
  if (RegExp('[\u0600-\u06FF]').hasMatch(value)) return null;
  return (clean.substring(0, i), value);
}
