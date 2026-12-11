import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../constants/colors.dart';

class CustomButton extends StatefulWidget {
  final String? text;
  final Widget? child;
  final Function? onPressed;
  final double height;
  final double borderRadius;
  final double borderThickness;
  final Color textColor;
  final Color? borderColor, fillColor;
  final bool enabled;

  ///in case both are not null the child will override the text
  const CustomButton.filled({
    super.key,
    required this.onPressed,
    this.height = 54,
    this.borderRadius = 12,
    this.textColor = AppColors.buttonText,
    this.borderColor = Colors.transparent,
    this.fillColor = AppColors.primary,
    this.text = '',
    this.child,
    this.enabled = true,
    this.borderThickness = 0,
  });

  const CustomButton.border({
    super.key,
    required this.onPressed,
    this.height = 54,
    this.borderRadius = 12,
    this.textColor = AppColors.primary,
    this.borderColor = AppColors.primary,
    this.fillColor = Colors.transparent,
    this.text,
    this.child,
    this.enabled = true,
    this.borderThickness = 1,
  });

  @override
  State<CustomButton> createState() => _CustomButtonState();
}

class _CustomButtonState extends State<CustomButton> {
  bool waiting = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: widget.height,
      decoration: BoxDecoration(
        color: widget.enabled ? widget.fillColor : kDisabledIndexColor,
        border: Border.all(
            color: widget.borderColor ?? widget.textColor,
            width: widget.borderThickness),
        borderRadius: BorderRadius.circular(widget.borderRadius),
        boxShadow: [
          if (widget.fillColor != Colors.transparent)
            BoxShadow(
                color: Colors.black.withOpacity(0.08),
                spreadRadius: 1,
                blurRadius: 32,
                offset: const Offset(0, -3))
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onPressed == null || !widget.enabled
              ? null
              : () async {
                  if (!waiting) {
                    waiting = true;
                    Future.delayed(const Duration(seconds: 7), () {
                      waiting = false;
                    });
                    await widget.onPressed!();
                    waiting = false;
                  } else {
                    if (kDebugMode) {
                      print('click skipped');
                    }
                  }
                },
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: SizedBox(
            width: double.infinity,
            height: double.infinity,
            child: Center(
              child: widget.child ??
                  Text(
                    widget.text ?? '',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: widget.textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w700),
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
