import 'package:flutter/material.dart';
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
    'Analyse mon budget',
    'Comment réduire mes dépenses ?',
    'Comment atteindre mon objectif ?',
    'Conseils d\'épargne étudiant',
    'Comment gérer mes dettes ?',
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

    final goalLines = activeGoals
        .map((g) =>
            '  - "${g.title}": ${f.format(g.currentAmount)}/${f.format(g.targetAmount)} FCFA (${g.progressPercent.toStringAsFixed(0)}%)')
        .join('\n');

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
    if (text.trim().isEmpty || _isTyping) return;
    _inputController.clear();
    setState(() => _isTyping = true);

    final ctx = _firstMessage ? _buildFinancialContext() : null;
    _firstMessage = false;

    await _chatbot.sendMessage(text.trim(), financialContext: ctx);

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
          duration: const Duration(milliseconds: 280),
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
    return ListenableBuilder(
      listenable: widget.db,
      builder: (context, _) {
        final now = DateTime.now();
        final f = NumberFormat('#,###', 'fr_FR');
        final totalExpenses =
            widget.db.getTotalExpensesForMonth(now.year, now.month);
        final totalIncome =
            widget.db.getTotalIncomeForMonth(now.year, now.month);
        final totalSavings = widget.db.getTotalGoalSavings();
        final balance = totalIncome - totalExpenses - totalSavings;
        final budget = widget.db.currentUser?.monthlyBudget ?? 0;

        return Column(
          children: [
            // En-tête FinBot + Contexte financier injecté
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.pageMargin,
                12,
                AppTheme.pageMargin,
                8,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.ocrePillBg(context),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMd),
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: AppTheme.ocreEnergie,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'FinBot',
                              style: AppTheme.titleMd(
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                            Text(
                              'Ton conseiller budget IA',
                              style: AppTheme.bodySm(
                                color: AppTheme.textMuted(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.greenPillBg(context),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'EN LIGNE',
                          style: AppTheme.badgeSm(
                            color: AppTheme.greenPillFg(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      AppTheme.iconBoxButton(
                        context: context,
                        icon: Icons.refresh_rounded,
                        tooltip: 'Nouvelle conversation',
                        onTap: () {
                          _chatbot.clearHistory();
                          _firstMessage = true;
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Contexte financier injecté (3 mini métriques)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: AppTheme.cardDecoration(
                      context,
                      radius: AppTheme.radiusMd,
                    ),
                    child: Row(
                      children: [
                        _contextMetric(
                          context,
                          'Solde',
                          '${f.format(balance)} F',
                          balance < 0
                              ? AppTheme.rougeAlerte
                              : AppTheme.vertBourse,
                        ),
                        _verticalDivider(context),
                        _contextMetric(
                          context,
                          'Budget',
                          '${f.format(budget)} F',
                          AppTheme.textPrimary(context),
                        ),
                        _verticalDivider(context),
                        _contextMetric(
                          context,
                          'Épargne',
                          '${f.format(totalSavings)} F',
                          AppTheme.ocrePillFg(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Fil de discussion
            Expanded(
              child: messages.isEmpty
                  ? _buildWelcomeView(context)
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(
                        AppTheme.pageMargin,
                        8,
                        AppTheme.pageMargin,
                        12,
                      ),
                      itemCount: messages.length + (_isTyping ? 1 : 0),
                      itemBuilder: (ctx, i) {
                        if (_isTyping && i == messages.length) {
                          return _buildTypingIndicator(context);
                        }
                        return _buildMessageBubble(context, messages[i]);
                      },
                    ),
            ),

            // Suggestions rapides
            _buildSuggestions(context),

            // Barre de saisie collée en bas
            _buildInputBar(context),
          ],
        );
      },
    );
  }

  Widget _contextMetric(
    BuildContext context,
    String label,
    String value,
    Color valueColor,
  ) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: AppTheme.bodySm(color: AppTheme.textMuted(context)),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTheme.labelMd(color: valueColor, tabular: true),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider(BuildContext context) {
    return Container(
      width: 1,
      height: 26,
      color: AppTheme.border(context),
      margin: const EdgeInsets.symmetric(horizontal: 6),
    );
  }

  Widget _buildWelcomeView(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.pageMargin,
        12,
        AppTheme.pageMargin,
        12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.card(context),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Salut ! Je suis FinBot',
                  style: AppTheme.titleMd(color: AppTheme.textPrimary(context)),
                ),
                const SizedBox(height: 6),
                Text(
                  'Je connais déjà ton solde, ton budget et tes objectifs d\'épargne du mois. Pose-moi une question ou choisis une suggestion rapide ci-dessous.',
                  style: AppTheme.bodyMd(color: AppTheme.textMuted(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.pageMargin, vertical: 4),
        itemCount: _suggestions.length,
        itemBuilder: (ctx, i) {
          final isFirst = i == 0;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => _sendMessage(_suggestions[i]),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isFirst
                      ? AppTheme.ocrePillBg(context)
                      : AppTheme.card(context),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isFirst
                        ? AppTheme.ocreEnergie.withValues(alpha: 0.4)
                        : AppTheme.border(context),
                  ),
                ),
                child: Text(
                  _suggestions[i],
                  style: AppTheme.labelMd(
                    color: isFirst
                        ? AppTheme.ocrePillFg(context)
                        : AppTheme.textPrimary(context),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMessageBubble(BuildContext context, ChatMessageModel msg) {
    final isUser = msg.isUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.82,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: isUser ? AppTheme.vertBourse : AppTheme.card(context),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(isUser ? 16 : 4),
                  topRight: Radius.circular(isUser ? 4 : 16),
                  bottomLeft: const Radius.circular(16),
                  bottomRight: const Radius.circular(16),
                ),
                border: isUser
                    ? null
                    : Border.all(color: AppTheme.border(context)),
              ),
              child: Text(
                msg.content,
                style: AppTheme.bodyMd(
                  color: isUser
                      ? AppTheme.blancPur
                      : AppTheme.textPrimary(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.card(context),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                3,
                (i) => _DotAnimation(delay: Duration(milliseconds: i * 180)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        border: Border(
          top: BorderSide(color: AppTheme.border(context)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _inputController,
                style: AppTheme.bodyMd(color: AppTheme.textPrimary(context)),
                maxLines: 3,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppTheme.card(context),
                  hintText: 'Pose une question à FinBot...',
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                ),
                onSubmitted: _sendMessage,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: _isTyping
                    ? AppTheme.cardLow(context)
                    : AppTheme.ocreEnergie,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: IconButton(
                icon: Icon(
                  _isTyping
                      ? Icons.hourglass_top_rounded
                      : Icons.send_rounded,
                  color: _isTyping
                      ? AppTheme.textMuted(context)
                      : AppTheme.encreExpresso,
                  size: 20,
                ),
                onPressed: _isTyping
                    ? null
                    : () => _sendMessage(_inputController.text),
              ),
            ),
          ],
        ),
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
      duration: const Duration(milliseconds: 550),
    );
    _anim = Tween<double>(begin: 0, end: -5).animate(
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
        padding: EdgeInsets.only(right: 5, bottom: _anim.value.abs()),
        child: Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            color: AppTheme.vertBourse,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
