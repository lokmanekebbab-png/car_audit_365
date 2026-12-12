import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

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
      {Future<Uint8List?> Function(String src)? loadImage}) async {
    final load = loadImage ?? _loadImage;
    final regular =
        pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Regular.ttf'));
    final bold =
        pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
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

    final doc = pw.Document(
      title: 'Rapport CarAudit365 ${r.vin}',
      author: 'CarAudit365',
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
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
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Container(
                  padding:
                      const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  color: _yellow,
                  child: pw.Text(r.vin,
                      style: pw.TextStyle(
                          font: bold, fontSize: 13, letterSpacing: .5)),
                ),
                pw.SizedBox(height: 4),
                pw.Text('Rapport CarAudit365 le $date',
                    style: const pw.TextStyle(fontSize: 8)),
              ]),
            ],
          ),
        );

    pw.Widget footer(pw.Context ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('CarAudit365', style: const pw.TextStyle(fontSize: 8)),
            pw.Text('page ${ctx.pageNumber}/${ctx.pagesCount}',
                style: const pw.TextStyle(fontSize: 8)),
          ],
        );

    pw.Widget title(String t) => pw.Center(
          child: pw.Container(
            margin: const pw.EdgeInsets.only(top: 14, bottom: 12),
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.blueGrey800, width: 1.5)),
            child: pw.Text(t, style: pw.TextStyle(font: bold, fontSize: 12)),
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
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(t,
                style: pw.TextStyle(
                    font: bold, color: PdfColors.white, fontSize: 11)),
            pw.SizedBox(height: 2),
            pw.Text(sub,
                style: const pw.TextStyle(color: PdfColors.white, fontSize: 8)),
          ]),
        );

    final mileage = r.mileageChrono;
    final rollbacks = r.mileageRollbacks.toSet();

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 24),
      header: header,
      footer: footer,
      build: (ctx) => [
        // ------------------------------------------- Informations générales
        title('Informations Générales'),
        table([
          ('Marque', d.make),
          ('Modèle', d.model),
          ('Année de production', d.modelYear?.toString()),
          ('Version', d.trim ?? d.series),
          ('Carrosserie', d.bodyClass),
          ('Transmission', d.transmission),
          ('Type de conduite', d.driveType),
          ('Nombre de portes', d.doors?.toString()),
          ('Constructeur', d.manufacturer),
          ("Pays d'assemblage",
              [d.plantCity, d.plantCountry].whereType<String>().join(', ')),
        ]),
        title('Information sur le Moteur'),
        table([
          ('Capacité du moteur', [
            d.engineModel,
            if (d.displacementL != null)
              '${d.displacementL!.toStringAsFixed(1)} L'
          ].whereType<String>().join(', ')),
          ('Puissance', d.horsepower == null ? null : '${d.horsepower} Chevaux'),
          ('Nombre de cylindres', d.cylinders?.toString()),
          ('Type de carburant', d.fuelType),
        ]),

        // ------------------------------------------------------------ Photos
        pw.NewPage(),
        title('Photos du véhicule'),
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
        title('Informations Légales'),
        pw.Row(children: [
          pw.Expanded(
            child: r.stolen == null
                ? statusBox('Vol : non vérifié', 'Aucune source disponible', false)
                : statusBox(
                    r.stolen!.stolen
                        ? 'Véhicule déclaré volé'
                        : 'Véhicule non déclaré volé',
                    r.stolen!.countries.isEmpty
                        ? 'Registres consultés'
                        : '${r.stolen!.countries.length} pays consultés',
                    !r.stolen!.stolen),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: statusBox(
                r.recalls.isEmpty
                    ? 'Aucun rappel constructeur'
                    : '${r.recalls.length} rappel(s) constructeur',
                'Campagnes de sécurité',
                r.recalls.isEmpty),
          ),
        ]),
        pw.SizedBox(height: 10),
        pw.Row(children: [
          pw.Expanded(
            child: statusBox(
                r.mileage.isEmpty
                    ? 'Kilométrage : aucun relevé'
                    : rollbacks.isEmpty
                        ? 'Kilométrage cohérent'
                        : 'Kilométrage suspect',
                r.mileage.isEmpty
                    ? 'Aucune donnée trouvée'
                    : '${r.mileage.length} relevés',
                r.mileage.isNotEmpty && rollbacks.isEmpty),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: statusBox(
                r.accidents.isEmpty
                    ? 'Aucun sinistre trouvé'
                    : '${r.accidents.length} sinistre(s) trouvé(s)',
                r.accidentSourcesChecked.isEmpty
                    ? 'Aucune base de sinistres pour ce VIN'
                    : 'Bases : ${r.accidentSourcesChecked.join(', ')}',
                r.accidents.isEmpty),
          ),
        ]),

        // ------------------------------------------------------- Sinistres
        pw.NewPage(),
        title('Historique des Sinistres'),
        if (r.accidents.isEmpty)
          pw.Text(r.accidentSourcesChecked.isEmpty
              ? 'Aucune base de sinistres disponible pour ce véhicule.'
              : 'Aucun dommage enregistré dans les bases consultées.')
        else ...[
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(8),
            color: _grey,
            child: pw.Text(
                'Dommages constatés !\nTous les enregistrements de dommages trouvés sont répertoriés ci-dessous.',
                style: pw.TextStyle(font: bold)),
          ),
          for (var i = 0; i < r.accidents.length; i++) ...[
            pw.SizedBox(height: 10),
            pw.Center(
                child: pw.Text('Dommage #${i + 1}',
                    style: pw.TextStyle(font: bold))),
            pw.SizedBox(height: 4),
            table([
              ('Date du sinistre',
                  r.accidents[i].date == null
                      ? null
                      : formatDate(r.accidents[i].date!)),
              ('Gravité', r.accidents[i].severity),
              ('Lieu', r.accidents[i].location),
              ('Dégâts constatés', r.accidents[i].description),
              ('Source', r.accidents[i].source),
            ]),
          ],
        ],

        // ----------------------------------------------------- Kilométrage
        pw.NewPage(),
        title('Historique du Kilométrage'),
        if (mileage.isEmpty)
          pw.Text('Aucun relevé kilométrique trouvé.')
        else ...[
          table([
            ('Odomètre', 'En kilomètre'),
            ('Enregistrements kilométriques', '${mileage.length}'),
            ('Premier enregistrement', formatDate(mileage.first.date)),
            ('Dernier enregistrement', formatDate(mileage.last.date)),
            if (rollbacks.isNotEmpty)
              ('Alerte', 'Recul du compteur détecté (${rollbacks.length})'),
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
                      ? const pw.BoxDecoration(color: PdfColor.fromInt(0xFFFFF3C4))
                      : null,
                  children: [
                    _cell('Enregistrement #${i + 1}', bold: bold),
                    _cell(formatDate(mileage[i].date)),
                    _cell(_km(mileage[i].mileage)),
                  ],
                ),
            ],
          ),
        ],

        // --------------------------------------------------------- Rappels
        if (r.recalls.isNotEmpty) ...[
          title('Rappels Constructeur'),
          for (final x in r.recalls) ...[
            table([
              ('Campagne', x.campaign),
              ('Date', x.date),
              ('Composant', x.component),
              ('Description', x.summary),
            ]),
            pw.SizedBox(height: 8),
          ],
        ],

        // ------------------------------------------------------ Mentions
        pw.SizedBox(height: 24),
        pw.Text(
            "S'il y a des erreurs sur l'une des informations du rapport, veuillez contacter le support CarAudit365.\n"
            "Veuillez noter que les informations présentées ne sont pas fiables à 100 % : elles sont collectées auprès de diverses sources légales pour vous aider à prendre une décision éclairée.\n"
            "Merci d'avoir utilisé CarAudit365.",
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey800)),
        if (r.isSample)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 8),
            child: pw.Text('RAPPORT D\'EXEMPLE - données de démonstration.',
                style: pw.TextStyle(font: bold, color: PdfColors.red)),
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
            style: pw.TextStyle(font: bold, fontSize: 9),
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
