import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:flutter/material.dart';

class SheetHeader extends StatelessWidget {
  final String title, subtitle;
  final dynamic result;

  const SheetHeader(
      {Key? key, required this.title, this.subtitle = '', this.result})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      child: Row(
        crossAxisAlignment: subtitle.isNotEmpty
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                if (subtitle.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(subtitle,
                        style: Theme.of(context).textTheme.bodyMedium!),
                  ),
              ],
            ),
          ),
          ExitButton(result: result)
        ],
      ),
    );
  }
}

class ExitButton extends StatelessWidget {
  final dynamic result;

  const ExitButton({Key? key, this.result}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: AppColors.bodyGrey.withOpacity(0.13),
      ),
      height: 40,
      width: 40,
      child: IconButton(
        onPressed: () => AppNavigator.pop(context, result),
        icon: const Icon(
          Icons.close,
          color: Colors.black26,
        ),
      ),
    );
  }
}
