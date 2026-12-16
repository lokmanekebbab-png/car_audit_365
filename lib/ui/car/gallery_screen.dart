import 'package:caraudit/components/history_async_view.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:caraudit/models/vehicle_history.dart';
import 'package:caraudit/providers/vehicle_history_provider.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/helpers/vin_utils.dart';
import 'package:caraudit/providers/vehicle_catalog_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/dialoger.dart';

/// Photos réelles du véhicule trouvées en ligne à partir de son VIN.
class GalleryScreen extends StatelessWidget {
  final Car car;

  const GalleryScreen({super.key, required this.car});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          car.name.toUpperCase(),
          style: const TextStyle(
              fontWeight: FontWeight.w700, color: Colors.black87, fontSize: 16),
        ),
        SPACE_NORMAL,
        HistoryAsyncView<PhotoSet>(
          vin: car.vinNumber,
          requiresCarApiKey: false,
          provider: (vin) => vehiclePhotosProvider(vin),
          builder: (context, set) {
            if (set.isEmpty) return _ModelPhotos(vin: car.vinNumber);
            return Column(
              children: [
                _PhotoStrip(photos: set.urls),
                SourceNote(set.sources),
              ],
            );
          },
        ),
        SPACE_HUGE,
      ],
    );
  }
}

/// Plan B : photos du modèle (CarsXE ou Wikimedia), clairement signalées.
class _ModelPhotos extends ConsumerWidget {
  final String vin;
  const _ModelPhotos({required this.vin});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const none =
        HistoryMessage('Aucune photo trouvée pour ce numéro de châssis.');
    final decoded = ref.watch(vinDecodeProvider(VinUtils.normalize(vin)));
    final r = decoded.valueOrNull;
    if (decoded.isLoading) {
      return const Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (r == null || r.make == null || r.model == null) return none;
    final query = ModelQuery(r.make!, r.model!, year: r.modelYear);
    return ref.watch(modelPhotosProvider(query)).when(
          loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(strokeWidth: 2)),
          error: (_, __) => none,
          data: (set) => set.isEmpty
              ? none
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'Aucune photo de ce véhicule précis. Voici des '
                        'photos du modèle $query, à titre indicatif.',
                        textAlign: TextAlign.center,
                        style:
                            const TextStyle(fontSize: 13, color: kOrangeColor),
                      ),
                    ),
                    SPACE_SMALL,
                    _PhotoStrip(photos: set.urls),
                    SourceNote(set.sources),
                  ],
                ),
        );
  }
}

class _PhotoStrip extends StatelessWidget {
  final List<String> photos;
  const _PhotoStrip({required this.photos});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.all(8.0),
          child: InkWell(
            onTap: () => Dialoger.showImagePopup(context, photos, i, false),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                photos[i],
                headers: const {
                  'User-Agent': 'CarAudit365/1.0 (application mobile)'
                },
                fit: BoxFit.cover,
                width: 200,
                loadingBuilder: (c, child, progress) => progress == null
                    ? child
                    : const SizedBox(
                        width: 200,
                        child: Center(
                            child: CircularProgressIndicator(strokeWidth: 2))),
                errorBuilder: (c, e, s) => const SizedBox(
                  width: 200,
                  child: Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
