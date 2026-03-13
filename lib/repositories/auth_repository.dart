import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../data/database_provider.dart';

class AuthRepository {
  static const String _baseUrl = 'https://appskilltest.zybotech.in';

  Future<Map<String, dynamic>> sendOtp(String phone) async {
    final formattedPhone = phone.startsWith('+') ? phone : '+91$phone';

    final response = await http.post(
      Uri.parse('$_baseUrl/auth/send-otp/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': formattedPhone}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to send OTP: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> createAccount(
    String phone,
    String nickname,
  ) async {
    final formattedPhone = phone.startsWith('+') ? phone : '+91$phone';

    final response = await http.post(
      Uri.parse('$_baseUrl/auth/create-account/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': formattedPhone, 'nickname': nickname}),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Account creation failed: ${response.body}');
    }
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<void> saveNickname(String nickname) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nickname', nickname);
  }

  Future<String?> getNickname() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('nickname');
  }

  Future<void> savePhone(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('phone', phone);
  }

  Future<String?> getPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('phone');
  }

  Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('nickname');
    await prefs.remove('phone');
    await DatabaseProvider().clearAllData();
  }
}
