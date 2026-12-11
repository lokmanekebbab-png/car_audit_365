import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:flutter/material.dart';

class ExpandableCard extends StatefulWidget {
  final String title;
  final Function() onActionClicked;
  final List<Widget> children;

  const ExpandableCard(
      {super.key,
      required this.children,
      required this.title,
      required this.onActionClicked});

  @override
  State<ExpandableCard> createState() => _ExpandableCardState();
}

class _ExpandableCardState extends State<ExpandableCard> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Theme(
        data: Theme.of(context).copyWith(
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            dividerColor: Colors.transparent),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: kBorderColor, width: .8),
          ),
          child: ExpansionTile(
            backgroundColor: Colors.transparent,
            collapsedBackgroundColor: Colors.transparent,
            onExpansionChanged: (expanded) {
              setState(() {
                this.expanded = expanded;
              });
            },
            trailing: InkWell(
              onTap: () => widget.onActionClicked(),
              child: Container(
                decoration: BoxDecoration(
                    color: kSecondaryGrey.withOpacity(.12),
                    borderRadius: BorderRadius.circular(90)),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.0),
                  child: Text(
                    "Add new",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300),
                  ),
                ),
              ),
            ),
            title: buildRow(),
            children: <Widget>[
              if (expanded)
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Container(
                        width: double.infinity,
                        height: 1,
                        color: kDividerGrey,
                      ),
                    ),
                    SPACE_NORMAL,
                  ],
                ),
              ...widget.children,
              SPACE_SMALL,
            ],
          ),
        ),
      ),
    );
  }

  Widget buildRow() {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
              shape: BoxShape.circle, color: AppColors.primary.withOpacity(.1)),
          child: Padding(
            padding: const EdgeInsets.all(2.0),
            child: Icon(
              expanded ? Icons.remove : Icons.add,
              color: AppColors.primary,
            ),
          ),
        ),
        SPACE_NORMAL,
        Expanded(
            child: Text(
          widget.title,
          style: const TextStyle(fontSize: 14),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        )),
      ],
    );
  }
}
