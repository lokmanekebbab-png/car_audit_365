import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/colors.dart';
import '../constants/dimens.dart';
import 'container_with_border.dart';

class CustomTextField extends StatefulWidget {
  final String hint;
  final String? label;
  final Widget? trailing, sideWidget, leading;
  final bool obscureText, enabled, required, hideLabel;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final List<TextInputFormatter> formatters;
  final Function(String)? onTextChanged;
  final Function(String?)? validator;
  final int multiline;

  const CustomTextField({
    Key? key,
    required this.hint,
    this.label,
    this.obscureText = false,
    this.required = false,
    this.hideLabel = false,
    this.trailing,
    this.sideWidget,
    this.leading,
    this.controller,
    this.keyboardType,
    this.onTextChanged,
    this.formatters = const [],
    this.validator,
    this.enabled = true,
    this.multiline = 1,
  }) : super(key: key);

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  bool hasText = false;
  String errText = '';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!widget.hideLabel)
            Padding(
              padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
              child: Text(
                '${widget.label ?? widget.hint}${widget.required ? '*' : ''}',
                style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black,
                    fontWeight: FontWeight.w500),
              ),
            ),
          Row(
            children: [
              widget.sideWidget ?? Container(),
              Expanded(
                child: ContainerWithBorder(
                  enabled: widget.enabled,
                  borderColor: errText.isNotEmpty ? kRedColor : kBorderColor,
                  child: Row(
                    children: [
                      widget.leading ?? Container(),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: SizedBox(
                            height: widget.multiline > 1 ? null : 42,
                            child: Center(
                              child: TextFormField(
                                enabled: widget.enabled,
                                controller: widget.controller,
                                onChanged: (text) {
                                  if (widget.onTextChanged != null) {
                                    widget.onTextChanged!(text);
                                  }
                                  setState(() {
                                    hasText =
                                        widget.controller?.text.isNotEmpty ??
                                            false;
                                  });
                                },
                                validator: (text) {
                                  if (widget.validator != null) {
                                    setState(() {
                                      errText = widget.validator!(text) ?? '';
                                    });
                                  }
                                  return errText.isNotEmpty ? 'err' : null;
                                },
                                inputFormatters: widget.formatters,
                                keyboardType: widget.keyboardType,
                                obscureText: widget.obscureText,
                                style: widget.enabled
                                    ? null
                                    : const TextStyle(
                                        fontWeight: FontWeight.w500),
                                maxLines: widget.multiline,
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  hintText: widget.hint,
                                  hintStyle: const TextStyle(
                                      fontSize: 14, color: kSecondaryGrey),
                                  errorStyle:
                                      const TextStyle(fontSize: 0, height: 0),
                                  contentPadding: const EdgeInsets.only(
                                      bottom: 12, right: 4, left: 4, top: 4),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (widget.trailing != null)
                        Row(
                          children: [
                            widget.trailing!,
                            const SizedBox(width: 4)
                          ],
                        )
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (errText.isNotEmpty)
            Column(
              children: [
                SPACE_TINY,
                Text(
                  errText,
                  style: const TextStyle(fontSize: 12, color: Colors.red),
                ),
              ],
            )
        ],
      ),
    );
  }
}
