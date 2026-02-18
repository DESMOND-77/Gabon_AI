import 'dart:convert';
import 'package:http/http.dart' as http;

/// Minimal OpenAI API client using the REST endpoints directly.
///
/// This avoids pulling in a third-party package; you only need `http` which
/// is already commonly used in Flutter apps. Supply your API key when
/// constructing the service and keep it secret (use secure storage or
/// environment variables in production).
/// Exception thrown when the OpenAI account has insufficient quota.
class QuotaExceededException implements Exception {
  final String message;
  QuotaExceededException([this.message = 'Quota exceeded.']);

  @override
  String toString() => 'QuotaExceededException: $message';
}

class OpenAiService {
  final String _apiKey;
  final String _baseUrl;

  /// Whether a non-empty API key was provided.
  bool get isConfigured => _apiKey.isNotEmpty;
  OpenAiService(
      {required String apiKey,
      String baseUrl = 'https://openrouter.ai/api/v1/chat/completions'})
      : _apiKey = apiKey,
        _baseUrl = baseUrl;

  Future<String> generateResponse(String prompt) async {
    final res = await http.post(
      // qwen/qwen3-next-80b-a3b-instruct:free
      // deepseek/deepseek-r1-0528:free
      // google/gemma-3-27b-it:free
      // google/gemma-3-4b-it:free
      // meta-llama/llama-3.3-70b-instruct:free
      Uri.parse("https://openrouter.ai/api/v1/chat/completions"),
      headers: {
        "Authorization":
            "Bearer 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",
        "Content-Type": "application/json",
      },
      body: json.encode({
        "model": "meta-llama/llama-3.3-70b-instruct:free",
        "messages": [
          {"role": "user", "content": prompt}
        ],
        // "reasoning": {"enabled": true},
        // "max_tokens": 500,
        // "temperature": 0.7,
      }),
    );

    if (res.statusCode != 200) {
      // handle quota error separately so UI can respond appropriately
      if (res.statusCode == 429 ||
          res.body.contains('insufficient_quota') ||
          res.body.contains('quota')) {
        throw QuotaExceededException('OpenAI quota exceeded or limit reached.');
      }
      throw Exception('OpenAI API error: ${res.statusCode} ${res.body}');
    }

    final decoded = json.decode(res.body);

    // OpenRouter chat completions return choices containing a "message" object
    // with the assistant content. Older OpenAI endpoints sometimes returned a
    // plain "text" field directly on the choice. Handle both formats so the
    // service works regardless of which API is hit.
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('OpenAI response missing choices: ${res.body}');
    }

    final first = choices.first as Map<String, dynamic>;
    String? text;

    if (first.containsKey('message')) {
      final message = first['message'] as Map<String, dynamic>?;
      text = message?['content']?.toString();
    }

    text ??= first['text']?.toString();

    return text?.trim() ?? '';
  }
}
