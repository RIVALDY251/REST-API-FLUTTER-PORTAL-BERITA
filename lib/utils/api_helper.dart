import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiHelper {
  static Future<Map<String, String>> getHeaders() async {
    // Tambahkan token jika ada
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    
    // Uncomment jika menggunakan token authentication
    // final token = await SharedPreferences.getInstance().then((prefs) => 
    //   prefs.getString(Constants.tokenKey));
    // if (token != null) {
    //   headers['Authorization'] = 'Bearer $token';
    // }
    
    return headers;
  }

  static Future<Map<String, dynamic>> handleResponse(http.Response response) async {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) {
        return {'success': true, 'data': {}};
      }
      return json.decode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to load data: ${response.statusCode}');
    }
  }

  static String getErrorMessage(dynamic error) {
    if (error is Exception) {
      return error.toString().replaceAll('Exception: ', '');
    }
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }
}

