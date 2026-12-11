import 'package:caraudit/components/history_async_view.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:caraudit/providers/vehicle_history_provider.dart';
import 'package:flutter/material.dart';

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
        HistoryAsyncView<List<String>>(
          vin: car.vinNumber,
          provider: (vin) => vehiclePhotosProvider(vin),
          builder: (context, photos) {
            if (photos.isEmpty) {
              return const HistoryMessage(
                  'Aucune photo trouvée pour ce numéro de châssis.');
            }
            return Column(
              children: [
                SizedBox(
                  height: 140,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: photos.length,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: InkWell(
                        onTap: () =>
                            Dialoger.showImagePopup(context, photos, i, false),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            photos[i],
                            fit: BoxFit.cover,
                            width: 200,
                            loadingBuilder: (c, child, progress) =>
                                progress == null
                                    ? child
                                    : const SizedBox(
                                        width: 200,
                                        child: Center(
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2))),
                            errorBuilder: (c, e, s) => const SizedBox(
                              width: 200,
                              child: Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                kHistorySourceNote,
              ],
            );
          },
        ),
        SPACE_HUGE,
      ],
    );
  }
}
