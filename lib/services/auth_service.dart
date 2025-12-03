import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/user.dart';
import '../utils/constants.dart';
import 'api_service.dart';

class AuthService {
  static Future<bool> login(String email, String password) async {
    try {
      final response = await ApiService.login(email, password);

      if (response['success'] == true || response['token'] != null) {
        final prefs = await SharedPreferences.getInstance();

        // Simpan token
        if (response['token'] != null) {
          await prefs.setString(Constants.tokenKey, response['token']);
        }

        // Simpan user data
        if (response['user'] != null) {
          final userJson = json.encode(response['user']);
          await prefs.setString(Constants.userKey, userJson);
        }

        await prefs.setBool(Constants.isLoggedInKey, true);
        return true;
      }
      return false;
    } catch (e) {
      // Fallback lokal: jika API login gagal (misalnya backend belum siap),
      // coba cocokan dengan data user yang tersimpan lokal.
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(Constants.userKey);
      if (userJson == null) return false;

      final Map<String, dynamic> userMap =
          json.decode(userJson) as Map<String, dynamic>;

      // Email harus sama
      if ((userMap['email'] ?? '').toString().trim().toLowerCase() !=
          email.trim().toLowerCase()) {
        return false;
      }

      // Jika password tersimpan lokal, cocokan juga
      if (userMap.containsKey('password')) {
        if (userMap['password'] != password) {
          return false;
        }
      }

      // Jika lolos pengecekan, anggap login berhasil secara lokal
      await prefs.setBool(Constants.isLoggedInKey, true);
      return true;
    }
  }

  static Future<bool> register(
    String name,
    String email,
    String password,
  ) async {
    try {
      final response = await ApiService.register(name, email, password);

      if (response['success'] == true || response['token'] != null) {
        final prefs = await SharedPreferences.getInstance();

        if (response['token'] != null) {
          await prefs.setString(Constants.tokenKey, response['token']);
        }

        if (response['user'] != null) {
          // Simpan juga password agar bisa fallback login lokal jika API bermasalah
          final Map<String, dynamic> userMap = Map<String, dynamic>.from(
            response['user'] as Map,
          );
          userMap['password'] = password;
          final userJson = json.encode(userMap);
          await prefs.setString(Constants.userKey, userJson);
        }

        // Jangan auto-login saat register.
        // User harus login manual setelah registrasi.
        return true;
      }
      return false;
    } catch (e) {
      // Jika registrasi ke server gagal (misal API belum siap / offline),
      // simpan user secara lokal agar dari sisi aplikasi tetap terdaftar.
      final prefs = await SharedPreferences.getInstance();
      final dummyUser = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'name': name,
        'email': email,
        'password': password,
        'role': 'user',
      };
      await prefs.setString(Constants.userKey, json.encode(dummyUser));
      // Jangan set isLoggedIn di tahap register.
      // User tetap harus login terlebih dahulu.
      return true;
    }
  }

  static Future<User?> getCurrentUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(Constants.userKey);

      if (userJson != null) {
        final userMap = json.decode(userJson) as Map<String, dynamic>;
        return User.fromJson(userMap);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(Constants.isLoggedInKey) ?? false;
  }

  static Future<void> saveUser(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(Constants.userKey, json.encode(user.toJson()));
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(Constants.tokenKey);
    await prefs.remove(Constants.userKey);
    await prefs.setBool(Constants.isLoggedInKey, false);
  }
}
