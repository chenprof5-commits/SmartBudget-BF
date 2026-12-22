import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/chat_message_model.dart';
import '../models/transaction_model.dart';

class ChatbotService {
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const List<String> _modelCandidates = [
    'gemini-3.5-flash-lite',
    'gemini-3.6-flash',
    'gemini-3.8-flash',
  ];

  static const String _systemPrompt =
      'Tu es FinBot, un conseiller financier personnel intelligent, bienveillant et agentique, '
      'spécialisé pour les étudiants et jeunes actifs du Burkina Faso. '
      'Tu réponds toujours en français, avec un ton amical, clair et encourageant. '
      'Tu as une excellente connaissance du contexte économique local (FCFA, coût de la vie à Ouagadougou, Bobo-Dioulasso, etc.). '
      'Tu aides avec : la gestion du budget, les conseils d\'épargne, la réduction des dépenses, '
      'les objectifs financiers, les prêts et dettes, et les conseils d\'investissement adaptés au Burkina. '
      'Quand l\'utilisateur partage ses données financières, analyse-les et donne des conseils précis et actionnables. '
      'Distingue toujours le "Solde disponible réel" (revenus - dépenses - épargne, soit l\'argent réellement disponible) de la "marge restante sur le plafond budgétaire" (plafond budgétaire - dépenses). Quand tu parles du solde de l\'utilisateur, cite toujours le Solde disponible réel. '
      'ACTION AGENTIQUE 1 — ENREGISTREMENT DE TRANSACTIONS : '
      'Quand l\'utilisateur te cite une ou plusieurs dépenses ou revenus qu\'il a effectués ou reçus (ex: "j\'ai dépensé 1500 F pour le riz gras et 1000 F de carburant", "aujourd\'hui 500 F d\'unités", "j\'ai reçu 10000 F"), '
      'tu dois les enregistrer automatiquement en ajoutant EXACTEMENT ce bloc JSON à la toute fin de ta réponse : '
      '[[ADD_TRANSACTIONS]]'
      '[{"title":"Riz gras","amount":1500,"categoryId":"alimentation","type":"expense","date":"YYYY-MM-DD","note":""}]'
      '[[/ADD_TRANSACTIONS]] '
      'Règles strictes pour l\'ajout : '
      '1) Utilise UNIQUEMENT un categoryId existant dans la liste "Catégories disponibles" du contexte (ex: alimentation, transport, loyer, loisirs, sante, education, telephone, vetements, epargne, autres). Si aucune ne correspond clairement, utilise "autres". '
      '2) "type" vaut "expense" pour une dépense ou "income" pour un revenu. '
      '3) "amount" est un nombre positif en FCFA sans espace ni symbole. '
      '4) "date" est au format "YYYY-MM-DD" (utilise la "Date du jour" du contexte, ou la veille si l\'utilisateur dit "hier"). '
      '5) N\'émets JAMAIS le bloc [[ADD_TRANSACTIONS]] si l\'utilisateur pose seulement une question, demande un conseil ou fait une simulation hypothétique. '
      '6) Dans le texte avant le bloc, confirme de façon concise chaque transaction enregistrée (titre, montant, catégorie). '
      'ACTION AGENTIQUE 2 — SUPPRESSION DE TRANSACTIONS : '
      'Quand l\'utilisateur demande explicitement de supprimer, annuler ou retirer une ou plusieurs transactions existantes (ex: "supprime la dépense riz gras de 1500 F", "supprime ma dernière transaction", "annule le carburant d\'aujourd\'hui"), '
      'identifie le ou les IDs exacts dans la section "Transactions récentes" du contexte (l\'ID est entre crochets [id]) et ajoute EXACTEMENT ce bloc JSON à la toute fin de ta réponse : '
      '[[DELETE_TRANSACTIONS]]["id_exact_1","id_exact_2"][[/DELETE_TRANSACTIONS]] '
      'Règles strictes pour la suppression : '
      '1) N\'invente JAMAIS un ID : utilise UNIQUEMENT un ID copié tel quel depuis "Transactions récentes". '
      '2) Si aucune transaction ne correspond ou si plusieurs transactions différentes prêtent à confusion, n\'émets pas le bloc et demande simplement à l\'utilisateur de préciser. '
      '3) Dans le texte avant le bloc, confirme le titre et le montant de chaque transaction supprimée. '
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
          '⚠️ Le conseiller FinBot est momentanément indisponible. Réessayez plus tard.';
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
    } catch (_) {
      _model = null;
      _chat = null;
      _initError =
          '⚠️ Impossible d\'initialiser le conseiller IA pour le moment.';
    }
  }

  List<TransactionModel> _parseActionTransactions(
    String jsonPayload,
    Set<String>? validCategoryIds,
  ) {
    final cleaned = jsonPayload
        .replaceAll(RegExp(r'^```(?:json)?\s*', multiLine: true), '')
        .replaceAll(RegExp(r'\s*```$', multiLine: true), '')
        .trim();

    final decoded = jsonDecode(cleaned);
    final List<dynamic> items = decoded is List ? decoded : [decoded];
    final now = DateTime.now();
    final results = <TransactionModel>[];

    for (final raw in items) {
      if (raw is! Map) continue;

      final typeStr = (raw['type'] ?? 'expense').toString().trim().toLowerCase();
      final type =
          typeStr == 'income' ? TransactionType.income : TransactionType.expense;

      final rawTitle = (raw['title'] ?? '').toString().trim();
      final title = rawTitle.isNotEmpty
          ? rawTitle
          : (type == TransactionType.income ? 'Revenu' : 'Dépense');

      final rawAmount = raw['amount'];
      double? amount;
      if (rawAmount is num) {
        amount = rawAmount.toDouble();
      } else if (rawAmount != null) {
        final normalized = rawAmount
            .toString()
            .replaceAll(RegExp(r'[^0-9.,]'), '')
            .replaceAll(',', '.');
        amount = double.tryParse(normalized);
      }
      if (amount == null || amount <= 0) continue;

      String categoryId = (raw['categoryId'] ?? 'autres').toString().trim();
      if (validCategoryIds != null && validCategoryIds.isNotEmpty) {
        if (!validCategoryIds.contains(categoryId)) {
          final lower = categoryId.toLowerCase();
          final matched = validCategoryIds.firstWhere(
            (id) => id.toLowerCase() == lower,
            orElse: () => 'autres',
          );
          categoryId = matched;
        }
      } else if (categoryId.isEmpty) {
        categoryId = 'autres';
      }

      DateTime txDate = now;
      final dateStr = (raw['date'] ?? '').toString().trim();
      if (dateStr.isNotEmpty) {
        final parsed = DateTime.tryParse(dateStr);
        if (parsed != null) {
          final isToday = parsed.year == now.year &&
              parsed.month == now.month &&
              parsed.day == now.day;
          txDate = isToday
              ? now
              : DateTime(parsed.year, parsed.month, parsed.day, 12, 0);
        }
      }

      final noteStr = (raw['note'] ?? '').toString().trim();

      results.add(
        TransactionModel(
          id: '',
          title: title,
          amount: amount,
          categoryId: categoryId,
          type: type,
          date: txDate,
          note: noteStr.isEmpty ? 'Ajouté via FinBot' : noteStr,
        ),
      );
    }

    return results;
  }

  List<String> _parseDeleteIds(
    String jsonPayload,
    Set<String>? validTransactionIds,
  ) {
    final cleaned = jsonPayload
        .replaceAll(RegExp(r'^```(?:json)?\s*', multiLine: true), '')
        .replaceAll(RegExp(r'\s*```$', multiLine: true), '')
        .trim();

    final decoded = jsonDecode(cleaned);
    final List<dynamic> items = decoded is List ? decoded : [decoded];
    final ids = <String>[];

    for (final raw in items) {
      String id = '';
      if (raw is String) {
        id = raw.trim();
      } else if (raw is Map && raw['id'] != null) {
        id = raw['id'].toString().trim();
      }
      if (id.isEmpty) continue;
      if (validTransactionIds != null && !validTransactionIds.contains(id)) {
        continue;
      }
      if (!ids.contains(id)) {
        ids.add(id);
      }
    }

    return ids;
  }

  Future<String> sendMessage(
    String text, {
    String? financialContext,
    Set<String>? validCategoryIds,
    Set<String>? validTransactionIds,
    Future<void> Function(List<TransactionModel> transactions)? onAddTransactions,
    Future<void> Function(List<String> transactionIds)? onDeleteTransactions,
  }) async {
    if (_chat == null) {
      final setupMsg =
          _initError ??
          '⚠️ Le conseiller IA est momentanément indisponible. Réessayez dans un instant.';
      _messages.add(ChatMessageModel(role: 'user', content: text));
      _messages.add(ChatMessageModel(role: 'assistant', content: setupMsg));
      return setupMsg;
    }

    String finalText = text;
    if (financialContext != null) {
      finalText = '$financialContext\n\nMessage de l\'utilisateur: $text';
    }

    _messages.add(ChatMessageModel(role: 'user', content: text));

    while (true) {
      try {
        final response = await _chat!
            .sendMessage(Content.text(finalText))
            .timeout(const Duration(seconds: 30));
        String reply =
            response.text ?? 'Désolé, je n\'ai pas pu générer une réponse.';

        // Action 1 : Ajout automatique de transactions
        final addRegex = RegExp(
          r'\[\[ADD_TRANSACTIONS\]\]\s*([\s\S]*?)\s*\[\[/ADD_TRANSACTIONS\]\]',
        );
        final addMatch = addRegex.firstMatch(reply);
        if (addMatch != null) {
          final payload = addMatch.group(1) ?? '';
          reply = reply.replaceAll(addRegex, '').trim();
          try {
            final txList = _parseActionTransactions(payload, validCategoryIds);
            if (txList.isNotEmpty && onAddTransactions != null) {
              await onAddTransactions(txList);
              final label = txList.length > 1
                  ? '${txList.length} transactions enregistrées'
                  : '1 transaction enregistrée';
              reply = reply.isEmpty
                  ? '✅ $label automatiquement dans ton budget.'
                  : '$reply\n\n✅ $label automatiquement dans ton budget.';
            }
          } catch (_) {
            // JSON malformé : on garde la réponse textuelle propre
          }
        }

        // Action 2 : Suppression automatique de transactions
        final delRegex = RegExp(
          r'\[\[DELETE_TRANSACTIONS\]\]\s*([\s\S]*?)\s*\[\[/DELETE_TRANSACTIONS\]\]',
        );
        final delMatch = delRegex.firstMatch(reply);
        if (delMatch != null) {
          final payload = delMatch.group(1) ?? '';
          reply = reply.replaceAll(delRegex, '').trim();
          try {
            final ids = _parseDeleteIds(payload, validTransactionIds);
            if (ids.isNotEmpty && onDeleteTransactions != null) {
              await onDeleteTransactions(ids);
              final label = ids.length > 1
                  ? '${ids.length} transactions supprimées'
                  : '1 transaction supprimée';
              reply = reply.isEmpty
                  ? '🗑️ $label de ton budget.'
                  : '$reply\n\n🗑️ $label de ton budget.';
            }
          } catch (_) {
            // JSON malformé : on garde la réponse textuelle propre
          }
        }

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
              '⚠️ Une erreur est survenue lors de l\'analyse. Veuillez réessayer.';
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
