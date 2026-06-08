import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/chatbot_service.dart';
import '../services/database_service.dart';
import '../models/chat_message_model.dart';
import '../models/category_model.dart';

class ChatbotScreen extends StatefulWidget {
  final DatabaseService db;
  const ChatbotScreen({super.key, required this.db});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final ChatbotService _chatbot = ChatbotService();
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  bool _firstMessage = true;

  final List<String> _suggestions = [
    '📊 Analyse mon budget',
    '💡 Comment réduire mes dépenses ?',
    '🎯 Comment atteindre mon objectif ?',
    '💰 Conseils d\'épargne',
    '📈 Comment investir au Burkina ?',
    '🤝 Comment gérer mes dettes ?',
  ];

  String _buildFinancialContext() {
    final now = DateTime.now();
    final f = NumberFormat('#,###', 'fr_FR');
    final db = widget.db;
    final expenses = db.getTotalExpensesForMonth(now.year, now.month);
    final income = db.getTotalIncomeForMonth(now.year, now.month);
    final budget = db.currentUser?.monthlyBudget ?? 0;
    final remaining = budget - expenses;
    final usagePct = db.getBudgetUsagePercent();
    final activeGoals = db.getActiveGoals();

    final catExpenses = db.getExpensesByCategory(now.year, now.month);
    final catLines = catExpenses.entries.map((e) {
      final cat = db.allCategories.firstWhere(
        (c) => c.id == e.key,
        orElse: () => CategoryModel.defaultCategories.last,
      );
      return '  - ${cat.name}: ${f.format(e.value)} FCFA';
    }).join('\n');

    final goalLines = activeGoals.map((g) =>
      '  - "${g.title}": ${f.format(g.currentAmount)}/${f.format(g.targetAmount)} FCFA (${g.progressPercent.toStringAsFixed(0)}%)'
    ).join('\n');

    return '''[CONTEXTE FINANCIER DE L'UTILISATEUR - ${DateFormat('MMMM yyyy', 'fr_FR').format(now)}]
Nom: ${db.currentUser?.name ?? 'Utilisateur'}
Budget mensuel: ${f.format(budget)} FCFA
Dépenses ce mois: ${f.format(expenses)} FCFA (${usagePct.toStringAsFixed(0)}% du budget)
Revenus ce mois: ${f.format(income)} FCFA
Solde restant sur budget: ${f.format(remaining)} FCFA
Argent prêté non remboursé: ${f.format(db.getTotalLentOut())} FCFA
Dettes non remboursées: ${f.format(db.getTotalBorrowed())} FCFA
${catLines.isNotEmpty ? 'Dépenses par catégorie:\n$catLines' : ''}
${goalLines.isNotEmpty ? 'Objectifs d\'épargne en cours:\n$goalLines' : ''}''';
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;
    _inputController.clear();
    setState(() => _isTyping = true);

    final context = _firstMessage ? _buildFinancialContext() : null;
    _firstMessage = false;

    await _chatbot.sendMessage(text, financialContext: context);

    if (mounted) {
      setState(() => _isTyping = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final messages = _chatbot.messages;
    return Column(
      children: [
        // Header info
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1A3040), Color(0xFF0D2137)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppTheme.primaryTeal.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: AppTheme.accentGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.psychology, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'FinBot — Conseiller Financier IA',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Propulsé par Gemini AI • Contexte personnalisé',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, color: AppTheme.textMuted, size: 18),
                tooltip: 'Nouvelle conversation',
                onPressed: () {
                  _chatbot.clearHistory();
                  _firstMessage = true;
                  setState(() {});
                },
              ),
            ],
          ),
        ),

        // Messages
        Expanded(
          child: messages.isEmpty
              ? _buildWelcomeView()
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  itemCount: messages.length + (_isTyping ? 1 : 0),
                  itemBuilder: (ctx, i) {
                    if (_isTyping && i == messages.length) {
                      return _buildTypingIndicator();
                    }
                    return _buildMessageBubble(messages[i]);
                  },
                ),
        ),

        // Suggestions rapides (si conversation vide)
        if (messages.isEmpty) _buildSuggestions(),

        // Input
        _buildInputBar(),
      ],
    );
  }

  Widget _buildWelcomeView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 20),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: AppTheme.accentGradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryTeal.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.psychology, color: Colors.white, size: 40),
          ),
          const SizedBox(height: 20),
          Text(
            'Bonjour ! Je suis FinBot 👋',
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Votre conseiller financier personnel.\nJe connais déjà votre situation financière — posez-moi une question !',
            style: GoogleFonts.outfit(
              fontSize: 14,
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions() {
    return Container(
      height: 44,
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _suggestions.length,
        itemBuilder: (ctx, i) {
          return GestureDetector(
            onTap: () => _sendMessage(_suggestions[i].replaceAll(RegExp(r'^[\p{Emoji}]\s*', unicode: true), '')),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.bgCardLight,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppTheme.primaryTeal.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                _suggestions[i],
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessageModel msg) {
    final isUser = msg.isUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                gradient: AppTheme.accentGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.psychology, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isUser
                    ? AppTheme.primaryTeal
                    : AppTheme.bgCard,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 18),
                ),
                border: isUser
                    ? null
                    : Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                msg.content,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: Colors.white,
                  height: 1.45,
                ),
              ),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: AppTheme.bgCardLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.person, color: AppTheme.textMuted, size: 16),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              gradient: AppTheme.accentGradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.psychology, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                return _DotAnimation(delay: Duration(milliseconds: i * 200));
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _inputController,
              style: GoogleFonts.outfit(color: Colors.white, fontSize: 14),
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Posez une question à FinBot...',
                hintStyle: GoogleFonts.outfit(
                  color: AppTheme.textMuted,
                  fontSize: 14,
                ),
                filled: true,
                fillColor: AppTheme.bgCardLight,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (v) => _sendMessage(v),
            ),
          ),
          const SizedBox(width: 10),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: _isTyping
                  ? const LinearGradient(
                      colors: [AppTheme.bgCardLight, AppTheme.bgCardLight])
                  : AppTheme.accentGradient,
              borderRadius: BorderRadius.circular(14),
              boxShadow: _isTyping
                  ? []
                  : [
                      BoxShadow(
                        color: AppTheme.primaryTeal.withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: IconButton(
              icon: Icon(
                _isTyping ? Icons.hourglass_empty : Icons.send_rounded,
                color: Colors.white,
                size: 20,
              ),
              onPressed: _isTyping
                  ? null
                  : () => _sendMessage(_inputController.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _DotAnimation extends StatefulWidget {
  final Duration delay;
  const _DotAnimation({required this.delay});

  @override
  State<_DotAnimation> createState() => _DotAnimationState();
}

class _DotAnimationState extends State<_DotAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _anim = Tween<double>(begin: 0, end: -6).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    Future.delayed(widget.delay, () {
      if (mounted) _ctrl.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Padding(
        padding: EdgeInsets.only(right: 4, bottom: _anim.value.abs()),
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: AppTheme.primaryTeal,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
