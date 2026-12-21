import 'package:flutter/services.dart';

class SessionService {
  static const _channel = MethodChannel('budgetbuddy/session');

  static Future<String?> getUserId() async {
    try {
      final id = await _channel.invokeMethod<String>('getUserId');
      return id == null || id.trim().isEmpty ? null : id.trim();
    } on MissingPluginException {
      return null;
    }
  }
}
