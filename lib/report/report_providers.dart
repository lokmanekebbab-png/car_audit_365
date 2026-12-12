import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/vehicle_catalog.dart';
import '../providers/vehicle_catalog_provider.dart';
import '../providers/vehicle_history_provider.dart';
import 'report_builder.dart';

final reportBuilderProvider = Provider<ReportBuilder>((ref) => ReportBuilder(
      vehicles: ref.watch(vehicleRepositoryProvider),
      history: ref.watch(vehicleHistoryRepositoryProvider),
    ));

/// Aperçu gratuit (décodage du VIN) avant l'achat.
final vinPreviewProvider = FutureProvider.autoDispose
    .family<VinDecodeResult, String>(
        (ref, vin) => ref.watch(reportBuilderProvider).preview(vin));
