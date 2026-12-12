import 'dart:io';

import 'package:caraudit/report/report_pdf.dart';
import 'package:caraudit/report/sample_report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('pdf', () async {
    final bytes = await ReportPdf.build(sampleReport());
    File('tool/screens/out/rapport_exemple.pdf').writeAsBytesSync(bytes);
  });
}
