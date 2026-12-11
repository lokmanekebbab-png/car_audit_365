import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class DocumentUploadSucceedWidget extends StatelessWidget {
  const DocumentUploadSucceedWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(8.0),
          child: Text(
            "Uploaded successfully",
            style: TextStyle(
                fontWeight: FontWeight.w700, color: Colors.black, fontSize: 20),
          ),
        ),
        const Text(
          "Your document has been sent to our confirmation team. We will contact you as soon as you car is confirmed",
          style: TextStyle(color: kSecondaryGrey),
          textAlign: TextAlign.center,
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: SvgPicture.asset(
            'assets/icons/ic_success.svg',
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(8.0),
          child: Text(
            "Document uploaded successfully",
            style: TextStyle(
                fontWeight: FontWeight.w700, color: Colors.black, fontSize: 16),
          ),
        ),
        const Text(
          "Date : 2025-09-12 11:52:17",
          style: TextStyle(color: kSecondaryGrey),
          textAlign: TextAlign.center,
        ),
        SPACE_HUGE,
        CustomButton.filled(
          text: "Close",
          onPressed: () {
            AppNavigator.pop(context);
          },
        ),
        SPACE_HUGE,
      ],
    );
  }
}
