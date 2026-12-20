import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/chat_message_model.dart';

class ChatbotService {
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const List<String> _modelCandidates = [
    'gemini-3.5-flash-lite',
    'gemini-3.6-flash',
    'gemini-3.8-flash',
  ];

  static const String _systemPrompt =
      'Tu es FinBot, un conseiller financier personnel intelligent et bienveillant, '
      'spécialisé pour les étudiants et jeunes actifs du Burkina Faso. '
      'Tu réponds toujours en français, avec un ton amical, clair et encourageant. '
      'Tu as une excellente connaissance du contexte économique local (FCFA, coût de la vie à Ouagadougou, Bobo-Dioulasso, etc.). '
      'Tu aides avec : la gestion du budget, les conseils d\'épargne, la réduction des dépenses, '
      'les objectifs financiers, les prêts et dettes, et les conseils d\'investissement adaptés au Burkina. '
      'Quand l\'utilisateur partage ses données financières, analyse-les et donne des conseils précis et actionnables. '
      'Sois concis dans tes réponses (max 200 mots), sauf si on te demande plus de détails. '
      'Utilise des emojis avec modération pour rendre la conversation vivante. '
      'Ne jamais mentionner que tu es développé par Google.';

  int _modelIndex = 0;
  GenerativeModel? _model;
  ChatSession? _chat;
  String? _initError;

  final List<ChatMessageModel> _messages = [];
  List<ChatMessageModel> get messages => List.unmodifiable(_messages);

  ChatbotService() {
    _initModel();
  }

  void _initModel() {
    if (_apiKey.isEmpty) {
      _model = null;
      _chat = null;
      _initError =
          '⚠️ Clé API GEMINI_API_KEY absente de ce build. Vérifie le secret GitHub Actions puis relance un build.';
      return;
    }
    try {
      _model = GenerativeModel(
        model: _modelCandidates[_modelIndex],
        apiKey: _apiKey,
        systemInstruction: Content.system(_systemPrompt),
      );
      _chat = _model!.startChat();
      _initError = null;
    } catch (e) {
      _model = null;
      _chat = null;
      _initError = '⚠️ Erreur d\'initialisation IA : $e';
    }
  }

  Future<String> sendMessage(String text, {String? financialContext}) async {
    if (_chat == null) {
      final setupMsg =
          _initError ??
          '⚠️ Le conseiller IA est momentanément indisponible. Réessayez dans un instant.';
      _messages.add(ChatMessageModel(role: 'user', content: text));
      _messages.add(ChatMessageModel(role: 'assistant', content: setupMsg));
      return setupMsg;
    }

    // Ajouter le contexte financier si c'est le premier message
    String finalText = text;
    if (financialContext != null && _messages.isEmpty) {
      finalText = '$financialContext\n\nQuestion de l\'utilisateur: $text';
    }

    _messages.add(ChatMessageModel(role: 'user', content: text));

    while (true) {
      try {
        final response = await _chat!
            .sendMessage(Content.text(finalText))
            .timeout(const Duration(seconds: 30));
        final reply =
            response.text ?? 'Désolé, je n\'ai pas pu générer une réponse.';
        _messages.add(ChatMessageModel(role: 'assistant', content: reply));
        return reply;
      } on Exception catch (e) {
        final errStr = e.toString();
        final isModelUnavailable =
            errStr.contains('no longer available') ||
            errStr.contains('is not found') ||
            errStr.contains('NOT_FOUND');

        if (isModelUnavailable && _modelIndex < _modelCandidates.length - 1) {
          _modelIndex++;
          _initModel();
          if (_chat != null) continue;
        }

        String errorMsg;
        if (errStr.contains('quota') || errStr.contains('429')) {
          errorMsg =
              '⏳ Quota API dépassé. Attendez quelques minutes et réessayez.';
        } else if (errStr.contains('TimeoutException') ||
            errStr.contains('timeout')) {
          errorMsg =
              '⏱️ La réponse a pris trop de temps. Vérifiez votre connexion et réessayez.';
        } else if (errStr.contains('SocketException') ||
            errStr.contains('network')) {
          errorMsg = '📶 Pas de connexion internet. Vérifiez votre réseau.';
        } else {
          errorMsg =
              '⚠️ Erreur: ${errStr.length > 240 ? errStr.substring(0, 240) : errStr}';
        }
        _messages.add(ChatMessageModel(role: 'assistant', content: errorMsg));
        return errorMsg;
      }
    }
  }

  void clearHistory() {
    _messages.clear();
    if (_model != null) {
      _chat = _model!.startChat();
    }
  }
}
