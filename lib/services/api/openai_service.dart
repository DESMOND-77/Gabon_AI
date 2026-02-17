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
// https://router.huggingface.co/v1/chat/
// https://api.openai.com/v1/completions
// https://api.openai.com/v1/responses
  OpenAiService(
      {required String apiKey, String baseUrl = 'https://api.openai.com/v1'})
      : _apiKey = apiKey,
        _baseUrl = baseUrl;

  Future<String> generateResponse(String prompt) async {
    // final uri = Uri.parse('$_baseUrl/responses');
    // final payload = {
    //   'model': 'gpt-5.2',
    //   'prompt': prompt,
    //   'max_tokens': 500,
    //   'temperature': 0.7,
    // };

    // final res = await http.post(
    //   uri,
    //   headers: {
    //     'Content-Type': 'application/json',
    //     'Authorization': 'Bearer $_apiKey',
    //   },
    //   body: json.encode(payload),
    // );

    final res = await http.post(
      Uri.parse("https://openrouter.ai/api/v1/chat/completions"),
      headers: {
        "Authorization":
            "Bearer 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",
      },
      body: json.encode({
        "model": "openai/GPT-4",
        "messages": [
          {"role": "user", "content": prompt}
        ],
        "reasoning": {"enabled": true},
        "max_tokens": 500,
        "temperature": 0.7,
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
