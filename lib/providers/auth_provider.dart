import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api.dart';
import '../api/api_endpoints.dart';
import '../api/rest_states.dart';
import '../api/server_responses.dart';
import '../helpers/toaster.dart';
import '../models/user_model.dart';

final authProvider = StateNotifierProvider<AuthProvider, AuthState>((ref) {
  return AuthProvider(AuthState.initial());
});

class AuthProvider extends StateNotifier<AuthState> {
  AuthProvider(super.state);

  Future<bool> login({
    Function(String)? onFailed,
    Function()? onSuccess,
  }) async {
    AuthResponse? response;
    var body = {
      "device_name": Platform.isAndroid ? "android" : "ios",
    };
    if (kDebugMode) {
      log('login user $body ...');
    }
    state = state.copyWith(postLoginState: SendingRequest());
    try {
      await Api.doPost(
          endPoint: LOGIN,
          body: body,
          then: (responseData, err) {
            if (err.isEmpty) {
              response = AuthResponse(
                  user: User.fromJson(responseData["user"]),
                  session: responseData["session"]);
              setUser(response!.user!);
              setToken(responseData["session"]);
              saveTokenToSecureStorage();
              state = state.copyWith(postLoginState: RequestSucceed());
              if (onSuccess != null) {
                onSuccess();
              }
            } else {
              state =
                  state.copyWith(postLoginState: RequestFailed(message: err));
              if (onFailed != null) {
                onFailed(err);
              }
            }
          });
    } catch (_) {
      if (onFailed != null) {
        state = state.copyWith(postLoginState: RequestFailed(message: ""));
        onFailed(_.toString());
      }
    }

    return response != null;
  }

  void saveTokenToSecureStorage() {
    const FlutterSecureStorage().write(key: 'token', value: state.token);

    if (kDebugMode) {
      print('saved tokens : ${state.token}');
    }
  }

  Future<bool> loadTokenFromSecureStorage() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('first_run') ?? true) {
      if (kDebugMode) {
        print('it is first run hence deleting the FlutterSecureStorage');
      }
      FlutterSecureStorage storage = const FlutterSecureStorage();
      await storage.deleteAll();
      prefs.setBool('first_run', false);
      return false;
    }

    setToken(await const FlutterSecureStorage().read(key: 'token') ?? "");

    if (state.token.isNotEmpty) {
      print('loading user from cache');
      User savedUser = await SharedPreferences.getInstance().then((value) =>
          User.fromJson(jsonDecode(value.getString("user") ?? "{}")));

      setUser(savedUser);
    } else {
      print('token not found');
    }

    return state.token.isNotEmpty;
  }

  Future logout() async {
    state = state.copyWith(logoutState: SendingRequest());
    print('loading profile');
    await Api.doPost(
        endPoint: LOGOUT,
        token: state.token,
        then: (responseData, err) {
          if (err.isEmpty) {
            clearSession();
            state = state.copyWith(logoutState: RequestSucceed());
          } else {
            state = state.copyWith(logoutState: RequestFailed(message: err));
            Toaster.showErrorToast(err);
          }
        });
  }

  void clearSession() {
    state.user = null;
    state = state.copyWith(token: "");
    SharedPreferences.getInstance().then((value) => value.clear());
    const FlutterSecureStorage().deleteAll();
  }

  void setToken(String token) {
    state = state.copyWith(token: token);
  }

  void setUser(User user) {
    state = state.copyWith(user: user);
    SharedPreferences.getInstance()
        .then((value) => value.setString("user", jsonEncode(user.toMap())));
  }

  static Future<String> getSavedToken() async {
    return await const FlutterSecureStorage().read(key: 'token') ?? '';
  }
}

class AuthState {
  AuthState.initial();

  User? user;
  String token = '';

  RESTState? postLoginState;
  RESTState? logoutState;

  bool get isLogged => token.isNotEmpty;

  AuthState(
      {this.user, this.token = '', this.postLoginState, this.logoutState});

  AuthState copyWith({
    User? user,
    String? token,
    RESTState? postLoginState,
    RESTState? logoutState,
  }) {
    return AuthState(
        user: user ?? this.user,
        token: token ?? this.token,
        postLoginState: postLoginState ?? this.postLoginState,
        logoutState: logoutState ?? this.logoutState);
  }
}
