import 'dart:convert';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../constants/strings.dart';

class Api {
  static Map<String, String> buildHeaders({String token = ''}) {
    return token.isEmpty
        ? {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          }
        : {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          };
  }

  static Uri getUrl(String endpoint,
      {required Map<String, dynamic> queryParameters}) {
    String url = "$BASE_URL$endpoint?";
    for (int i = 0; i < queryParameters.entries.length; i++) {
      final element = queryParameters.entries.elementAt(i);
      url += "${element.key}=${element.value}";
      if (i < queryParameters.entries.length - 1) {
        url += '&';
      }
    }
    if (kDebugMode) {
      print(Uri.parse(url));
    }
    return Uri.parse(url);
  }

  static Future<void> doPatch({
    required String endPoint,
    required Function(Map<String, dynamic> responseData, String err) then,
    String token = '',
    Map body = const {},
  }) async {
    var url = Uri.parse('$BASE_URL$endPoint');
    if (kDebugMode) {
      print(url);
    }
    var response = await http.patch(url,
        body: jsonEncode(body), headers: buildHeaders(token: token));

    String err = await responseHasErr(response: response);
    if (err.isNotEmpty) {
      then(const {}, err);
    } else {
      Map<String, dynamic> responseData = jsonDecode(response.body);
      then(responseData, err);
    }
  }

  static Future<void> doDelete({
    required String endPoint,
    required Function(Map<String, dynamic> responseData, String err) then,
    String token = '',
    Map body = const {},
  }) async {
    var url = Uri.parse('$BASE_URL$endPoint');
    if (kDebugMode) {
      print(url);
    }
    var response = await http.delete(url,
        body: jsonEncode(body), headers: buildHeaders(token: token));

    String err = await responseHasErr(response: response);
    if (err.isNotEmpty) {
      then(const {}, err);
    } else {
      Map<String, dynamic> responseData = jsonDecode(response.body);
      then(responseData, err);
    }
  }

  static Future<void> doPost({
    required String endPoint,
    required Function(Map<String, dynamic> responseData, String err) then,
    String token = '',
    Map body = const {},
  }) async {
    var url = Uri.parse('$BASE_URL$endPoint');
    log(url.toString());
    var response = await http.post(url,
        body: jsonEncode(body), headers: buildHeaders(token: token));

    String err = await responseHasErr(response: response);
    if (err.isNotEmpty) {
      then(const {}, err);
    } else {
      Map<String, dynamic> responseData = jsonDecode(response.body);
      then(responseData, err);
    }
  }

  static Future<void> doGet({
    required String endPoint,
    required Function(dynamic responseData, String err) then,
    String token = '',
    Map<String, dynamic> body = const {},
  }) async {
    var response = await http.get(
      getUrl(endPoint, queryParameters: body),
      headers: buildHeaders(token: token),
    );

    String err = await responseHasErr(response: response);
    if (err.isNotEmpty) {
      then(const {}, err);
    } else {
      var responseData = jsonDecode(response.body);
      then(responseData, err);
    }
  }

  static Future<String> responseHasErr(
      {required http.Response response}) async {
    String err = 'something_went_wrong';
    try {
      String data = response.body;
      var responseData = jsonDecode(data);
      if (responseData is List) {
        err = '';
      } else {
        if (!responseData.containsKey('error')) {
          err = '';
        } else {
          if (kDebugMode) {
            print(
                'api response for status ${response.statusCode} : ${response.body}');
          }
          err = responseData['error'] ?? 'something_went_wrong';
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('${response.body}/$e');
      }
      return 'something_went_wrong';
    }
    return err;
  }
}
