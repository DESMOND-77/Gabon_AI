import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// Exception thrown when the OpenAI account has insufficient quota.
class QuotaExceededException implements Exception {
  final String message;
  QuotaExceededException([this.message = 'Quota exceeded.']);

  @override
  String toString() => 'QuotaExceededException: $message';
}

/// Calls the authenticated Firebase Cloud Function proxy.
/// The OpenAI API key is kept server-side in Google Secret Manager.
class OpenAiService {
  static const String _endpoint =
      'https://us-central1-agentai-be16f.cloudfunctions.net/generateAiResponse';

  OpenAiService();

  Future<String> generateResponse(String prompt) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('Vous devez être connecté pour utiliser l’assistant IA.');
    }

    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw Exception('Session Firebase invalide. Veuillez vous reconnecter.');
    }

    final response = await http.post(
      Uri.parse(_endpoint),
      headers: {
        'Authorization': 'Bearer ' + idToken,
        'Content-Type': 'application/json',
      },
      body: json.encode({'prompt': prompt}),
    );

    if (response.statusCode == 429) {
      throw QuotaExceededException('Limite ou quota IA atteint.');
    }
    if (response.statusCode != 200) {
      throw Exception('Service IA indisponible (' +
          response.statusCode.toString() + ').');
    }

    final decoded = json.decode(response.body) as Map<String, dynamic>;
    return decoded['response']?.toString().trim() ?? '';
  }
}
