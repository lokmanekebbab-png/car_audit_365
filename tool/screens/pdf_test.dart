import 'dart:io';

import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/local_vehicle_db.dart';
import 'package:caraudit/report/report_pdf.dart';
import 'package:caraudit/report/sample_report.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

/// Génère le rapport d'exemple dans les 4 langues.
/// Pour le chinois : CJK_FONT_DIR doit contenir sc-r.ttf et sc-b.ttf
/// (Noto Sans SC), sinon le PDF chinois retombe en français.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('pdf', () async {
    final dir = Platform.environment['CJK_FONT_DIR'];
    Future<(pw.Font, pw.Font)?> cjk() async {
      if (dir == null) return null;
      pw.Font f(String n) =>
          pw.Font.ttf(File('$dir/$n').readAsBytesSync().buffer.asByteData());
      return (f('sc-r.ttf'), f('sc-b.ttf'));
    }

    for (final lang in AppLang.values) {
      final bytes =
          await ReportPdf.build(sampleReport(), lang: lang, cjkFonts: cjk);
      final suffix = lang == AppLang.fr ? '' : '_${lang.name}';
      File('tool/screens/out/rapport_exemple$suffix.pdf')
          .writeAsBytesSync(bytes);
    }
  });

  test('pdf nissan (base CarAudit365)', () async {
    final car = LocalVehicleDb.parse(
            File('assets/vehicle_db/index.json').readAsStringSync())
        .single;
    final bytes = await ReportPdf.build(car.toReport(),
        loadImage: (src) async =>
            File(src).existsSync() ? File(src).readAsBytesSync() : null);
    File('tool/screens/out/rapport_nissan.pdf').writeAsBytesSync(bytes);
  });
}
