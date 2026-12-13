import 'dart:developer';

import '../api/vehicle/api_exception.dart';
import '../models/vehicle_catalog.dart';
import '../models/vehicle_history.dart';
import '../repositories/vehicle_history_repository.dart';
import '../repositories/vehicle_repository.dart';
import 'car_report.dart';
import 'local_vehicle_db.dart';

/// Assemble un rapport complet à partir de toutes les sources branchées.
///
/// Chaque partie est demandée en parallèle ; une source en panne laisse
/// simplement sa section vide (« aucune donnée trouvée »).
class ReportBuilder {
  final VehicleRepository vehicles;
  final VehicleHistoryRepository history;

  ReportBuilder({required this.vehicles, required this.history});

  /// Décodage gratuit du VIN, affiché avant l'achat.
  Future<VinDecodeResult> preview(String vin) => vehicles.decodeVin(vin);

  Future<CarReport> build(String vin, {VinDecodeResult? decoded}) async {
    final decode = decoded ?? await vehicles.decodeVin(vin);
    final cleanVin = decode.vin;

    Future<T?> safe<T>(String what, Future<T> Function() f) async {
      try {
        return await f();
      } on ApiException catch (e) {
        log('$what: $e', name: 'ReportBuilder');
        return null;
      } catch (e) {
        log('$what: $e', name: 'ReportBuilder');
        return null;
      }
    }

    // Dossier de la base CarAudit365 : données réelles vérifiées, seuls les
    // rappels constructeur et le contrôle de vol viennent des sources en ligne.
    final local = await LocalVehicleDb.instance.byVin(cleanVin);
    if (local != null) {
      final stolenF = safe('vol', () => history.getStolenCheck(cleanVin));
      final recalls = (decode.make != null && decode.modelYear != null)
          ? await safe(
              'rappels',
              () => history.getRecalls(
                  decode.make!, decode.model ?? '', decode.modelYear!))
          : null;
      return local.toReport(
          stolen: await stolenF,
          recalls: (recalls ?? const []).map(ReportRecall.fromRecord).toList());
    }

    final photosF = safe('photos', () => history.getPhotos(cleanVin));
    final mileageF =
        safe('kilométrage', () => history.getMileageHistory(cleanVin));
    final accidentsF = safe('accidents', () => history.getAccidents(cleanVin));
    final stolenF = safe('vol', () => history.getStolenCheck(cleanVin));
    final recallsF = (decode.make != null &&
            decode.model != null &&
            decode.modelYear != null)
        ? safe(
            'rappels',
            () => history.getRecalls(
                decode.make!, decode.model!, decode.modelYear!))
        : Future<List<RecallRecord>?>.value(null);

    var photos = await photosF;
    if ((photos == null || photos.isEmpty) &&
        decode.make != null &&
        decode.model != null) {
      photos = await safe(
          'photos du modèle',
          () => history.getModelPhotos(decode.make!, decode.model!,
              year: decode.modelYear));
    }
    final accidents = await accidentsF;

    return CarReport(
      vin: cleanVin,
      generatedAt: DateTime.now(),
      decode: decode,
      photos: photos?.urls ?? const [],
      photosExact: photos?.exactVehicle ?? true,
      photoSources: photos?.sources ?? const [],
      mileage: await mileageF ?? const [],
      accidents: accidents?.records ?? const [],
      accidentSourcesChecked: accidents?.checked ?? const [],
      stolen: await stolenF,
      recalls:
          (await recallsF ?? const []).map(ReportRecall.fromRecord).toList(),
    );
  }
}
