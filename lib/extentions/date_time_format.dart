extension DateTimeFormatting on DateTime {
  String get toDisplayString {
    List<String> monthNames = [
      "",
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec"
    ];
    return "$day ${monthNames[month]} $year";
  }

  String get toServerString {
    return "$day-$month-$year";
  }

  String get toCouponString {
    return "$day/$month/$year at $hour:$minute";
  }
}
