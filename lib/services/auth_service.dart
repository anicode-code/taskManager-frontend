import 'dart:convert';

import 'package:flutter/material.dart';
// import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'package:http/http.dart' as http;

class AuthService extends ChangeNotifier {
  String? _token;
  String? _username;
  bool initialLoading = true;

  bool get isLoggedIn => _token != null && _token!.isNotEmpty;
  String? get token => _token;
  String? get username => _username;

  Future<void> loadFromStorage() async {
    initialLoading = true;
    notifyListeners();
    final t = await Api.readToken();
    _token = t;
    // optional: decode username from token or fetch /api/auth/me if available
    initialLoading = false;
    notifyListeners();
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    final res = await Api.post('/api/auth/login', {'username': username, 'password': password});
    final body = _tryDecode(res);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final token = _extractTokenFromBody(body);
      if (token == null) {
        return {'ok': false, 'message': 'no_token_in_response', 'body': body};
      }
      _token = token;
      _username = username;
      await Api.saveToken(token);
      notifyListeners();
      return {'ok': true};
    } else {
      return {'ok': false, 'status': res.statusCode, 'body': body, 'message': body['error'] ?? body['message'] ?? 'login_failed'};
    }
  }

  Future<Map<String, dynamic>> register(String username, String password) async {
    final res = await Api.post('/api/auth/register', {'username': username, 'password': password});
    final body = _tryDecode(res);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      // if API returns a token directly, capture it
      final token = _extractTokenFromBody(body);
      if (token != null) {
        _token = token;
        _username = username;
        await Api.saveToken(token);
        notifyListeners();
        return {'ok': true};
      } else {
        // register succeeded but no token: user should login
        return {'ok': true, 'message': 'registered_no_token'};
      }
    } else {
      return {'ok': false, 'status': res.statusCode, 'body': body, 'message': body['error'] ?? body['message'] ?? 'register_failed'};
    }
  }

  Future<void> logout() async {
    _token = null;
    _username = null;
    await Api.clearToken();
    notifyListeners();
  }

  Map<String, dynamic> _tryDecode(http.Response res) {
    try {
      return res.body.isNotEmpty ? jsonDecode(res.body) as Map<String, dynamic> : {};
    } catch (_) {
      return {'raw': res.body};
    }
  }

  // Accept many common token names (token, accessToken, jwt)
  String? _extractTokenFromBody(Map<String, dynamic> body) {
    final candidates = ['token','accessToken','access_token','jwt','idToken'];
    for (final c in candidates) {
      if (body.containsKey(c) && body[c] is String) {
        return body[c] as String;
      }
    }
    // sometimes API returns {"data":{"token":"..."}}
    if (body.containsKey('data') && body['data'] is Map) {
      return _extractTokenFromBody(Map<String,dynamic>.from(body['data']));
    }
    return null;
  }
}
