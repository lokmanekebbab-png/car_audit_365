extension DigitsSpacing on String {
  String formatDigits() {
    String formattedMileage = '';

    for (int i = 0; i < length; i++) {
      formattedMileage += this[i];
      if ((length - i - 1) % 3 == 0 && i != length - 1) {
        formattedMileage += ' ';
      }
    }
    return formattedMileage;
  }
}
