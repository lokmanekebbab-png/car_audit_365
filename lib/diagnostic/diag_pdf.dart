import 'dart:io';
import 'dart:typed_data';

import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/car_report.dart' show formatDate;
import 'package:caraudit/report/report_pdf.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'diag_models.dart';

String diagUrgencyLabel(AppLang lang, DiagUrgency u) => trIn(
    lang,
    switch (u) {
      DiagUrgency.green => 'Tu peux rouler prudemment',
      DiagUrgency.orange => 'Passe au garage rapidement',
      DiagUrgency.red => 'Arrête-toi dès que possible',
    });

String diagLikelihoodLabel(AppLang lang, String l) => trIn(
    lang,
    switch (l) {
      'high' => 'Très probable',
      'low' => 'Peu probable',
      _ => 'Possible',
    });

String _da(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return '$b DA';
}

/// Fourchette de prix ; [isolate] : isolée de gauche à droite (texte arabe).
String diagPriceRange(DiagPart p, {bool isolate = false}) {
  final s =
      p.minDa == p.maxDa ? _da(p.minDa) : '${_da(p.minDa)} – ${_da(p.maxDa)}';
  return isolate ? '\u2066$s\u2069' : s;
}

/// Texte de la fiche pour le garagiste (WhatsApp, SMS…).
String diagGarageText(DiagRecord r, AppLang lang) {
  String t(String fr, [Map<String, Object>? a]) => trIn(lang, fr, a);
  final res = r.result;
  final b = StringBuffer()
    ..writeln('🔧 ${t('Fiche diagnostic CarAudit365')}')
    ..writeln('${t('Véhicule')} : ${r.car.title.isEmpty ? '—' : r.car.title}'
        '${r.car.engine != null && r.car.engine!.isNotEmpty ? ' · ${r.car.engine}' : ''}'
        '${r.car.km != null ? ' · ${r.car.km} km' : ''}')
    ..writeln('${t('Date')} : ${formatDate(r.at)}')
    ..writeln();
  if (r.symptoms.isNotEmpty) {
    b.writeln(
        '${t('Symptômes')} : ${r.symptoms.map((s) => t(kDiagSymptoms[s] ?? s)).join(', ')}');
  }
  if (r.text.isNotEmpty) b.writeln('« ${r.text} »');
  for (final a in r.answers) {
    b.writeln('• ${a.q} → ${a.a}');
  }
  b
    ..writeln()
    ..writeln('${t('Urgence')} : ${diagUrgencyLabel(lang, res.urgency)}');
  if (res.causes.isNotEmpty) {
    b.writeln('${t('Causes probables')} :');
    for (var i = 0; i < res.causes.length; i++) {
      final c = res.causes[i];
      b.writeln(
          '${i + 1}. ${c.title} (${diagLikelihoodLabel(lang, c.likelihood)})');
    }
  }
  if (res.mechanicNotes.isNotEmpty) {
    b
      ..writeln()
      ..writeln('${t('Notes pour le garagiste')} :')
      ..writeln(res.mechanicNotes);
  }
  if (r.audioNotes.isNotEmpty) {
    b
      ..writeln()
      ..writeln('${t('Son du moteur (analyse indicative)')} : ${r.audioNotes}');
  }
  b
    ..writeln()
    ..writeln(t(
        'Pré-diagnostic établi par intelligence artificielle : à confirmer par un professionnel.'));
  return b.toString().trim();
}

/// Texte surtout latin (ex. notes en français dans une fiche en arabe) :
/// affiché de gauche à droite.
bool _latin(String s) {
  final letters = s.runes.where((r) => r > 64).toList();
  if (letters.isEmpty) return true;
  final arabic = letters.where((r) => r >= 0x0600 && r <= 0x06FF).length;
  return arabic * 3 < letters.length;
}

pw.Widget _para(String s, {pw.TextStyle? style}) => pw.Text(s,
    style: style,
    textDirection: _latin(s) ? pw.TextDirection.ltr : pw.TextDirection.rtl);

/// Fiche PDF pour le garagiste.
class DiagPdf {
  DiagPdf._();
  static const _yellow = PdfColor.fromInt(0xFFFFD428);
  static const _grey = PdfColor.fromInt(0xFFF1F2F4);

  static PdfColor _urgencyColor(DiagUrgency u) => switch (u) {
        DiagUrgency.green => const PdfColor.fromInt(0xFF16A34A),
        DiagUrgency.orange => const PdfColor.fromInt(0xFFF59E0B),
        DiagUrgency.red => const PdfColor.fromInt(0xFFDC2626),
      };

  static Future<Uint8List> build(DiagRecord r,
      {AppLang lang = AppLang.fr}) async {
    final regular =
        pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Regular.ttf'));
    final bold =
        pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
    final fallback = <pw.Font>[];
    if (lang == AppLang.ar) {
      fallback
        ..add(pw.Font.ttf(
            await rootBundle.load('assets/fonts/NotoNaskhArabic-Regular.ttf')))
        ..add(pw.Font.ttf(
            await rootBundle.load('assets/fonts/NotoNaskhArabic-Bold.ttf')));
    } else if (lang == AppLang.zh) {
      final cjk = await ReportPdf.cjkFonts();
      if (cjk == null) {
        lang = AppLang.fr;
      } else {
        fallback.addAll([cjk.$1, cjk.$2]);
      }
    }
    String t(String fr, [Map<String, Object>? a]) => trIn(lang, fr, a);
    final rtl = lang == AppLang.ar;
    final logo = pw.MemoryImage(
        (await rootBundle.load('assets/images/logo_caraudit365.png'))
            .buffer
            .asUint8List());
    final photos = <pw.MemoryImage>[];
    for (final p in r.photos.take(3)) {
      try {
        if (kIsWeb) {
          photos.add(pw.MemoryImage(await XFile(p).readAsBytes()));
          continue;
        }
        final f = File(p);
        if (await f.exists()) photos.add(pw.MemoryImage(await f.readAsBytes()));
      } catch (_) {}
    }
    final res = r.result;
    final doc = pw.Document(
      title: t('Fiche diagnostic CarAudit365'),
      author: 'CarAudit365',
      theme: rtl
          ? pw.ThemeData.withFont(
              base: fallback.first,
              bold: fallback.last,
              fontFallback: [regular, bold])
          : pw.ThemeData.withFont(
              base: regular, bold: bold, fontFallback: fallback),
    );

    pw.Widget h(String s) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
        child: pw.Text(s,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13)));
    pw.Widget bullet(String s) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child:
            pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('•  '),
          pw.Expanded(
              child: _para(s, style: const pw.TextStyle(fontSize: 10.5))),
        ]));
    final car = [
      r.car.title,
      if ((r.car.engine ?? '').isNotEmpty) r.car.engine!,
      if ((r.car.fuel ?? '').isNotEmpty) r.car.fuel!,
      if (r.car.km != null) '${r.car.km} km',
    ].where((s) => s.isNotEmpty).join(' · ');

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      header: (_) => pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 12),
        child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Image(logo, height: 36),
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                color: _yellow,
                child: pw.Text(t('Fiche diagnostic'),
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              ),
            ]),
      ),
      footer: (c) => pw.Text(
          '${t('Pré-diagnostic établi par intelligence artificielle : à confirmer par un professionnel.')}  ·  ${c.pageNumber}/${c.pagesCount}',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
      build: (_) => [
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          color: _grey,
          child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(car.isEmpty ? t('Véhicule non précisé') : car,
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: 12)),
                pw.SizedBox(height: 3),
                pw.Text('${t('Date')} : ${formatDate(r.at)}',
                    style: const pw.TextStyle(fontSize: 10)),
              ]),
        ),
        pw.SizedBox(height: 10),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
              border:
                  pw.Border.all(color: _urgencyColor(res.urgency), width: 2)),
          child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(diagUrgencyLabel(lang, res.urgency),
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        color: _urgencyColor(res.urgency))),
                if (res.urgencyText.isNotEmpty) _para(res.urgencyText),
              ]),
        ),
        h(t('Ce que signale le conducteur')),
        if (r.symptoms.isNotEmpty)
          bullet(r.symptoms.map((s) => t(kDiagSymptoms[s] ?? s)).join(', ')),
        if (r.text.isNotEmpty) bullet('« ${r.text} »'),
        for (final a in r.answers) bullet('${a.q} : ${a.a}'),
        if (res.summary.isNotEmpty) ...[h(t('Résumé')), _para(res.summary)],
        if (res.causes.isNotEmpty) ...[
          h(t('Causes probables')),
          for (var i = 0; i < res.causes.length; i++)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 6),
              child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                        '${i + 1}. ${res.causes[i].title} — ${diagLikelihoodLabel(lang, res.causes[i].likelihood)}',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    if (res.causes[i].why.isNotEmpty)
                      _para(res.causes[i].why,
                          style: const pw.TextStyle(fontSize: 10.5)),
                    if (res.causes[i].check.isNotEmpty)
                      _para('${t('À contrôler')} : ${res.causes[i].check}',
                          style: const pw.TextStyle(fontSize: 10.5)),
                  ]),
            ),
        ],
        if (res.mechanicNotes.isNotEmpty) ...[
          h(t('Notes pour le garagiste')),
          _para(res.mechanicNotes),
        ],
        if (r.audioNotes.isNotEmpty) ...[
          h(t('Son du moteur (analyse indicative)')),
          _para(r.audioNotes),
        ],
        if (res.photoNotes.isNotEmpty) ...[
          h(t('Photos')),
          _para(res.photoNotes)
        ],
        if (photos.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 8),
            child: pw.Wrap(spacing: 8, runSpacing: 8, children: [
              for (final p in photos)
                pw.Image(p, width: 160, height: 120, fit: pw.BoxFit.cover),
            ]),
          ),
        if (res.parts.isNotEmpty) ...[
          h(t('Pièces possibles (prix indicatifs)')),
          pw.TableHelper.fromTextArray(
            headers: [t('Pièce'), t('Prix indicatif')],
            data: [
              for (final p in res.parts) [p.name, diagPriceRange(p)]
            ],
            cellStyle: const pw.TextStyle(fontSize: 10),
            headerStyle:
                pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            headerDecoration: const pw.BoxDecoration(color: _grey),
          ),
        ],
      ],
    ));
    return doc.save();
  }
}
