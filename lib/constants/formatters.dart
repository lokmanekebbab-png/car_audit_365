import 'package:flutter/services.dart';

class Formatters {
  static TextInputFormatter get digitsOnly =>
      FilteringTextInputFormatter.allow(RegExp(r'[0-9\d٠-٩]'));

  static TextInputFormatter get alphabetsOnly =>
      FilteringTextInputFormatter.allow(
          RegExp(r'[\u0600-\u060B\u060D-\u061A\u0620-\u06FFa-zA-Z ]'));
}
