import 'package:caraudit/models/user_model.dart';

class AuthResponse {
  String? session;
  User? user;

  AuthResponse({this.session, this.user});

  AuthResponse.fromJson(Map<String, dynamic> json) {
    session = json['session'];
    user = json['user'] != null ? User.fromJson(json['user']) : null;
  }
}
