import 'package:caraudit/helpers/hidden_vins.dart';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:caraudit/l10n/l10n.dart';

import 'car_report.dart';

/// Génère le rapport PDF, sur le modèle « CarAudit365 Report » :
/// en-tête (logo, VIN sur fond jaune, date), informations générales,
/// moteur, photos, vérifications, sinistres, kilométrage, rappels.
class ReportPdf {
  ReportPdf._();

  static const _yellow = PdfColor.fromInt(0xFFFFD428);
  static const _grey = PdfColor.fromInt(0xFFF1F2F4);
  static const _green = PdfColor.fromInt(0xFF16A34A);
  static const _orange = PdfColor.fromInt(0xFFF5B400);

  static Future<Uint8List> build(CarReport r,
      {Future<Uint8List?> Function(String src)? loadImage,
      AppLang lang = AppLang.fr,
      Future<(pw.Font, pw.Font)?> Function()? cjkFonts}) async {
    final load = loadImage ?? _loadImage;
    final regular =
        pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Regular.ttf'));
    final bold =
        pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
    // Polices de secours : arabe embarquée, chinois téléchargé à la demande.
    final fallback = <pw.Font>[];
    final fallbackBold = <pw.Font>[];
    if (lang == AppLang.ar) {
      fallback.add(pw.Font.ttf(
          await rootBundle.load('assets/fonts/NotoNaskhArabic-Regular.ttf')));
      fallbackBold.add(pw.Font.ttf(
          await rootBundle.load('assets/fonts/NotoNaskhArabic-Bold.ttf')));
    } else if (lang == AppLang.zh) {
      final cjk = await (cjkFonts ?? _cjkFonts)();
      if (cjk == null) {
        // Sans police chinoise (hors ligne), le PDF reste en français.
        lang = AppLang.fr;
      } else {
        fallback.add(cjk.$1);
        fallbackBold.add(cjk.$2);
      }
    }
    String t(String fr, [Map<String, Object>? args]) => trIn(lang, fr, args);
    final rtl = lang == AppLang.ar;
    final logo = pw.MemoryImage(
        (await rootBundle.load('assets/images/logo_caraudit365.png'))
            .buffer
            .asUint8List());

    final photos = <pw.MemoryImage>[];
    for (final src in r.photos.take(8)) {
      final bytes = await load(src);
      if (bytes != null) {
        try {
          photos.add(pw.MemoryImage(bytes));
        } catch (_) {}
      }
    }

    // Photos des sinistres (6 au plus par sinistre pour garder un PDF léger).
    final accidentPhotos = <int, List<pw.MemoryImage>>{};
    for (var i = 0; i < r.accidents.length; i++) {
      for (final src in r.accidents[i].photos.take(6)) {
        final bytes = await load(src);
        if (bytes == null) continue;
        try {
          (accidentPhotos[i] ??= []).add(pw.MemoryImage(bytes));
        } catch (_) {}
      }
    }

    final doc = pw.Document(
      title: 'Rapport CarAudit365 ${HiddenVins.show(r.vin)}',
      author: 'CarAudit365',
      // En arabe, la police arabe passe en premier pour que le texte soit
      // lié et ordonné de droite à gauche ; Roboto sert pour le latin.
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
    final d = r.decode;
    final date = formatDate(r.generatedAt);

    pw.Widget header(pw.Context ctx) => pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 18),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Image(logo, height: 42),
              pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      color: _yellow,
                      child: pw.Text(HiddenVins.show(r.vin),
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 13,
                              letterSpacing: .5)),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(t('Rapport CarAudit365 le {date}', {'date': date}),
                        style: const pw.TextStyle(fontSize: 8)),
                  ]),
            ],
          ),
        );

    pw.Widget footer(pw.Context ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('CarAudit365', style: const pw.TextStyle(fontSize: 8)),
            pw.Text(
                t('page {n}/{total}',
                    {'n': ctx.pageNumber, 'total': ctx.pagesCount}),
                style: const pw.TextStyle(fontSize: 8)),
          ],
        );

    pw.Widget title(String t) => pw.Center(
          child: pw.Container(
            margin: const pw.EdgeInsets.only(top: 14, bottom: 12),
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: pw.BoxDecoration(
                border:
                    pw.Border.all(color: PdfColors.blueGrey800, width: 1.5)),
            child: pw.Text(t,
                style:
                    pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
          ),
        );

    pw.Widget table(List<(String, String?)> rows) {
      final kept = rows.where((e) => e.$2 != null && e.$2!.isNotEmpty).toList();
      if (kept.isEmpty) {
        return pw.Text('Aucune donnée trouvée.',
            style: const pw.TextStyle(color: PdfColors.grey700));
      }
      return pw.Table(
        columnWidths: const {
          0: pw.FlexColumnWidth(1),
          1: pw.FlexColumnWidth(1),
        },
        children: [
          for (var i = 0; i < kept.length; i++)
            pw.TableRow(
              decoration: pw.BoxDecoration(
                  color: i.isOdd ? _grey : PdfColors.white,
                  border: const pw.Border(
                      bottom:
                          pw.BorderSide(color: PdfColors.grey400, width: .5))),
              children: [
                pw.Padding(
                    padding: const pw.EdgeInsets.all(5),
                    child: pw.Text(kept[i].$1)),
                pw.Padding(
                    padding: const pw.EdgeInsets.all(5),
                    child: pw.Text(kept[i].$2!)),
              ],
            ),
        ],
      );
    }

    pw.Widget statusBox(String t, String sub, bool ok) => pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
              color: ok ? _green : _orange,
              borderRadius: pw.BorderRadius.circular(3)),
          child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(t,
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                        fontSize: 11)),
                pw.SizedBox(height: 2),
                pw.Text(sub,
                    style: const pw.TextStyle(
                        color: PdfColors.white, fontSize: 8)),
              ]),
        );

    final mileage = r.mileageChrono;
    final rollbacks = r.mileageRollbacks.toSet();

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 24),
      header: header,
      footer: footer,
      build: (ctx) => [
        // ------------------------------------------- Informations générales
        title(t('Informations Générales')),
        table([
          (t('Marque'), d.make),
          (t('Modèle'), d.model),
          (t('Année de production'), d.modelYear?.toString()),
          (t('Version'), d.trim ?? d.series),
          (t('Carrosserie'), d.bodyClass),
          (t('Transmission'), d.transmission),
          (t('Type de conduite'), d.driveType),
          (t('Nombre de portes'), d.doors?.toString()),
          (t('Constructeur'), d.manufacturer),
          (
            t("Pays d'assemblage"),
            [d.plantCity, d.plantCountry].whereType<String>().join(', ')
          ),
        ]),
        title(t('Information sur le Moteur')),
        table([
          (
            t('Capacité du moteur'),
            [
              d.engineModel,
              if (d.displacementL != null)
                '${d.displacementL!.toStringAsFixed(1)} L'
            ].whereType<String>().join(', ')
          ),
          (
            t('Puissance'),
            d.horsepower == null ? null : t('{n} Chevaux', {'n': d.horsepower!})
          ),
          (t('Nombre de cylindres'), d.cylinders?.toString()),
          (t('Type de carburant'), d.fuelType),
        ]),

        // ------------------------------------------------------------ Photos
        pw.NewPage(),
        title(t('Photos du véhicule')),
        if (photos.isEmpty)
          pw.Text('Aucune photo trouvée pour ce véhicule.')
        else ...[
          if (!r.photosExact)
            pw.Text('Photos du modèle, à titre indicatif.',
                style: const pw.TextStyle(color: PdfColors.grey700)),
          pw.Wrap(spacing: 10, runSpacing: 10, children: [
            for (final p in photos)
              pw.Container(
                  width: 160,
                  height: 110,
                  child: pw.Image(p, fit: pw.BoxFit.cover)),
          ]),
        ],

        // ---------------------------------------------------- Vérifications
        title(t('Informations Légales')),
        pw.Row(children: [
          pw.Expanded(
            child: r.stolen == null
                ? statusBox(t('Vol : non vérifié'),
                    t('Aucune source disponible'), false)
                : statusBox(
                    r.stolen!.stolen
                        ? t('Véhicule déclaré volé')
                        : t('Véhicule non déclaré volé'),
                    r.stolen!.countries.isEmpty
                        ? t('Registres consultés')
                        : t('{n} pays consultés',
                            {'n': r.stolen!.countries.length}),
                    !r.stolen!.stolen),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: statusBox(
                r.recalls.isEmpty
                    ? t('Aucun rappel constructeur')
                    : t('{n} rappel(s) constructeur', {'n': r.recalls.length}),
                t('Campagnes de sécurité'),
                r.recalls.isEmpty),
          ),
        ]),
        pw.SizedBox(height: 10),
        pw.Row(children: [
          pw.Expanded(
            child: statusBox(
                r.mileage.isEmpty
                    ? t('Kilométrage : aucun relevé')
                    : rollbacks.isEmpty
                        ? t('Kilométrage cohérent')
                        : t('Kilométrage suspect'),
                r.mileage.isEmpty
                    ? t('Aucune donnée trouvée')
                    : t('{n} relevés', {'n': r.mileage.length}),
                r.mileage.isNotEmpty && rollbacks.isEmpty),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: statusBox(
                r.accidents.isEmpty
                    ? t('Aucun sinistre trouvé')
                    : t('{n} sinistre(s) trouvé(s)', {'n': r.accidents.length}),
                r.accidentSourcesChecked.isEmpty
                    ? t('Aucune base de sinistres pour ce VIN')
                    : t('Bases : {list}',
                        {'list': r.accidentSourcesChecked.join(', ')}),
                r.accidents.isEmpty),
          ),
        ]),

        // ------------------------------------------------------- Sinistres
        pw.NewPage(),
        title(t('Historique des Sinistres')),
        if (r.accidents.isEmpty)
          pw.Text(r.accidentSourcesChecked.isEmpty
              ? t('Aucune base de sinistres disponible pour ce véhicule.')
              : t('Aucun dommage enregistré dans les bases consultées.'))
        else ...[
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(8),
            color: _grey,
            child: pw.Text(
                t('Dommages constatés !\nTous les enregistrements de dommages trouvés sont répertoriés ci-dessous.'),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ),
          for (var i = 0; i < r.accidents.length; i++) ...[
            pw.SizedBox(height: 10),
            pw.Center(
                child: pw.Text(t('Dommage #{n}', {'n': i + 1}),
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
            pw.SizedBox(height: 4),
            table([
              (
                t('Date du sinistre'),
                r.accidents[i].date == null
                    ? null
                    : formatDate(r.accidents[i].date!)
              ),
              (t('Gravité'), r.accidents[i].severity),
              (t('Lieu'), r.accidents[i].location),
              (t('Dégâts constatés'), r.accidents[i].description),
              (t('Source'), r.accidents[i].source),
            ]),
            if (accidentPhotos[i] != null) ...[
              pw.SizedBox(height: 6),
              pw.Wrap(spacing: 6, runSpacing: 6, children: [
                for (final p in accidentPhotos[i]!)
                  pw.Container(
                      width: 120,
                      height: 90,
                      child: pw.Image(p, fit: pw.BoxFit.cover)),
              ]),
            ],
          ],
        ],

        // ----------------------------------------------------- Kilométrage
        pw.NewPage(),
        title(t('Historique du Kilométrage')),
        if (mileage.isEmpty)
          pw.Text('Aucun relevé kilométrique trouvé.')
        else ...[
          table([
            (t('Odomètre'), t('En kilomètre')),
            (t('Enregistrements kilométriques'), '${mileage.length}'),
            (t('Premier enregistrement'), formatDate(mileage.first.date)),
            (t('Dernier enregistrement'), formatDate(mileage.last.date)),
            if (rollbacks.isNotEmpty)
              (
                t('Alerte'),
                t('Recul du compteur détecté ({n})', {'n': rollbacks.length})
              ),
          ]),
          if (mileage.length >= 2) ...[
            pw.SizedBox(height: 12),
            pw.SizedBox(height: 160, child: _chart(mileage)),
          ],
          pw.SizedBox(height: 12),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey600, width: .5),
            children: [
              for (var i = 0; i < mileage.length; i++)
                pw.TableRow(
                  decoration: rollbacks.contains(mileage[i])
                      ? const pw.BoxDecoration(
                          color: PdfColor.fromInt(0xFFFFF3C4))
                      : null,
                  children: [
                    _cell(t('Enregistrement #{n}', {'n': i + 1}), bold: bold),
                    _cell(formatDate(mileage[i].date)),
                    _cell(_km(mileage[i].mileage)),
                  ],
                ),
            ],
          ),
        ],

        // ------------------------------------- Contrôle technique / entretien
        if (r.inspections.isNotEmpty) ...[
          title(t('Contrôle technique')),
          for (final c in r.inspections) ...[
            table([
              (t('Date'), formatDate(c.date)),
              (
                t('Expiration'),
                c.expiry == null ? null : formatDate(c.expiry!)
              ),
              (t('Résultat'), c.result),
              (t('Défauts'), c.defects),
              (t('Kilométrage'), c.mileage == null ? null : _km(c.mileage!)),
            ]),
            pw.SizedBox(height: 8),
          ],
        ],
        if (r.services.isNotEmpty) ...[
          title(t("Historique d'entretien")),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey600, width: .5),
            columnWidths: const {
              0: pw.FixedColumnWidth(62),
              1: pw.FixedColumnWidth(70),
              2: pw.FlexColumnWidth(),
            },
            children: [
              for (final sv in r.services)
                pw.TableRow(children: [
                  _cell(formatDate(sv.date), bold: bold),
                  _cell(sv.mileage == null ? '' : _km(sv.mileage!)),
                  _cell(sv.work),
                ]),
            ],
          ),
        ],
        if (r.facts.isNotEmpty) ...[
          title(t('Informations complémentaires')),
          table([for (final f in r.facts) (t(f.label), f.value)]),
        ],

        // --------------------------------------------------------- Rappels
        if (r.recalls.isNotEmpty) ...[
          title(t('Rappels Constructeur')),
          for (final x in r.recalls) ...[
            table([
              (t('Campagne'), x.campaign),
              (t('Date'), x.date),
              (t('Composant'), x.component),
              (t('Description'), x.summary),
            ]),
            pw.SizedBox(height: 8),
          ],
        ],

        // ------------------------------------------------------ Mentions
        pw.SizedBox(height: 24),
        pw.Text(
            [
              t("S'il y a des erreurs sur l'une des informations du rapport, veuillez contacter le support CarAudit365."),
              t("Veuillez noter que les informations présentées ne sont pas fiables à 100 % : elles sont collectées auprès de diverses sources légales pour vous aider à prendre une décision éclairée."),
              t("Merci d'avoir utilisé CarAudit365."),
            ].join('\n'),
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey800)),
        if (r.isSample)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 8),
            child: pw.Text(t("RAPPORT D'EXEMPLE - données de démonstration."),
                style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold, color: PdfColors.red)),
          ),
      ],
    ));

    return doc.save();
  }

  static String _km(int v) =>
      formatKm(v).replaceAll(RegExp('[\u2066\u2069]'), '');

  static pw.Widget _cell(String t, {pw.Font? bold}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: pw.Text(t,
            style: pw.TextStyle(
                fontWeight: bold == null ? null : pw.FontWeight.bold,
                fontSize: 9),
            textAlign: pw.TextAlign.center),
      );

  static pw.Widget _chart(List mileage) {
    final kms = [for (final m in mileage) (m.mileage as int).toDouble()];
    final lo = kms.reduce((a, b) => a < b ? a : b);
    final hi = kms.reduce((a, b) => a > b ? a : b);
    final span = (hi - lo) < 1000 ? 1000.0 : hi - lo;
    final step = span / 4;
    final ticks = [for (var i = 0; i <= 5; i++) (lo - step / 2) + step * i];
    return pw.Chart(
      grid: pw.CartesianGrid(
        xAxis: pw.FixedAxis.fromStrings(
          [for (final m in mileage) '${(m.date as DateTime).year}'],
          marginStart: 10,
          marginEnd: 10,
          ticks: true,
        ),
        yAxis: pw.FixedAxis(ticks,
            format: (v) => '${(v / 1000).round()}k', divisions: true),
      ),
      datasets: [
        pw.LineDataSet(
          drawSurface: false,
          isCurved: false,
          drawPoints: true,
          pointSize: 3,
          color: PdfColors.blue,
          data: [
            for (var i = 0; i < kms.length; i++)
              pw.PointChartValue(i.toDouble(), kms[i]),
          ],
        ),
      ],
    );
  }

  static (pw.Font, pw.Font)? _cjkCache;

  /// Polices chinoises (téléchargées une fois), aussi pour d'autres PDF.
  static Future<(pw.Font, pw.Font)?> cjkFonts() => _cjkFonts();

  /// Noto Sans SC (Google Fonts), téléchargée seulement pour un PDF en chinois.
  static Future<(pw.Font, pw.Font)?> _cjkFonts() async {
    if (_cjkCache != null) return _cjkCache;
    const base = 'https://fonts.gstatic.com/s/notosanssc/v41/';
    try {
      Future<pw.Font> get(String f) async {
        final res = await http
            .get(Uri.parse('$base$f'))
            .timeout(const Duration(seconds: 40));
        if (res.statusCode != 200) throw Exception('font ${res.statusCode}');
        return pw.Font.ttf(res.bodyBytes.buffer.asByteData());
      }

      return _cjkCache = (
        await get('k3kCo84MPvpLmixcA63oeAL7Iqp5IZJF9bmaG9_FnYw.ttf'),
        await get('k3kCo84MPvpLmixcA63oeAL7Iqp5IZJF9bmaGzjCnYw.ttf'),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List?> _loadImage(String src) async {
    try {
      if (src.startsWith('assets/')) {
        return (await rootBundle.load(src)).buffer.asUint8List();
      }
      final res =
          await http.get(Uri.parse(src)).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;
      final type = res.headers['content-type'] ?? '';
      // Le PDF accepte JPEG et PNG ; les autres formats sont ignorés.
      if (type.contains('webp') || type.contains('svg')) return null;
      return res.bodyBytes;
    } catch (_) {
      return null;
    }
  }
}
