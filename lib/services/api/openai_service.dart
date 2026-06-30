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
  /// Whether a non-empty API key was provided.
  // bool get isConfigured => _apiKey.isNotEmpty;
  OpenAiService();

  Future<String> generateResponse(String prompt) async {
    final String apiKey;
    final String baseUrl;

    // Example for OpenRouter's official API (requires a compatible model and endpoint):
    baseUrl = "https://openrouter.ai/api/v1/chat/completions";
    apiKey ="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";
    // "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"
    // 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
    final openR0uterModels = [
        "qwen/qwen3-next-80b-a3b-instruct:free",
        "deepseek/deepseek-r1-0528:free",
        "google/gemma-3-27b-it:free",
        "google/gemma-3-4b-it:free",
        "meta-llama/llama-3.1-70b-instruct",//m
        "meta-llama/llama-3.1-70b-instruct:free",
        "meta-llama/llama-3.3-70b-instruct:free",
        "meta-llama/llama-3.2-3b-instruct:free",
        "openrouter/fusion",//pass
        "nvidia/nemotron-3.5-content-safety:free",//pass
        "openrouter/free",//pass
      ];
    final res = await http.post(
      Uri.parse(baseUrl),
      headers: {
        "Authorization": "Bearer $apiKey",
        "Content-Type": "application/json",
      },
      body: json.encode({
        "model": openR0uterModels.last,
        "messages": [
          {"role": "user", "content": prompt}
        ],
      }),
    );

    // Example for OpenAI's official API (requires a compatible model and endpoint):
    // gpt-5.4-nano-2026-03-17
    // gpt-5.4-mini-2026-03-17
    // baseUrl = "https://api.openai.com/v1/responses";
    // apiKey =
    //     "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";
    // final payload = {
    //   'model': 'gpt-4o-mini-2024-07-18',
    //   'input': prompt,
    //   'temperature': 0.7,
    // };
    // final res = await http.post(
    //   Uri.parse(baseUrl),
    //   headers: {
    //     'Content-Type': 'application/json',
    //     'Authorization': 'Bearer $fapiKey',
    //   },
    //   body: json.encode(payload),
    // );

    // Example for huggingface's official API (requires a compatible model and endpoint):
    // baseUrl = "https://router.huggingface.co/v1/chat/completions";
    // apiKey = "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";
    // final payload = {
    //   // openai/gpt-oss-120b:groq
    //   // meta-llama/Llama-3.2-3B-Instruct:together
    //   // meta-llama/Llama-3.1-405B-evals
    //   "model": "meta-llama/Llama-3.1-405B-evals",
    //   "messages": [
    //     {"role": "user", "content": prompt}
    //   ],
    // };
    // final res = await http.post(
    //   Uri.parse(baseUrl),
    //   headers: {
    //     'Content-Type': 'application/json',
    //     'Authorization': 'Bearer $apiKey',
    //   },
    //   body: json.encode(payload),
    // );

    if (res.statusCode != 200) {
      // handle quota error separately so UI can respond appropriately
      if (res.statusCode == 429 ||
          res.body.contains('insufficient_quota') ||
          res.body.contains('quota')) {
        throw QuotaExceededException('quota exceeded or limit reached.');
      }
      throw Exception('AI API error: ${res.statusCode} ${res.body}');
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
