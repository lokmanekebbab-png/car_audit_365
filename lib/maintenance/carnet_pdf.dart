import 'dart:typed_data';

import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/report/report_pdf.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'fuel_stats.dart';
import 'maintenance_model.dart';
import 'vehicle_care.dart';

/// PDF du carnet que le propriétaire partage (vente, garagiste) : note de
/// santé sur 100 par partie, conseils, interventions et consommation.
/// Ni plaque ni nom (loi 18-07).
class CarnetPdf {
  CarnetPdf._();

  static const _yellow = PdfColor.fromInt(0xFFFFD428);
  static const _grey = PdfColor.fromInt(0xFFF1F2F4);

  // Sans les marques d'isolement Unicode (non dessinées par le PDF).
  static String _clean(String s) => s.replaceAll(RegExp('[\u2066\u2069]'), '');
  static String _km(int v) => _clean(formatKm(v));
  static String _da(int v) => _clean(formatDa(v));

  static PdfColor _color(int s) => s >= 70
      ? const PdfColor.fromInt(0xFF16A34A)
      : s >= 50
          ? const PdfColor.fromInt(0xFFF59E0B)
          : const PdfColor.fromInt(0xFFDC2626);

  static Future<Uint8List> build({
    required String vin,
    required VehicleCard? card,
    required List<MaintenanceEntry> entries,
    required CarnetStats stats,
    required HealthReport health,
    required FuelStats fuel,
    AppLang lang = AppLang.fr,
    Future<(pw.Font, pw.Font)?> Function()? cjkFonts,
    DateTime? now,
  }) async {
    final regular =
        pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Regular.ttf'));
    final bold =
        pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
    final fallback = <pw.Font>[];
    final fallbackBold = <pw.Font>[];
    if (lang == AppLang.ar) {
      fallback.add(pw.Font.ttf(
          await rootBundle.load('assets/fonts/NotoNaskhArabic-Regular.ttf')));
      fallbackBold.add(pw.Font.ttf(
          await rootBundle.load('assets/fonts/NotoNaskhArabic-Bold.ttf')));
    } else if (lang == AppLang.zh) {
      final cjk = await (cjkFonts ?? ReportPdf.cjkFonts)();
      if (cjk == null) {
        lang = AppLang.fr;
      } else {
        fallback.add(cjk.$1);
        fallbackBold.add(cjk.$2);
      }
    }
    String t(String fr, [Map<String, Object>? args]) => trIn(lang, fr, {
          for (final e in (args ?? const <String, Object>{}).entries)
            e.key: e.value is String ? trIn(lang, e.value as String) : e.value
        });
    final rtl = lang == AppLang.ar;
    final logo = pw.MemoryImage(
        (await rootBundle.load('assets/images/logo_caraudit365.png'))
            .buffer
            .asUint8List());
    final doc = pw.Document(
      title: 'Carnet CarAudit365',
      author: 'CarAudit365',
      theme: rtl
          ? pw.ThemeData.withFont(
              base: fallback.first,
              bold: fallbackBold.first,
              fontFallback: [regular, bold])
          : pw.ThemeData.withFont(
              base: regular,
              bold: bold,
              fontFallback: [...fallback, ...fallbackBold]),
    );
    final date = formatDate(now ?? DateTime.now());
    String num1(double v) {
      final s = v.toStringAsFixed(1);
      return lang == AppLang.fr || lang == AppLang.ar
          ? s.replaceAll('.', ',')
          : s;
    }

    pw.Widget title(String s) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 16, bottom: 8),
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          color: _yellow,
          child: pw.Text(s,
              style:
                  pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
        );

    pw.Widget rowTable(List<List<String>> rows, {List<double>? flex}) =>
        pw.Table(
          columnWidths: {
            for (var i = 0; i < (flex?.length ?? 0); i++)
              i: pw.FlexColumnWidth(flex![i])
          },
          children: [
            for (var i = 0; i < rows.length; i++)
              pw.TableRow(
                decoration: pw.BoxDecoration(
                    color: i == 0
                        ? PdfColors.blueGrey50
                        : i.isOdd
                            ? PdfColors.white
                            : _grey),
                children: [
                  for (final c in rows[i])
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Text(c,
                            style: pw.TextStyle(
                                fontSize: 9,
                                fontWeight: i == 0
                                    ? pw.FontWeight.bold
                                    : pw.FontWeight.normal))),
                ],
              ),
          ],
        );

    final main = fuel.main;
    final important =
        health.advice.where((a) => a.level != AdviceLevel.tip).toList();
    final sorted = [...entries]..sort((a, b) => b.date.compareTo(a.date));

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 24),
      header: (ctx) => pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 12),
        child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Image(logo, height: 36),
              pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(t("Carnet d'entretien"),
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold, fontSize: 14)),
                    pw.Text(t('Édité le {date}', {'date': date}),
                        style: const pw.TextStyle(fontSize: 8)),
                  ]),
            ]),
      ),
      footer: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
                t('Données déclarées par le propriétaire dans CarAudit365.'),
                style: const pw.TextStyle(fontSize: 7)),
            pw.Text(
                t('page {n}/{total}',
                    {'n': ctx.pageNumber, 'total': ctx.pagesCount}),
                style: const pw.TextStyle(fontSize: 8)),
          ]),
      build: (ctx) => [
        pw.Text(card?.title ?? 'VIN $vin',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16)),
        pw.Text(
            [
              'VIN $vin',
              if (card?.year != null) '${card!.year}',
              if (card?.engine != null) card!.engine!,
              if (stats.lastKm > 0) _km(stats.lastKm),
            ].join(' · '),
            style: const pw.TextStyle(fontSize: 9)),

        // ------------------------------------------------- Note de santé
        title(t('Note de santé du véhicule')),
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Container(
            width: 110,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
                color: _color(health.score),
                borderRadius: pw.BorderRadius.circular(6)),
            child: pw.Column(children: [
              pw.Text('${health.score}/100',
                  style: pw.TextStyle(
                      fontSize: 26,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white)),
              pw.Text(t(HealthReport.labelFor(health.score)),
                  textAlign: pw.TextAlign.center,
                  style:
                      const pw.TextStyle(fontSize: 9, color: PdfColors.white)),
            ]),
          ),
          pw.SizedBox(width: 14),
          pw.Expanded(
            child: pw.Column(children: [
              for (final a in health.areas)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 4),
                  child: pw.Row(children: [
                    pw.SizedBox(
                        width: 130,
                        child: pw.Text(t(a.area.label),
                            style: const pw.TextStyle(fontSize: 9))),
                    pw.Expanded(
                      child: pw.Stack(children: [
                        pw.Container(height: 7, color: _grey),
                        pw.Container(
                            height: 7,
                            width: 2.2 * a.score,
                            color: _color(a.score)),
                      ]),
                    ),
                    pw.SizedBox(width: 6),
                    pw.SizedBox(
                        width: 22,
                        child: pw.Text('${a.score}',
                            style: pw.TextStyle(
                                fontSize: 9, fontWeight: pw.FontWeight.bold))),
                  ]),
                ),
            ]),
          ),
        ]),
        pw.SizedBox(height: 6),
        pw.Text(
            health.lastCheck == null
                ? t(
                    'Note calculée à partir du carnet (aucun contrôle du propriétaire).')
                : t('Dernier contrôle du propriétaire le {date}.',
                    {'date': formatDate(health.lastCheck!.date)}),
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        if (important.isNotEmpty) ...[
          title(t('Points à surveiller')),
          for (final a in important)
            pw.Bullet(
                text: '${t(a.title, a.args)} : ${t(a.body, a.args)}',
                style: const pw.TextStyle(fontSize: 9)),
        ],

        // --------------------------------------------------- Interventions
        title(t('Historique d\'entretien')),
        if (sorted.isEmpty)
          pw.Text(t('Aucun entretien enregistré pour le moment.'),
              style: const pw.TextStyle(fontSize: 9))
        else
          rowTable([
            [t('Date'), t('Kilométrage'), t('Intervention'), t('Garantie')],
            for (final e in sorted.take(40))
              [
                formatDate(e.date),
                _km(e.mileage),
                t(e.type.label),
                t(e.verification.label),
              ],
          ], flex: [
            1.1,
            1.1,
            2,
            2
          ]),

        // ----------------------------------------------------- Consommation
        if (main?.avgLPer100 != null) ...[
          title(t('Consommation réelle')),
          rowTable([
            [
              t('Énergie'),
              t('Moyenne aux 100 km'),
              t('Coût aux 100 km'),
              t('Kilomètres suivis')
            ],
            for (final e in fuel.byEnergy.values)
              if (e.avgLPer100 != null)
                [
                  t(e.energy.label),
                  '${num1(e.avgLPer100!)} L',
                  _da(e.avgDaPer100!.round()),
                  _km(e.km),
                ],
          ], flex: [
            1.2,
            1.3,
            1.3,
            1.3
          ]),
        ],
      ],
    ));
    return doc.save();
  }
}
