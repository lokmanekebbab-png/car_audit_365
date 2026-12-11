import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:flutter/material.dart';

class ProblemSelector extends StatefulWidget {
  final Function(int) onSelected;
  final int initialIndex;

  const ProblemSelector(
      {super.key, required this.onSelected, this.initialIndex = 0});

  @override
  State createState() => _ProblemSelectorState();
}

class _ProblemSelectorState extends State<ProblemSelector> {
  int selectedChipIndex = 0;

  List<String> chipLabels = ['Technical Problem', 'Report Accident'];
  List<IconData> chipIcons = [
    Icons.build_outlined,
    Icons.report_problem_outlined
  ];

  @override
  void initState() {
    selectedChipIndex = widget.initialIndex;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List<Widget>.generate(chipLabels.length, (int index) {
        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                selectedChipIndex = index;
              });

              widget.onSelected(selectedChipIndex);
            },
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                decoration: BoxDecoration(
                  color: selectedChipIndex == index
                      ? AppColors.primary
                      : Colors.transparent,
                  border: selectedChipIndex != index
                      ? Border.all(color: kBorderColor)
                      : null,
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: Stack(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          chipIcons[index],
                          color: selectedChipIndex == index
                              ? Colors.white
                              : kSecondaryGrey,
                        ),
                        SPACE_NORMAL,
                        Text(
                          chipLabels[index],
                          style: TextStyle(
                              color: selectedChipIndex == index
                                  ? Colors.white
                                  : kSecondaryGrey),
                        ),
                      ],
                    ),
                    const Positioned(
                        right: 0,
                        top: 0,
                        child: Icon(
                          Icons.check_circle_rounded,
                          color: Colors.white,
                          size: 16,
                        ))
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
