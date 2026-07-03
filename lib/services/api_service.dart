import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/prediction_result.dart';

/// Communicates with the FastAPI backend.
class ApiService {
  // Determine the correct host at runtime.
  // For Android emulator: use 10.0.2.2
  // For physical Android device with adb reverse: use 127.0.0.1
  // For iOS: use localhost
  static String get _baseUrl {
    try {
      if (Platform.isAndroid) {
        // Try emulator first, then device
        // We'll use 10.0.2.2 as primary (emulator), fallback to 127.0.0.1 happens in error handling
        return 'http://10.0.2.2:8000';
      }
      // iOS simulator / desktop
      return 'http://localhost:8000';
    } catch (_) {
      return 'http://localhost:8000';
    }
  }

  // Fallback host for physical devices with adb reverse
  static const String _fallbackBaseUrl = 'http://127.0.0.1:8000';

  static const Duration _timeout = Duration(seconds: 60);
  // Predictions (image upload) can take longer — allow more time.
  static const Duration _predictTimeout = Duration(seconds: 90);

  // Helper to try a request against primary and fallback hosts
  static Future<http.Response> _tryRequestWithFallback(
    Future<http.Response> Function(String) requestBuilder,
  ) async {
    try {
      return await requestBuilder(_baseUrl);
    } on SocketException catch (e) {
      // If primary host fails, try fallback
      try {
        return await requestBuilder(_fallbackBaseUrl);
      } catch (fallbackError) {
        // If both fail, throw original error
        throw e;
      }
    }
  }

  // ── Disease prediction via server ─────────────────────────────────────────
  static Future<PredictionResult> predict(File imageFile) async {
    try {
      // Try primary host first
      final response = await _predictWithHost(_baseUrl, imageFile);
      return response;
    } on SocketException {
      // Try fallback host
      try {
        return await _predictWithHost(_fallbackBaseUrl, imageFile);
      } catch (e) {
        throw Exception('Cannot reach backend at $_baseUrl or $_fallbackBaseUrl. Ensure the backend server is running and reachable from this device.');
      }
    }
  }

  static Future<PredictionResult> _predictWithHost(String baseUrl, File imageFile) async {
    final uri = Uri.parse('$baseUrl/predict');
    final request = http.MultipartRequest('POST', uri);
    request.files.add(await http.MultipartFile.fromPath('file', imageFile.path));

    try {
      final streamed = await request.send().timeout(_predictTimeout);
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return PredictionResult.fromJson(json);
      }

      // Try to extract useful error detail from the server
      String detail = response.body;
      try {
        final parsed = jsonDecode(response.body) as Map<String, dynamic>;
        detail = (parsed['detail'] ?? parsed['error'] ?? parsed['response'] ?? response.body).toString();
      } catch (_) {}

      throw Exception('Server prediction failed (${response.statusCode}): $detail');
    } on TimeoutException catch (_) {
      throw Exception('Prediction timed out after ${_predictTimeout.inSeconds}s');
    } on SocketException {
      rethrow;
    }
  }

  // ── Chatbot ───────────────────────────────────────────────────────────────
  static Future<String> chat({
    required String message,
    String? diseaseContext,
    List<Map<String, String>>? chatHistory,
    String language = 'en',
  }) async {
    try {
      return await _chatWithHost(
        _baseUrl,
        message: message,
        diseaseContext: diseaseContext,
        chatHistory: chatHistory,
        language: language,
      );
    } on SocketException {
      // Try fallback host
      try {
        return await _chatWithHost(
          _fallbackBaseUrl,
          message: message,
          diseaseContext: diseaseContext,
          chatHistory: chatHistory,
          language: language,
        );
      } catch (e) {
        throw Exception('Cannot reach backend at $_baseUrl or $_fallbackBaseUrl. Ensure the backend server is running and reachable from this device.');
      }
    }
  }

  static Future<String> _chatWithHost(
    String baseUrl, {
    required String message,
    String? diseaseContext,
    List<Map<String, String>>? chatHistory,
    String language = 'en',
  }) async {
    final uri = Uri.parse('$baseUrl/chat');

    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'message': message,
              'disease_context': diseaseContext ?? '',
              'chat_history': chatHistory ?? [],
              'language': language,
            }),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return json['response'] as String? ?? 'No response received.';
      }

      String detail = response.body;
      try {
        final parsed = jsonDecode(response.body) as Map<String, dynamic>;
        detail = (parsed['detail'] ?? parsed['error'] ?? parsed['response'] ?? response.body).toString();
      } catch (_) {}

      throw Exception('Chat failed (${response.statusCode}): $detail');
    } on TimeoutException catch (_) {
      throw Exception('Chat request timed out after ${_timeout.inSeconds}s');
    } on SocketException {
      rethrow;
    }
  }

  // ── Health check ──────────────────────────────────────────────────────────
  static Future<bool> isServerAvailable() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/health'))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) return true;
    } catch (_) {
      // ignore and try fallback
    }

    try {
      final response = await http
          .get(Uri.parse('$_fallbackBaseUrl/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
