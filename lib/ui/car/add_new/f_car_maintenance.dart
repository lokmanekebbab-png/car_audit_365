import 'package:caraudit/components/expandable_card.dart';
import 'package:caraudit/components/sheet_header_widget.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/helpers/sheeter.dart';
import 'package:caraudit/ui/car/add_new/add_maintenance_form.dart';
import 'package:flutter/material.dart';

class CarMaintenanceFragment extends StatefulWidget {
  const CarMaintenanceFragment({super.key});

  @override
  State<CarMaintenanceFragment> createState() => _CarMaintenanceFragmentState();
}

class _CarMaintenanceFragmentState extends State<CarMaintenanceFragment> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          ExpandableCard(
            onActionClicked: () async {
              await Sheeter.showSheet(
                context,
                Column(
                  children: [
                    SheetHeaderWidget(
                      title: "Add new maintenance",
                      onActionClicked: () {},
                    ),
                    AddMaintenanceForm(
                      onNext: () {},
                    ),
                  ],
                ),
              );
            },
            title: "Maintenance",
            children: [
              _buildTask(
                  item: 'Replacing the front brakes bads',
                  completed: true,
                  date: "23/12/2024"),
              _buildTask(
                  item: 'Replacing the rear shocks absorbers',
                  completed: true,
                  date: "23/12/2024"),
            ],
          ),
          ExpandableCard(
            onActionClicked: () async {
              await Sheeter.showSheet(
                context,
                Column(
                  children: [
                    SheetHeaderWidget(
                      title: "Add new Technical inspections",
                      onActionClicked: () {},
                    ),
                    AddMaintenanceForm(
                      onNext: () {},
                    ),
                  ],
                ),
              );
            },
            title: "Technical inspections",
            children: [
              _buildTask(
                  item: 'Suspension and Steering System Inspection',
                  completed: true,
                  date: "23/12/2024"),
              _buildTask(
                  item: 'Brake System Inspection',
                  completed: true,
                  date: "23/12/2024"),
            ],
          ),
          ExpandableCard(
            onActionClicked: () async {
              await Sheeter.showSheet(
                context,
                Column(
                  children: [
                    SheetHeaderWidget(
                      title: "Add new Accidents",
                      onActionClicked: () {},
                    ),
                    AddMaintenanceForm(
                      onNext: () {},
                    ),
                  ],
                ),
              );
            },
            title: "Accidents",
            children: [
              _buildTask(item: 'Door', completed: true, date: "23/12/2024"),
              _buildTask(
                  item: 'Side mirror', completed: true, date: "23/12/2024"),
              _buildTask(
                  item: 'Quarter panel', completed: true, date: "23/12/2024"),
            ],
          ),
          ExpandableCard(
            onActionClicked: () async {
              await Sheeter.showSheet(
                context,
                Column(
                  children: [
                    SheetHeaderWidget(
                      title: "Add new Body repairs",
                      onActionClicked: () {},
                    ),
                    AddMaintenanceForm(
                      onNext: () {},
                    ),
                  ],
                ),
              );
            },
            title: "Body repairs",
            children: [
              _buildTask(
                  item: 'Replacing the front brakes bads',
                  completed: true,
                  date: "23/12/2024"),
              _buildTask(
                  item: 'Replacing the rear shocks absorbers',
                  completed: true,
                  date: "23/12/2024"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTask({
    required String item,
    required String date,
    required bool completed,
    Function()? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 16),
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
              color: AppColors.bodyGrey.withOpacity(.05),
              borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 24),
            child: Row(
              children: [
                Expanded(
                    child: Text(
                  item,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )),
                SPACE_SMALL,
                Row(
                  children: [
                    Icon(
                      completed
                          ? Icons.check_circle_rounded
                          : Icons.arrow_forward_ios_rounded,
                      color: completed ? kGreenColor : kSecondaryGrey,
                      size: 20,
                    ),
                    SPACE_TINY,
                    if (completed)
                      Text(
                        date,
                        style: const TextStyle(
                            color: kGreenColor,
                            fontWeight: FontWeight.w500,
                            fontSize: 12),
                      )
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
