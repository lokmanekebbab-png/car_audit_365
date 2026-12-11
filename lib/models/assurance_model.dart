import 'dart:core';

import 'package:caraudit/constants/colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum AssuranceStatus { Passed, ShouldRenewSoon, Expired }

class PaperModel {
  String name;
  DateTime registeredDate;
  DateTime? renewDate;
  String type;
  String? passedString;

  PaperModel({
    required this.name,
    required this.registeredDate,
    this.renewDate,
    this.type = "",
    this.passedString,
  });

  AssuranceStatus get status {
    DateTime now = DateTime.now();
    if (renewDate == null) return AssuranceStatus.Passed;
    if (now.isBefore(renewDate!)) {
      if (now.isAfter(renewDate!.subtract(const Duration(days: 2 * 30)))) {
        return AssuranceStatus.ShouldRenewSoon;
      } else {
        return AssuranceStatus.Passed;
      }
    } else {
      return AssuranceStatus.Expired;
    }
  }

  String getStatusString() {
    switch (status) {
      case AssuranceStatus.Passed:
        return passedString ?? "Passed";
      case AssuranceStatus.ShouldRenewSoon:
        return "Should Renew Soon";
      case AssuranceStatus.Expired:
        return "Expired";
      default:
        return "Unknown";
    }
  }

  Color getStatusColor() {
    switch (status) {
      case AssuranceStatus.Passed:
        return kGreenColor;
      case AssuranceStatus.ShouldRenewSoon:
        return kOrangeColor;
      case AssuranceStatus.Expired:
        return kRedColor;
      default:
        return Colors.black;
    }
  }

  // Getter for formatted registered date
  String get formattedRegisteredDate {
    if (renewDate == null) return registeredDate.year.toString();
    return DateFormat('dd/MM/yyyy').format(registeredDate);
  }

  // Getter for formatted renew date
  String get formattedRenewDate {
    if (renewDate == null) return "";
    return DateFormat('dd/MM/yyyy').format(renewDate!);
  }
}
