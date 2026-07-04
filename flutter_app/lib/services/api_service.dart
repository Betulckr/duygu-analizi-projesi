import 'dart:convert'; //JSON çevirme
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://127.0.0.1:8000';

//Tekli analiz
  static Future<Map<String, dynamic>> analyze(String text) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/predict'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'text': text}),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode == 200) { //200= başarılı
      return jsonDecode(utf8.decode(response.bodyBytes)); //cevabı çöz, döndür
    }
    if (response.statusCode == 400) { //400=geçersiz metin
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      throw Exception(body['detail'] ?? 'Geçersiz metin.');
    }
    throw Exception('API hatası: ${response.statusCode}');
  }

//Geçmiş
  static Future<List<dynamic>> getHistory({int limit = 100}) async {
    final response = await http
        .get(Uri.parse('$baseUrl/history?limit=$limit'))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception('Geçmiş yüklenemedi');
  }

//İstatistik
  static Future<Map<String, dynamic>> getStats() async {
    final response = await http
        .get(Uri.parse('$baseUrl/stats'))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception('İstatistikler yüklenemedi');
  }

//Login
  static Future<void> login(String username, String password) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      return;
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception(body['detail'] ?? 'Giriş başarısız.');
  }

//Toplu Analiz
  static Future<Map<String, dynamic>> analyzeBulk(List<String> texts) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/predict-bulk'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'texts': texts}),
        )
        .timeout(const Duration(seconds: 120));
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception('Toplu analiz hatası: ${response.statusCode}');
  }

}
