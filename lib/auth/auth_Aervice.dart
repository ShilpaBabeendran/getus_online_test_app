import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String baseUrl = "https://getus.online";

  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login.php'),
        body: {'email': email, 'password': password},
      );
      final data = jsonDecode(response.body);

      if (data['status'] == 'success') {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', data['token']);
        await prefs.setString('user_id', data['user_id'].toString());
      }
      return data;
    } catch (e) {
      return {'status': 'error', 'message': 'Network error: $e'};
    }
  }

  static Future<bool> checkSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) return false;

      final response = await http.post(
        Uri.parse('$baseUrl/check_session.php'),
        body: {'token': token},
      );
      final data = jsonDecode(response.body);
      return data['valid'] == true;
    } catch (e) {
      // Can't reach server — don't silently log the user out here;
      // let auth_gate.dart decide what to do (e.g. trust cached state).
      return false;
    }
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    try {
      await http.post(Uri.parse('$baseUrl/logout.php'), body: {'token': token});
    } catch (_) {
      // Ignore network errors on logout — clear local state regardless.
    }
    await prefs.clear();
  }
}