import 'package:flutter/material.dart';

import '../constants/colors.dart';

class ContainerWithBorder extends StatelessWidget {
  final bool enabled;
  final Widget child;
  final Color borderColor;

  const ContainerWithBorder(
      {Key? key,
      required this.child,
      this.enabled = true,
      this.borderColor = kBorderColor})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor, width: .5),
          color: enabled ? Colors.transparent : kDisabledField),
      child: child,
    );
  }
}
