import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class VisionService {
  static const String _model = 'Qwen/Qwen2.5-VL-72B-Instruct';

  /// Analyze image bytes to identify landmarks and explain history
  static Future<String> identifyLandmark(Uint8List imageBytes) async {
    final apiKey = dotenv.env['HUGGINGFACE_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('Hugging Face API key is not configured.');
    }

    final base64Image = base64Encode(imageBytes);
    final url = Uri.parse('https://router.huggingface.co/v1/chat/completions');

    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': _model,
        'messages': [
          {
            'role': 'system',
            'content': 'You are VoyageMind\'s landmark identification and tourism expert. Analyze the traveler\'s image to identify any landmark, monument, building, or scenic location, and provide historical and visitor insights.',
          },
          {
            'role': 'user',
            'content': [
              {
                'type': 'text',
                'text': 'Identify this landmark, monument, or attraction. Provide: 1. Name & Location. 2. Historical & Cultural Significance. 3. Practical Visitor Tips (best photography angles, visiting hours, advice). Keep it engaging, structured, and use bullet points and emojis.',
              },
              {
                'type': 'image_url',
                'image_url': {
                  'url': 'data:image/jpeg;base64,$base64Image',
                },
              },
            ],
          },
        ],
        'max_tokens': 600,
        'temperature': 0.5,
      }),
    ).timeout(const Duration(seconds: 45));

    if (response.statusCode != 200) {
      throw Exception('Vision model failed (${response.statusCode}): ${response.body}');
    }

    final data = jsonDecode(response.body);
    if (data is Map && data['choices'] is List && (data['choices'] as List).isNotEmpty) {
      final reply = data['choices'][0]['message']['content'] as String? ?? '';
      if (reply.trim().isNotEmpty) {
        return reply.trim();
      }
    }

    return '🏛️ I could see the image, but could not identify a distinct landmark. Please ensure the monument or building is clearly visible.';
  }
}
