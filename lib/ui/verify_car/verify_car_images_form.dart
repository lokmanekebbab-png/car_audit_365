import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/components/images_picker_widget.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/providers/verify_car_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class VerifyCarImagesForm extends ConsumerStatefulWidget {
  final Function() onNext;
  final Function() onPrevious;

  const VerifyCarImagesForm({
    super.key,
    required this.onNext,
    required this.onPrevious,
  });

  @override
  ConsumerState<VerifyCarImagesForm> createState() => _VerifyCarFormState();
}

class _VerifyCarFormState extends ConsumerState<VerifyCarImagesForm> {
  bool showGrayCardError = false;
  bool showVINError = false;
  bool showCarError = false;

  @override
  Widget build(BuildContext context) {
    var provider = ref.watch(verifyCarProvider.notifier);
    var watcher = ref.watch(verifyCarProvider);
    return SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ImagesPickerWidget(
              title: "Add your gray card pictures",
              onImagePicked: (images) {
                provider.setGrayCardImages(images);
                if (images.isNotEmpty) {
                  setState(() {
                    showGrayCardError = false;
                  });
                }
              },
              images: watcher.grayCardImages,
              showError: showGrayCardError),
          SPACE_LARGE,
          ImagesPickerWidget(
              title: "Add your VIN number pictures",
              onImagePicked: (images) {
                provider.setVinImages(images);
                if (images.isNotEmpty) {
                  setState(() {
                    showVINError = false;
                  });
                }
              },
              images: watcher.vinImages,
              showError: showVINError),
          SPACE_LARGE,
          ImagesPickerWidget(
              title: "Add your car pictures",
              onImagePicked: (images) {
                provider.setCarImages(images);
                if (images.isNotEmpty) {
                  setState(() {
                    showCarError = false;
                  });
                }
              },
              images: watcher.carImages,
              showError: showCarError),
          SPACE_LARGE,
          Row(
            children: [
              SizedBox(
                width: 55,
                child: CustomButton.border(
                  onPressed: widget.onPrevious,
                  child: const Icon(
                    Icons.arrow_back_ios_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ),
              ),
              SPACE_NORMAL,
              Expanded(
                child: CustomButton.filled(
                  onPressed: () {
                    if (watcher.carImages.isNotEmpty &&
                        watcher.vinImages.isNotEmpty &&
                        watcher.grayCardImages.isNotEmpty) {
                      widget.onNext();
                      AppNavigator.pop(context, true);
                    } else {
                      setState(() {
                        showGrayCardError = watcher.grayCardImages.isEmpty;

                        showVINError = watcher.vinImages.isEmpty;

                        showCarError = watcher.carImages.isEmpty;
                      });
                    }
                  },
                  text: "Next step",
                ),
              ),
            ],
          ),
          SPACE_HUGE,
        ],
      ),
    );
  }
}

class InfoButton extends StatelessWidget {
  const InfoButton({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.0),
      child: Icon(
        Icons.info_outline,
        size: 16,
        color: kSecondaryGrey,
      ),
    );
  }
}
