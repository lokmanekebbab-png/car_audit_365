import 'dart:io';

import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/components/sheet_header.dart';
import 'package:caraudit/components/text_field.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../helpers/navigator.dart';

class MenuSelector extends StatefulWidget {
  final List<dynamic> options;
  final List<dynamic>? initialValues;
  final bool isMultiSelect;
  final String title;

  const MenuSelector({
    Key? key,
    required this.options,
    required this.isMultiSelect,
    required this.title,
    this.initialValues,
  }) : super(key: key);

  @override
  State<MenuSelector> createState() => _MenuSelectorState();
}

class _MenuSelectorState extends State<MenuSelector> {
  List<Option> selectedOptions = [];
  List<Option> searchOptions = [];

  final _searchController = TextEditingController();

  @override
  void initState() {
    ///when widget.options is List<Option> it means probably the option value and id are not the same
    if (widget.options is List<Option>) {
      selectedOptions = widget.options as List<Option>;
    } else {
      selectedOptions =
          widget.options.map((e) => Option(e, e.toString())).toList();
    }
    if (widget.initialValues != null) {
      for (var element in selectedOptions) {
        if (widget.initialValues!.contains(element.optionId)) {
          element.selected = true;
        }
      }
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    if (selectedOptions.length > 10) {
      return SizedBox(
        height: MediaQuery.of(context).size.height * .8,
        child: Column(
          children: [
            SheetHeader(
                title: widget.title,
                result: widget.isMultiSelect
                    ? widget.initialValues
                    : widget.initialValues?.first),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: CustomTextField(
                controller: _searchController,
                hint: 'Search',
                onTextChanged: (text) {
                  setState(() {
                    searchOptions = selectedOptions
                        .where((element) => element.value
                            .toString()
                            .toUpperCase()
                            .contains(text.toUpperCase()))
                        .toList();
                  });
                  if (text.isEmpty) {
                    searchOptions.clear();
                  }
                },
                validator: (String? value) {
                  return null;
                },
              ),
            ),
            Expanded(child: buildList(context, false)),
            buildButton(context),
            if (Platform.isAndroid) SPACE_BIG
          ],
        ),
      );
    } else {
      return Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 60.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SheetHeader(title: widget.title),
                buildList(context, true),
                SPACE_SMALL,
              ],
            ),
          ),
          Positioned(
            bottom: 8,
            left: 8,
            right: 8,
            child: buildButton(context),
          )
        ],
      );
    }
  }

  CustomButton buildButton(BuildContext context) {
    return CustomButton.filled(
      text: "Done",
      onPressed: () {
        dynamic result;
        try {
          if (widget.isMultiSelect) {
            result = selectedOptions
                .where((element) => element.selected)
                .map((e) => e.optionId)
                .toList();
          } else {
            result = selectedOptions
                .firstWhere((element) => element.selected)
                .optionId;
          }
        } catch (_) {}

        AppNavigator.pop(context, result);
      },
    );
  }

  MediaQuery buildList(BuildContext context, bool shrinkWrap) {
    List<Option> options =
        _searchController.text.isEmpty ? selectedOptions : searchOptions;
    return MediaQuery.removePadding(
      removeTop: true,
      context: context,
      child: ListView.builder(
        physics: const BouncingScrollPhysics(),
        itemCount: options.length,
        shrinkWrap: shrinkWrap,
        itemBuilder: (context, index) {
          final option = options[index];
          return ListTile(
            onTap: () {
              setState(() {
                if (!widget.isMultiSelect) {
                  for (Option o in options) {
                    o.selected = false;
                  }
                  options.elementAt(index).selected = true;
                } else {
                  options.elementAt(index).selected =
                      !options.elementAt(index).selected;
                }
                if (_searchController.text.isNotEmpty) {
                  if (!widget.isMultiSelect) {
                    for (Option o in selectedOptions) {
                      o.selected = false;
                    }
                    selectedOptions
                        .firstWhere((element) =>
                            element.optionId ==
                            options.elementAt(index).optionId)
                        .selected = true;
                  } else {
                    selectedOptions
                            .firstWhere((element) =>
                                element.optionId ==
                                options.elementAt(index).optionId)
                            .selected =
                        !selectedOptions
                            .firstWhere((element) =>
                                element.optionId ==
                                options.elementAt(index).optionId)
                            .selected;
                  }
                }
              });
            },
            title: Text(option.value.toString()),
            trailing: widget.isMultiSelect
                ? Checkbox(
                    value: options.elementAt(index).selected,
                    onChanged: (value) {
                      setState(() {
                        options.elementAt(index).selected = value ?? false;
                      });
                    },
                  )
                : SvgPicture.asset(
                    "assets/icons/ic_radio${option.selected ? "_selected" : ""}.svg"),
          );
        },
      ),
    );
  }
}

///use option id when the showing value is not the same as the desired returned value
///otherwise set option id to [value.toString()]
class Option {
  dynamic value;
  String optionId;

  bool selected = false;

  Option(this.value, this.optionId);
}
