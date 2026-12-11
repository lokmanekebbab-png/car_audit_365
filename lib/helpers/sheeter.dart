import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:flutter/material.dart';

class Sheeter {
  static Future showSheet(BuildContext context, Widget content,
          {bool dismissible = true,
          bool hasPadding = true,
          bool draggable = true}) async =>
      await showModalBottomSheet(
        // elevation: 0,
        context: context,
        isScrollControlled: true,
        // backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24), topRight: Radius.circular(24))),
        isDismissible: dismissible,
        enableDrag: dismissible ? draggable : false,
        builder: (context) => SafeArea(
            top: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: AnimatedPadding(
                padding: EdgeInsets.only(
                    left: hasPadding ? 16 : 0,
                    right: hasPadding ? 16 : 0,
                    bottom: MediaQuery.of(context).viewInsets.bottom),
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SPACE_NORMAL,
                    Container(
                      width: 50,
                      height: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: Colors.grey.shade400,
                      ),
                    ),
                    SPACE_NORMAL,
                    content,
                  ],
                ),
              ),
            )),
      );

  static Future showCupertinoSheet(BuildContext context, Widget content,
          {bool dismissible = true,
          bool hasPadding = true,
          bool draggable = true}) async =>
      await showModalBottomSheet(
        context: context,
        // expand: false,
        // closeProgressThreshold: .8,
        backgroundColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24), topRight: Radius.circular(24))),
        isDismissible: dismissible,
        enableDrag: dismissible ? draggable : false,
        builder: (context) => SafeArea(
            top: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: AnimatedPadding(
                padding: EdgeInsets.only(
                    left: hasPadding ? 16 : 0,
                    right: hasPadding ? 16 : 0,
                    bottom: MediaQuery.of(context).viewInsets.bottom),
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16)),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SPACE_NORMAL,
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: content,
                          ),
                        ],
                      ),
                    ),
                    SPACE_NORMAL,
                    CustomButton.filled(
                      text: "Cancel",
                      fillColor: Colors.white,
                      textColor: Colors.black87,
                      onPressed: () => AppNavigator.pop(context),
                    )
                  ],
                ),
              ),
            )),
      );
}
