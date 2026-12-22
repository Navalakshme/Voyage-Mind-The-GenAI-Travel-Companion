import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/app_config.dart';

class TranslationService {
  static Future<String> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
  }) async {
    try {
      final url = Uri.parse('${AppConfig.apiBaseUrl}/api/ai/plan');
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'task': 'translate',
              'systemPrompt':
                  'You are a professional multilingual translator. Translate the user input accurately from $sourceLang to $targetLang. Output ONLY the translated text without quotes, notes, or explanations.',
              'userPrompt': text.trim(),
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final reply = data['text']?.toString() ?? '';
        if (reply.trim().isNotEmpty) {
          return reply.trim();
        }
      }
    } catch (_) {}

    // Fallback dictionary for common travel phrases
    final fallback = _getQuickTranslation(text, sourceLang, targetLang);
    if (fallback != null) return fallback;

    return 'Translation unavailable offline ($targetLang): $text';
  }

  static String? _getQuickTranslation(String text, String src, String tgt) {
    final t = text.toLowerCase().trim();
    final tgtLower = tgt.toLowerCase();

    final dict = <String, Map<String, String>>{
      'where is the nearest hotel?': {
        'hindi': 'सबसे नज़दीकी होटल कहाँ है?',
        'french': 'Où est l\'hôtel le plus proche ?',
        'spanish': '¿Dónde está el hotel más cercano?',
        'tamil': 'அருகிலுள்ள ஹோட்டல் எங்கே உள்ளது?',
        'telugu': 'సమీపంలోని హోటల్ ఎక్కడ ఉంది?',
        'kannada': 'ಹತ್ತಿರದ ಹೋಟೆಲ್ ಎಲ್ಲಿದೆ?',
        'german': 'Wo ist das nächste Hotel?',
      },
      'how much does this cost?': {
        'hindi': 'इसकी कीमत कितनी है?',
        'french': 'Combien ça coûte ?',
        'spanish': '¿Cuánto cuesta esto?',
        'tamil': 'இதன் விலை என்ன?',
        'telugu': 'దీని ధర ఎంత?',
        'kannada': 'ಇದರ ಬೆಲೆ ಎಷ್ಟು?',
        'german': 'Wie viel kostet das?',
      },
      'i need help': {
        'hindi': 'मुझे मदद चाहिए।',
        'french': 'J\'ai besoin d\'aide.',
        'spanish': 'Necesito ayuda.',
        'tamil': 'எனக்கு உதவி வேண்டும்.',
        'telugu': 'నాకు సహాయం కావాలి.',
        'kannada': 'ನನಗೆ ಸಹಾಯ ಬೇಕು.',
        'german': 'Ich brauche Hilfe.',
      },
      'thank you': {
        'hindi': 'धन्यवाद',
        'french': 'Merci',
        'spanish': 'Gracias',
        'tamil': 'நன்றி',
        'telugu': 'ధన్యవాదాలు',
        'kannada': 'ಧನ್ಯವಾದಗಳು',
        'german': 'Danke',
      },
      'where is the bus stop?': {
        'hindi': 'बस स्टॉप कहाँ है?',
        'french': 'Où est l\'arrêt de bus ?',
        'spanish': '¿Dónde está la parada de autobús?',
        'tamil': 'பேருந்து நிறுத்தம் எங்கே?',
        'telugu': 'బస్సు స్టాప్ ఎక్కడ ఉంది?',
        'kannada': 'ಬಸ್ ನಿಲ್ದಾಣ ಎಲ್ಲಿದೆ?',
        'german': 'Wo ist die Bushaltestelle?',
      },
    };

    for (final entry in dict.entries) {
      if (t.contains(entry.key) || entry.key.contains(t)) {
        for (final langEntry in entry.value.entries) {
          if (tgtLower.contains(langEntry.key)) {
            return langEntry.value;
          }
        }
      }
    }

    return null;
  }
}
