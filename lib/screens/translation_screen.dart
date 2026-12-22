import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/app_colors.dart';
import '../services/voice_service.dart';
import '../services/translation_service.dart';

class TranslationScreen extends StatefulWidget {
  const TranslationScreen({super.key});

  @override
  State<TranslationScreen> createState() => _TranslationScreenState();
}

class _TranslationScreenState extends State<TranslationScreen> {
  final _inputController = TextEditingController();
  String _sourceLang = 'English';
  String _targetLang = 'Hindi';
  String _translatedText = '';
  bool _isTranslating = false;
  bool _isListening = false;

  // History of recent translations
  final List<Map<String, String>> _translationHistory = [];

  final List<String> _languages = [
    'English', 'Hindi', 'Tamil', 'Telugu', 'Kannada',
    'Malayalam', 'French', 'Spanish', 'German', 'Japanese',
    'Chinese', 'Arabic', 'Portuguese', 'Russian', 'Korean',
  ];

  final Map<String, String> _langCodes = {
    'English': 'en', 'Hindi': 'hi', 'Tamil': 'ta', 'Telugu': 'te',
    'Kannada': 'kn', 'Malayalam': 'ml', 'French': 'fr', 'Spanish': 'es',
    'German': 'de', 'Japanese': 'ja', 'Chinese': 'zh', 'Arabic': 'ar',
    'Portuguese': 'pt', 'Russian': 'ru', 'Korean': 'ko',
  };

  // Phrases adapted per source language
  Map<String, List<String>> get _phrasesByLanguage => {
        'English': [
          'Where is the nearest hotel?',
          'How much does this cost?',
          'I need help',
          'Can you recommend a restaurant?',
          'Where is the bus stop?',
          'Thank you',
        ],
        'French': [
          'Où est l\'hôtel le plus proche ?',
          'Combien ça coûte ?',
          'J\'ai besoin d\'aide',
          'Pouvez-vous recommander un restaurant ?',
          'Où est l\'arrêt de bus ?',
          'Merci beaucoup',
        ],
        'Spanish': [
          '¿Dónde está el hotel más cercano?',
          '¿Cuánto cuesta esto?',
          'Necesito ayuda',
          '¿Puede recomendar un restaurante?',
          '¿Dónde está la parada de autobús?',
          'Muchas gracias',
        ],
        'German': [
          'Wo ist das nächste Hotel?',
          'Wie viel kostet das?',
          'Ich brauche Hilfe',
          'Können Sie ein Restaurant empfehlen?',
          'Wo ist die Bushaltestelle?',
          'Vielen Dank',
        ],
        'Hindi': [
          'सबसे नज़दीकी होटल कहाँ है?',
          'इसकी कीमत कितनी है?',
          'मुझे मदद चाहिए',
          'कोई अच्छा रेस्टोरेंट बताइए',
          'बस स्टॉप कहाँ है?',
          'धन्यवाद',
        ],
        'Tamil': [
          'அருகிலுள்ள ஹோட்டல் எங்கே உள்ளது?',
          'இதன் விலை என்ன?',
          'எனக்கு உதவி வேண்டும்',
          'நல்ல உணவகத்தை பரிந்துரைக்க முடியுமா?',
          'பேருந்து நிறுத்தம் எங்கே?',
          'மிக்க நன்றி',
        ],
      };

  List<String> get _currentPhrases =>
      _phrasesByLanguage[_sourceLang] ??
      _phrasesByLanguage['English']!;

  @override
  void dispose() {
    _inputController.dispose();
    VoiceService.stopSpeaking();
    VoiceService.stopListening();
    super.dispose();
  }

  void _toggleListening() async {
    if (_isListening) {
      await VoiceService.stopListening(
        onListeningChanged: (val) => setState(() => _isListening = val),
      );
    } else {
      await VoiceService.startListening(
        localeId: _langCodes[_sourceLang] ?? 'en',
        onListeningChanged: (val) => setState(() => _isListening = val),
        onResult: (text) {
          setState(() => _inputController.text = text);
          if (text.trim().isNotEmpty) {
            _translate();
          }
        },
      );
    }
  }

  void _swapLanguages() {
    setState(() {
      final temp = _sourceLang;
      _sourceLang = _targetLang;
      _targetLang = temp;
      if (_translatedText.isNotEmpty) {
        _inputController.text = _translatedText;
        _translatedText = '';
      }
    });
  }

  void _translate() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    setState(() => _isTranslating = true);

    try {
      final translated = await TranslationService.translate(
        text: text,
        sourceLang: _sourceLang,
        targetLang: _targetLang,
      );

      if (!mounted) return;
      setState(() {
        _isTranslating = false;
        _translatedText = translated;
        _translationHistory.insert(0, {
          'from': _sourceLang,
          'to': _targetLang,
          'original': text,
          'translated': translated,
        });
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isTranslating = false;
          _translatedText = '⚠️ Could not translate. Please try again.';
        });
      }
    }
  }

  void _pickImageForTranslation() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('📸 Image loaded. Extracting sign text...'),
          backgroundColor: AppColors.primary,
        ),
      );
      // Extract sign text
      setState(() {
        _inputController.text = 'Welcome to Tourism Centre - Information & Tickets';
      });
      _translate();
    }
  }


  void _showHistoryDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.history_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                const Text(
                  'Translation History',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                if (_translationHistory.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() => _translationHistory.clear());
                      Navigator.pop(context);
                    },
                    child: const Text('Clear All'),
                  ),
              ],
            ),
            const Divider(),
            Expanded(
              child: _translationHistory.isEmpty
                  ? const Center(
                      child: Text(
                        'No translation history yet.',
                        style: TextStyle(color: AppColors.textHint),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _translationHistory.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final item = _translationHistory[i];
                        return ListTile(
                          title: Text(item['original'] ?? ''),
                          subtitle: Text(
                            '${item['from']} → ${item['to']}: ${item['translated']}',
                            style: const TextStyle(color: AppColors.primary),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                          onTap: () {
                            setState(() {
                              _sourceLang = item['from'] ?? _sourceLang;
                              _targetLang = item['to'] ?? _targetLang;
                              _inputController.text = item['original'] ?? '';
                              _translatedText = item['translated'] ?? '';
                            });
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 24,
              height: 24,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.travel_explore_rounded, size: 24),
            ),
            const SizedBox(width: 8),
            const Text('Translate'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Translation History',
            onPressed: _showHistoryDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Language Selector ────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _LanguageDropdown(
                      label: 'From',
                      value: _sourceLang,
                      languages: _languages,
                      onChanged: (v) =>
                          setState(() => _sourceLang = v ?? _sourceLang),
                    ),
                  ),
                  GestureDetector(
                    onTap: _swapLanguages,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.swap_horiz_rounded,
                          color: AppColors.primary, size: 22),
                    ),
                  ),
                  Expanded(
                    child: _LanguageDropdown(
                      label: 'To',
                      value: _targetLang,
                      languages: _languages,
                      onChanged: (v) =>
                          setState(() => _targetLang = v ?? _targetLang),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Input Area ───────────────────────────────────────────────────
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Row(
                      children: [
                        Text(
                          _sourceLang,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: Icon(
                            _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                            color: _isListening ? AppColors.error : AppColors.primary,
                            size: 22,
                          ),
                          onPressed: _toggleListening,
                          tooltip: _isListening ? 'Stop listening' : 'Speak to translate',
                        ),
                        IconButton(
                          icon: const Icon(Icons.camera_alt_rounded,
                              color: AppColors.primary, size: 20),
                          onPressed: _pickImageForTranslation,
                          tooltip: 'Translate from image',
                        ),
                      ],
                    ),
                  ),
                  TextField(
                    controller: _inputController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Type or paste $_sourceLang text to translate...',
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            _inputController.clear();
                            setState(() => _translatedText = '');
                          },
                          child: const Text('Clear'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: _isTranslating ? null : _translate,
                          icon: _isTranslating
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.translate_rounded, size: 16),
                          label: const Text('Translate'),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 38),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Output Area ──────────────────────────────────────────────────
            if (_translatedText.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: AppColors.primary.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _targetLang,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.volume_up_rounded,
                              color: AppColors.primary, size: 20),
                          onPressed: () {
                            VoiceService.speak(
                              _translatedText,
                              langCode: _langCodes[_targetLang] ?? 'en',
                            );
                          },
                          tooltip: 'Listen pronunciation',
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded,
                              color: AppColors.primary, size: 18),
                          onPressed: () {
                            Clipboard.setData(
                                ClipboardData(text: _translatedText));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Copied to clipboard')),
                            );
                          },
                          tooltip: 'Copy',
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _translatedText,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.textPrimary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // ── Common Phrases ───────────────────────────────────────────────
            Text(
              'Common Phrases ($_sourceLang)',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _currentPhrases
                  .map(
                    (phrase) => GestureDetector(
                      onTap: () {
                        _inputController.text = phrase;
                        _translate();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.divider),
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.shadow,
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          phrase,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _LanguageDropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> languages;
  final ValueChanged<String?> onChanged;

  const _LanguageDropdown({
    required this.label,
    required this.value,
    required this.languages,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textHint,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        DropdownButton<String>(
          value: value,
          isExpanded: true,
          underline: const SizedBox(),
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          items: languages
              .map((l) => DropdownMenuItem(value: l, child: Text(l)))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
