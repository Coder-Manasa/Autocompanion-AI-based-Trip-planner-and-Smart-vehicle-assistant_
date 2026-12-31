import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Connects the Flutter client to the Python FastAPI backend.
/// Pass `--dart-define=API_BASE_URL=https://your-api.example.com` for production.
class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );

  Uri _uri(String path) => Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$path');

  Stream<Map<String, dynamic>> streamTripPlan(Map<String, dynamic> payload) async* {
    final request = http.Request('POST', _uri('/api/trips/plan'))
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode({...payload, 'stream': true});

    final client = http.Client();
    try {
      final response = await client.send(request);
      if (response.statusCode >= 400) {
        final body = await response.stream.bytesToString();
        throw Exception(_extractError(body, 'Failed to generate trip plan.'));
      }
      await for (final event in _parseSseStream(response.stream)) {
        yield event;
      }
    } finally {
      client.close();
    }
  }

  Future<Map<String, dynamic>> extractDocument({
    String? base64Data,
    String? mimeType,
    String? rawText,
  }) async {
    final response = await http.post(
      _uri('/api/documents/extract'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'base64Data': base64Data,
        'mimeType': mimeType,
        'rawText': rawText,
      }),
    );
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception((decoded['error'] ?? 'Document extraction failed.').toString());
    }
    return decoded;
  }

  Stream<Map<String, dynamic>> streamAssistantChat({
    required List<Map<String, String>> messages,
    required String contextSummary,
  }) async* {
    final request = http.Request('POST', _uri('/api/assistant/chat'))
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode({
        'messages': messages,
        'contextSummary': contextSummary,
        'stream': true,
      });

    final client = http.Client();
    try {
      final response = await client.send(request);
      if (response.statusCode >= 400) {
        final body = await response.stream.bytesToString();
        throw Exception(_extractError(body, 'Assistant request failed.'));
      }
      await for (final event in _parseSseStream(response.stream)) {
        yield event;
      }
    } finally {
      client.close();
    }
  }

  Stream<Map<String, dynamic>> _parseSseStream(http.ByteStream byteStream) async* {
    String buffer = '';
    await for (final chunk in byteStream.transform(utf8.decoder)) {
      buffer += chunk;
      final lines = buffer.split('\n');
      buffer = lines.removeLast();
      for (final rawLine in lines) {
        final line = rawLine.trim();
        if (!line.startsWith('data:')) continue;
        final jsonStr = line.substring(5).trim();
        if (jsonStr.isEmpty) continue;
        yield jsonDecode(jsonStr) as Map<String, dynamic>;
      }
    }
  }

  String _extractError(String body, String fallback) {
    try {
      final map = jsonDecode(body) as Map<String, dynamic>;
      return (map['error'] ?? map['detail'] ?? fallback).toString();
    } catch (_) {
      return fallback;
    }
  }
}
