bool validateEmail(String value) {
  Pattern pattern =
      r'^(([^<>()[\]\\.,;:\s@\"]+(\.[^<>()[\]\\.,;:\s@\"]+)*)|(\".+\"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$';
  RegExp regex = RegExp(pattern as String);
  return (regex.hasMatch(value)); //by default it returns boolean value
}

bool validatePhone(String value) {
  return int.tryParse(value) != null;
}

bool validatePassword(String value) {
  return value.length > 5;
}

bool validateUsername(String value) {
  return value.length > 3;
}
