import 'package:caraudit/api/vehicle/api_exception.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/helpers/vin_utils.dart';
import 'package:caraudit/models/vehicle_catalog.dart';
import 'package:caraudit/providers/vehicle_catalog_provider.dart';
import 'package:caraudit/ui/car/view_car_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Section « Données constructeur » : décode le VIN du véhicule via les API
/// (NHTSA vPIC + analyse locale) et affiche les caractéristiques trouvées.
///
/// Rien n'est affiché si le VIN est vide ou invalide.
class VehicleSpecsSection extends ConsumerWidget {
  final String vin;

  const VehicleSpecsSection({super.key, required this.vin});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!VinUtils.isValid(vin)) return const SizedBox.shrink();
    final normalized = VinUtils.normalize(vin);
    final decoded = ref.watch(vinDecodeProvider(normalized));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text(
            'Données constructeur',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
        ),
        decoded.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (e, _) => _ErrorRow(
            message: e is ApiException
                ? e.userMessage
                : 'Impossible de décoder ce VIN',
            onRetry: () => ref.invalidate(vinDecodeProvider(normalized)),
          ),
          data: (r) => _buildResult(r),
        ),
      ],
    );
  }

  Widget _buildResult(VinDecodeResult r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildDetailsContainer({
          'Constructeur': r.make,
          'Modèle': r.model,
          'Année modèle': r.modelYear?.toString(),
          'Fabricant': r.manufacturer,
          'Carrosserie': r.bodyClass,
          'Moteur': r.engineLabel ?? r.engineModel,
          'Carburant': r.fuelType,
          'Transmission': r.transmission,
          'Transmission aux roues': r.driveType,
          'Portes': r.doors?.toString(),
          'Version': r.trim ?? r.series,
          'Origine':
              [r.plantCity, r.plantCountry].whereType<String>().join(', '),
        }),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            [
              if (r.warning != null) r.warning!,
              'Source : ${_sourceLabel(r.sources)}',
            ].join('\n'),
            style: TextStyle(
              fontSize: 12,
              color: r.warning != null ? kOrangeColor : kSecondaryGrey,
            ),
          ),
        ),
      ],
    );
  }

  static String _sourceLabel(Set<DataSource> s) => [
        if (s.contains(DataSource.caraudit365)) 'base CarAudit365',
        if (s.contains(DataSource.carApiDev)) 'carapi.dev',
        if (s.contains(DataSource.sinoAuto)) 'SinoAuto360',
        if (s.contains(DataSource.cardog)) 'Cardog',
        if (s.contains(DataSource.carsXe)) 'CarsXE',
        if (s.contains(DataSource.autoDev)) 'auto.dev',
        if (s.contains(DataSource.nhtsaVpic)) 'NHTSA vPIC',
        if (s.contains(DataSource.apiNinjas)) 'API Ninjas',
        if (s.contains(DataSource.localWmi)) 'analyse du VIN',
      ].join(' · ');
}

class _ErrorRow extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorRow({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(message,
                style: const TextStyle(color: kRedColor, fontSize: 13)),
          ),
          TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    );
  }
}
