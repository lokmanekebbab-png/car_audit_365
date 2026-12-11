import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/components/custom_drop_down.dart';
import 'package:caraudit/components/images_picker_widget.dart';
import 'package:caraudit/components/menu_selector.dart';
import 'package:caraudit/components/problem_selector_widget.dart';
import 'package:caraudit/components/sheet_header.dart';
import 'package:caraudit/components/text_field.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ReportProblemWidget extends StatefulWidget {
  const ReportProblemWidget({super.key});

  @override
  State createState() => _ReportProblemWidgetState();
}

class _ReportProblemWidgetState extends State<ReportProblemWidget> {
  late String selectedOption;
  late String selectedRisk;

  List<XFile> reportImages = [];

  final TextEditingController _textEditingController = TextEditingController();

  final List<Option> _options = [
    Option("Signaler un problème technique", "technical_problem"),
    Option("Signaler un accident de voiture / ou un risque imminent",
        "car_accident"),
  ];

  final List<Option> _risks = [
    Option("Theft", "Theft"),
    Option("Fire", "Fire"),
    Option("Collision", "Collision"),
    Option("Rollover", "Rollover"),
    Option("Hit and Run", "Hit and Run"),
  ];

  @override
  void initState() {
    selectedOption = _options.first.optionId;
    selectedRisk = _risks.first.optionId;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SheetHeader(title: "Report Problem"),
          SPACE_NORMAL,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: ProblemSelector(
              onSelected: (index) {
                setState(() {
                  reportImages.clear();
                  selectedOption = _options.elementAt(index).optionId;
                });
              },
            ),
          ),
          selectedOption == 'technical_problem'
              ? Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: CustomTextField(
                          controller: _textEditingController,
                          hint: "Describe the technical problem",
                          hideLabel: true,
                          multiline: 7,
                          validator: (value) {
                            if (value?.isEmpty ?? true) {
                              return "Text field cannot be empty";
                            } else if ((value?.length ?? 0) < 5) {
                              return "Invalid description";
                            }
                            return null;
                          }),
                    ),
                  ],
                )
              : selectedOption == 'car_accident'
                  ? Column(
                      children: [
                        SPACE_NORMAL,
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: CustomDropDown(
                            label: "Select type of risk",
                            initialValue: selectedRisk,
                            options: _risks,
                            onSelected: (chosen) {
                              if (chosen != null) {
                                setState(() {
                                  selectedRisk = chosen;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    )
                  : Container(),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ImagesPickerWidget(
                title: "",
                showAddButton: false,
                onImagePicked: (images) {
                  setState(() {
                    reportImages = images;
                  });
                },
                images: reportImages,
                showError: false),
          ),
          SPACE_NORMAL,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: CustomButton.filled(
              text: "Submit",
              onPressed: () {
                AppNavigator.pop(context);
              },
            ),
          ),
          SPACE_BIG,
        ],
      ),
    );
  }
}
