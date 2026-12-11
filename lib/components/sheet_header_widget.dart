import 'package:caraudit/helpers/navigator.dart';
import 'package:flutter/material.dart';

class SheetHeaderWidget extends StatelessWidget {
  final String title;
  final Function()? onActionClicked;

  const SheetHeaderWidget(
      {super.key, required this.title, this.onActionClicked});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            width: 70,
            child: Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                  onPressed: () => AppNavigator.pop(context),
                  icon: const Icon(
                    Icons.close,
                    color: Colors.black45,
                    size: 20,
                  )),
            ),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                  fontSize: 16),
            ),
          ),
          SizedBox(
              width: 70,
              child: onActionClicked == null
                  ? Container()
                  : TextButton(
                      onPressed: onActionClicked,
                      child: const Text("Reset"),
                    )),
        ],
      ),
    );
  }
}
