import 'package:caraudit/components/expandable_card.dart';
import 'package:caraudit/components/images_picker_widget.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class CarPhotosFragment extends StatefulWidget {
  const CarPhotosFragment({super.key});

  @override
  State<CarPhotosFragment> createState() => _CarPhotosFragmentState();
}

class _CarPhotosFragmentState extends State<CarPhotosFragment> {
  List<XFile> carImages = [];
  List<XFile> insideImages = [];

  Future<XFile?> pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    return image;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ExpandableCard(
          onActionClicked: () async {
            var pickedImage = await pickImage();
            if (pickedImage != null) {
              setState(() {
                carImages.add(pickedImage);
              });
            }
          },
          title: "Car photos",
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: ImagesPickerWidget(
                  title: "",
                  showAddButton: false,
                  onImagePicked: (images) {
                    setState(() {
                      carImages = images;
                    });
                  },
                  images: carImages,
                  showError: false),
            ),
          ],
        ),
        ExpandableCard(
          onActionClicked: () async {
            var pickedImage = await pickImage();
            if (pickedImage != null) {
              setState(() {
                insideImages.add(pickedImage);
              });
            }
          },
          title: "Inside photos",
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: ImagesPickerWidget(
                  title: "",
                  showAddButton: false,
                  onImagePicked: (images) {
                    setState(() {
                      insideImages = images;
                    });
                  },
                  images: insideImages,
                  showError: false),
            ),
          ],
        ),
      ],
    );
  }
}
