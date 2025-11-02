import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class Api {
  // Edit this depending on environment:
  // - Android emulator: 10.0.2.2
  // - iOS simulator: localhost
  // - Physical device: your machine IP
  // static const String API_BASE = "http://10.0.2.2:8080";
  static const String API_BASE = "http://localhost:8080";
  static const Duration TIMEOUT = Duration(seconds: 8);

  static String authHeader(String token) => 'Bearer $token';

  static Future<http.Response> post(String path, Map body, {String? token}) async {
    try {
      final uri = Uri.parse('$API_BASE$path');
      return await http
          .post(uri, headers: _headers(token), body: jsonEncode(body))
          .timeout(TIMEOUT);
    } on TimeoutException {
      throw ApiException("Connection timed out. Please try again.");
    } catch (e) {
      throw ApiException("Network error: $e");
    }
  }

  static Future<http.Response> get(String path, {String? token}) async {
    try {
      final uri = Uri.parse('$API_BASE$path');
      return await http.get(uri, headers: _headers(token)).timeout(TIMEOUT);
    } on TimeoutException {
      throw ApiException("Connection timed out. Please try again.");
    } catch (e) {
      throw ApiException("Network error: $e");
    }
  }

  static Future<http.Response> put(String path, Map body, {String? token}) async {
    try {
      final uri = Uri.parse('$API_BASE$path');
      return await http
          .put(uri, headers: _headers(token), body: jsonEncode(body))
          .timeout(TIMEOUT);
    } on TimeoutException {
      throw ApiException("Connection timed out. Please try again.");
    } catch (e) {
      throw ApiException("Network error: $e");
    }
  }

  static Future<http.Response> delete(String path, {String? token}) async {
    try {
      final uri = Uri.parse('$API_BASE$path');
      return await http.delete(uri, headers: _headers(token)).timeout(TIMEOUT);
    } on TimeoutException {
      throw ApiException("Connection timed out. Please try again.");
    } catch (e) {
      throw ApiException("Network error: $e");
    }
  }

  static Map<String, String> _headers(String? token) {
    final base = {'Content-Type': 'application/json'};
    if (token != null && token.isNotEmpty) base['Authorization'] = authHeader(token);
    return base;
  }

  static Future<void> saveToken(String token) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('jwt_token', token);
  }

  static Future<String?> readToken() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('jwt_token');
  }

  static Future<void> clearToken() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('jwt_token');
  }
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}
