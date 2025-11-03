import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConfig {
  static String get baseUrl {
    if (kIsWeb) {
      return const String.fromEnvironment('API_BASE', defaultValue: 'http://localhost:8080');
    } else if (Platform.isAndroid) {
      return const String.fromEnvironment('API_BASE', defaultValue: 'http://10.0.2.2:8080');
    } else if (Platform.isIOS) {
      return const String.fromEnvironment('API_BASE', defaultValue: 'http://localhost:8080');
    } else {
      return const String.fromEnvironment('API_BASE', defaultValue: 'http://localhost:8080');
    }
  }
}
