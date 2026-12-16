
import 'package:caraudit/components/container_with_border.dart';
import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/ui/widgets/path_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';

class ImagesPickerWidget extends StatelessWidget {
  final String title;
  final bool showError, showAddButton;
  final Function(List<XFile> images) onImagePicked;
  final List<XFile> images;

  const ImagesPickerWidget({
    super.key,
    required this.title,
    required this.onImagePicked,
    this.showError = false,
    required this.images,
    this.showAddButton = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              title,
              style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w500),
            ),
          ),
        if (showError)
          const Text(
            "You can't leave this empty",
            style: TextStyle(fontSize: 12, color: kRedColor),
          ),
        SPACE_TINY,
        images.isEmpty ? _buildHint() : _buildImagesView(),
      ],
    );
  }

  Widget _buildImagesView() {
    return ContainerWithBorder(
      borderColor: kBorderColor,
      child: SizedBox(
        height: 80,
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  itemBuilder: (BuildContext context, int index) {
                    bool isLastItem = index == images.length - 1;

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: PathImage(
                              images[index].path,
                              fit: BoxFit.cover,
                              height: 60,
                              width: 60,
                            ),
                          ),
                          if (isLastItem)
                            InkWell(
                              child: Container(
                                height: 60,
                                width: 60,
                                decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    color: Colors.black45),
                                child: const Icon(
                                  Icons.clear,
                                  color: kRedColor,
                                ),
                              ),
                              onTap: () {
                                images.removeLast();

                                onImagePicked(images);
                              },
                            )
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            if (showAddButton)
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: InkWell(
                  borderRadius: BorderRadius.circular(100),
                  onTap: pickImage,
                  child: SvgPicture.asset(
                    'assets/icons/ic_add_image.svg',
                  ),
                ),
              )
          ],
        ),
      ),
    );
  }

  _buildHint() => CustomButton.border(
        height: 80,
        borderColor: showError ? kRedColor : kBorderColor,
        onPressed: pickImage,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: SvgPicture.asset(
                  'assets/icons/ic_image.svg',
                ),
              ),
              SPACE_NORMAL,
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Attach image",
                    style: TextStyle(
                        color: Colors.black, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    "Attach an image with your report",
                    style: TextStyle(color: kSecondaryGrey),
                  ),
                ],
              )
            ],
          ),
        ),
      );

  void pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      images.add(image);
      onImagePicked(images);
    }
  }
}
