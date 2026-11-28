import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// Exception thrown when the AI request limit or quota is reached.
class QuotaExceededException implements Exception {
  final String message;

  QuotaExceededException([this.message = 'Limite de requêtes IA atteinte.']);

  @override
  String toString() => 'QuotaExceededException: $message';
}

/// Calls the authenticated Gabon_AI Cloudflare Worker.
/// The OpenAI API key is stored only in the backend secret environment.
class OpenAiService {
  static const String _endpoint =
      'https://gabon-ai-api.fragrant-queen-ddd2.workers.dev/api/ai/chat';

  OpenAiService();

  Future<String> generateResponse(String prompt) async {
    final cleanPrompt = prompt.trim();

    if (cleanPrompt.isEmpty) {
      throw ArgumentError('Le message ne peut pas être vide.');
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('Vous devez être connecté pour utiliser l’assistant IA.');
    }

    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw Exception('Session Firebase invalide. Veuillez vous reconnecter.');
    }

    try {
      final response = await http
          .post(
            Uri.parse(_endpoint),
            headers: {
              'Authorization': 'Bearer $idToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'message': cleanPrompt}),
          )
          .timeout(const Duration(seconds: 60));

      if (response.statusCode == 401) {
        throw Exception('Session expirée. Veuillez vous reconnecter.');
      }

      if (response.statusCode == 429) {
        throw QuotaExceededException();
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Service IA indisponible (${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final answer = decoded['response']?.toString().trim();

      if (answer == null || answer.isEmpty) {
        throw Exception('Le serveur IA a retourné une réponse vide.');
      }

      return answer;
    } on TimeoutException {
      throw Exception('Le service IA met trop de temps à répondre.');
    } on FormatException {
      throw Exception('Réponse invalide reçue du serveur IA.');
    }
  }
}
