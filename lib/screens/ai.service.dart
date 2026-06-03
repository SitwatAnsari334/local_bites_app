import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config/api_keys.dart';

class AIService {
  static const String apiKey = ApiKeys.openAiApiKey;

  static Future<String> getReply(String message) async {
    final url = Uri.parse("https://api.openai.com/v1/chat/completions");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $apiKey",
      },
      body: jsonEncode({
        "model": "gpt-4o-mini",
        "messages": [
          {
            "role": "system",
            "content":
                "You are a smart and helpful AI chatbot for a food delivery app in Pakistan. Answer exactly what the user asks. If asking about food, suggest clearly. Compare items clearly if asked. Keep answer short unless detail requested. Do not add random, unrelated content. Use Pakistani food examples if relevant.",
          },
          {"role": "user", "content": message},
        ],
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data["choices"][0]["message"]["content"];
    } else {
      return "Sorry, I couldn't process your request.";
    }
  }
}
