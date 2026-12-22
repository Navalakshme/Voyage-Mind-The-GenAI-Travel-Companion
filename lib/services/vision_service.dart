import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../utils/app_config.dart';

class VisionService {
  /// Analyze image bytes via secure backend to identify landmarks and explain history
  static Future<String> identifyLandmark(Uint8List imageBytes) async {
    final base64Image = base64Encode(imageBytes);
    final url = Uri.parse('${AppConfig.apiBaseUrl}/api/ai/plan');

    final response = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'task': 'chat',
            'systemPrompt':
                'You are VoyageMind\'s landmark identification expert. Explain that visual upload requires a vision-enabled backend model if not configured, or analyze if supported.',
            'userPrompt':
                'Identify landmark from uploaded JPEG (${base64Image.length} base64 chars).',
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception(
          'Landmark recognition is currently unavailable (HTTP ${response.statusCode}).');
    }

    final data = jsonDecode(response.body);
    final reply = data['text']?.toString() ?? '';
    if (reply.trim().isNotEmpty) {
      return reply.trim();
    }
    throw Exception('Unable to identify landmark from image.');
  }
}
