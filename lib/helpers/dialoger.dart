import 'package:caraudit/components/image_dialog.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:flutter/material.dart' as material;

class Dialoger {
  static void showImagePopup(
      material.BuildContext context, List<String> images, int initialIndex,
      [bool useAsset = false]) {
    material.showDialog(
      context: context,
      builder: (material.BuildContext context) {
        return ImageDialog(
          images: images,
          initialIndex: initialIndex,
          useAssets: useAsset,
        );
      },
    );
  }

  static Future showDialog(
          material.BuildContext context, material.Widget content,
          {bool dismissible = false}) async =>
      await material.showDialog(
        context: context,
        barrierDismissible: dismissible,
        builder: (context) {
          return material.AlertDialog(
            content: content,
            contentPadding: const material.EdgeInsets.all(16),
            shape: const material.RoundedRectangleBorder(
                borderRadius:
                    material.BorderRadius.all(material.Radius.circular(8.0))),
          );
        },
      );
}

class MyLoadingDialog {
  static void show(material.BuildContext context) {
    material.showDialog(
      context: context,
      barrierDismissible: false,
      builder: (material.BuildContext context) {
        return const material.Dialog(
          backgroundColor: AppColors.canvas,
          surfaceTintColor: AppColors.canvas,
          child: material.Padding(
            padding: material.EdgeInsets.all(24.0),
            child: material.Row(
              mainAxisSize: material.MainAxisSize.min,
              children: [
                material.CircularProgressIndicator(),
                material.SizedBox(width: 16.0),
                material.Text("Please wait..."),
              ],
            ),
          ),
        );
      },
    );
  }

  static void hide(material.BuildContext context) {
    AppNavigator.pop(context); // Close the dialog
  }
}
