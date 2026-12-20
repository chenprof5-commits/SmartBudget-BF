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
  final FocusNode _inputFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  bool _contextDirty = true;
  String _lastContextSignature = '';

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
    final totalSavings = db.getTotalGoalSavings();
    final balance = income - expenses - totalSavings;
    final budget = db.currentUser?.monthlyBudget ?? 0;
    final budgetRemaining = budget - expenses;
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

    final availableCategories = db.allCategories
        .map((c) => '  - ${c.id}: ${c.name}')
        .join('\n');

    final recentTxLines = db.transactions.take(25).map((t) {
      final cat = CategoryModel.getCategoryById(t.categoryId, db.customCategories);
      final typeLabel = t.type.name == 'income' ? 'revenu' : 'dépense';
      return '  - [${t.id}] ${DateFormat('yyyy-MM-dd').format(t.date)} | $typeLabel | ${t.title} | ${f.format(t.amount)} FCFA | ${cat.name}';
    }).join('\n');

    return '''[CONTEXTE FINANCIER DE L'UTILISATEUR - ${DateFormat('MMMM yyyy', 'fr_FR').format(now)}]
Date du jour: ${DateFormat('yyyy-MM-dd').format(now)}
Nom: ${db.currentUser?.name ?? 'Utilisateur'}
Solde disponible réel (revenus - dépenses - épargne): ${f.format(balance)} FCFA
Revenus ce mois: ${f.format(income)} FCFA
Dépenses ce mois: ${f.format(expenses)} FCFA (${usagePct.toStringAsFixed(0)}% du plafond budgétaire)
Épargne totale (objectifs): ${f.format(totalSavings)} FCFA
Plafond budgétaire mensuel fixé: ${f.format(budget)} FCFA (marge restante sur ce plafond: ${f.format(budgetRemaining)} FCFA)
Argent prêté non remboursé: ${f.format(db.getTotalLentOut())} FCFA
Dettes non remboursées: ${f.format(db.getTotalBorrowed())} FCFA
Catégories disponibles (utilise exactement l'id avant les deux-points):
$availableCategories
${recentTxLines.isNotEmpty ? 'Transactions récentes (format [id] date | type | titre | montant | catégorie):\n$recentTxLines' : ''}
${catLines.isNotEmpty ? 'Dépenses par catégorie:\n$catLines' : ''}
${goalLines.isNotEmpty ? 'Objectifs d\'épargne en cours:\n$goalLines' : ''}''';
  }

  String _computeContextSignature() {
    final txs = widget.db.transactions;
    final topId = txs.isNotEmpty ? txs.first.id : '';
    final sum = txs.fold<double>(0, (acc, t) => acc + t.amount);
    return '${txs.length}:$topId:$sum:${widget.db.getTotalGoalSavings()}';
  }

  void _dismissKeyboard() {
    _inputFocusNode.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _isTyping) return;
    _dismissKeyboard();
    _inputController.clear();
    setState(() => _isTyping = true);

    final currentSig = _computeContextSignature();
    final ctx =
        (_contextDirty || _lastContextSignature != currentSig)
            ? _buildFinancialContext()
            : null;
    _contextDirty = false;
    _lastContextSignature = currentSig;
    final validCategoryIds = widget.db.allCategories.map((c) => c.id).toSet();
    final validTransactionIds = widget.db.transactions.map((t) => t.id).toSet();

    await _chatbot.sendMessage(
      text.trim(),
      financialContext: ctx,
      validCategoryIds: validCategoryIds,
      validTransactionIds: validTransactionIds,
      onAddTransactions: (transactions) async {
        for (final tx in transactions) {
          await widget.db.addTransaction(tx);
        }
        _contextDirty = true;
      },
      onDeleteTransactions: (ids) async {
        for (final id in ids) {
          await widget.db.deleteTransaction(id);
        }
        _contextDirty = true;
      },
    );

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
    _inputFocusNode.dispose();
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

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _dismissKeyboard,
          child: Column(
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
                          _dismissKeyboard();
                          _chatbot.clearHistory();
                          _contextDirty = true;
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
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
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
        ),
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
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                  'Je connais ton solde, ton budget et tes objectifs du mois. Pose-moi une question ou cite-moi tes dépenses du jour (ex. « 1 500 F de riz gras et 1 000 F de carburant ») pour que je les enregistre automatiquement.',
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
              child: isUser
                  ? Text(
                      msg.content,
                      style: AppTheme.bodyMd(color: AppTheme.blancPur),
                    )
                  : _buildFormattedText(
                      msg.content,
                      AppTheme.bodyMd(color: AppTheme.textPrimary(context)),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormattedText(String raw, TextStyle baseStyle) {
    final cleaned = raw.replaceAllMapped(
      RegExp(r'^\s*\*\s+', multiLine: true),
      (_) => '• ',
    );
    final spans = <TextSpan>[];
    final boldRegex = RegExp(r'\*\*(.+?)\*\*');
    int lastEnd = 0;
    for (final match in boldRegex.allMatches(cleaned)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: cleaned.substring(lastEnd, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: baseStyle.copyWith(fontWeight: FontWeight.w700),
        ),
      );
      lastEnd = match.end;
    }
    if (lastEnd < cleaned.length) {
      spans.add(TextSpan(text: cleaned.substring(lastEnd)));
    }
    return Text.rich(TextSpan(style: baseStyle, children: spans));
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
                focusNode: _inputFocusNode,
                style: AppTheme.bodyMd(color: AppTheme.textPrimary(context)),
                maxLines: 3,
                minLines: 1,
                textInputAction: TextInputAction.send,
                textCapitalization: TextCapitalization.sentences,
                onTapOutside: (_) => _dismissKeyboard(),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppTheme.card(context),
                  hintText: 'Ex : 1500 F riz gras, 1000 F carburant...',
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
      builder: (_, _) => Padding(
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
