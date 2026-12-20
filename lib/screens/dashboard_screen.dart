import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../models/category_model.dart';
import '../models/loan_model.dart';
import '../models/transaction_model.dart';
import 'add_loan_screen.dart';
import 'edit_transaction_screen.dart';

class DashboardScreen extends StatelessWidget {
  final DatabaseService db;
  final ValueChanged<int>? onNavigateTab;

  const DashboardScreen({
    super.key,
    required this.db,
    this.onNavigateTab,
  });

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  String _firstName(String? fullName) {
    if (fullName == null || fullName.trim().isEmpty) return 'Étudiant';
    return fullName.trim().split(RegExp(r'\s+')).first;
  }

  String _buildCoachTip(
    NumberFormat f,
    double remaining,
    double usagePercent,
    Map<String, double> catExpenses,
  ) {
    if (remaining < 0) {
      return 'Tu as dépassé ton budget de ${f.format(-remaining)} FCFA. Demande à FinBot un plan pour rééquilibrer ta fin de mois.';
    }
    if (catExpenses.isNotEmpty) {
      final topEntry =
          catExpenses.entries.reduce((a, b) => a.value >= b.value ? a : b);
      final topCat =
          CategoryModel.getCategoryById(topEntry.key, db.customCategories);
      return 'Ton poste principal ce mois-ci est ${topCat.name} (${f.format(topEntry.value)} FCFA). Pense à mettre de côté une petite part dès que possible.';
    }
    if (usagePercent >= 80) {
      return 'Tu approches de ton seuil d\'alerte (${usagePercent.toStringAsFixed(0)} %). Priorise tes dépenses essentielles jusqu\'à la fin du mois.';
    }
    return 'Ton rythme est sain ! C\'est le bon moment pour alimenter un objectif d\'épargne ou consulter FinBot.';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: db,
      builder: (context, _) {
        final now = DateTime.now();
        final f = NumberFormat('#,###', 'fr_FR');
        final totalExpenses = db.getTotalExpensesForMonth(now.year, now.month);
        final totalIncome = db.getTotalIncomeForMonth(now.year, now.month);
        final totalSavings = db.getTotalGoalSavings();
        final balance = totalIncome - totalExpenses - totalSavings;
        final budget = db.currentUser?.monthlyBudget ?? 0;
        final remaining = budget - totalExpenses - totalSavings;
        final usagePercent = db.getBudgetUsagePercent();
        final catExpenses = db.getExpensesByCategory(now.year, now.month);
        final rawMonthlyHistory = db.getMonthlyExpensesHistory(6);
        final monthlyHistory = List<MapEntry<String, double>>.generate(
          rawMonthlyHistory.length,
          (i) {
            final monthDate = DateTime(
              now.year,
              now.month - (rawMonthlyHistory.length - 1 - i),
            );
            final label = _capitalize(
              DateFormat('MMM', 'fr_FR').format(monthDate).replaceAll('.', ''),
            );
            return MapEntry(label, rawMonthlyHistory[i]);
          },
        );
        final recentTx = db.transactions.take(4).toList();

        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppTheme.pageMargin,
            AppTheme.pageMargin,
            AppTheme.pageMargin,
            96,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date & Salutation (Stitch)
              Text(
                _capitalize(DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(now)),
                style: AppTheme.bodySm(color: AppTheme.textMuted(context)),
              ),
              const SizedBox(height: 2),
              Text(
                'Salut ${_firstName(db.currentUser?.name)}',
                style: AppTheme.headlineLg(color: AppTheme.textPrimary(context)),
              ),
              const SizedBox(height: 16),

              // Carte Hero Vert Bourse — Solde du mois
              _buildHeroCard(
                context,
                f,
                budget,
                balance,
                remaining,
                usagePercent,
              ),
              const SizedBox(height: 14),

              // Revenus / Dépenses (2 colonnes)
              Row(
                children: [
                  Expanded(
                    child: _buildSummaryMiniCard(
                      context: context,
                      label: 'Revenus',
                      value: '${f.format(totalIncome)} F',
                      icon: Icons.arrow_downward_rounded,
                      pillBg: AppTheme.greenPillBg(context),
                      pillFg: AppTheme.greenPillFg(context),
                      valueColor: AppTheme.vertBourse,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildSummaryMiniCard(
                      context: context,
                      label: 'Dépenses',
                      value: '${f.format(totalExpenses)} F',
                      icon: Icons.arrow_upward_rounded,
                      pillBg: AppTheme.redPillBg(context),
                      pillFg: AppTheme.redPillFg(context),
                      valueColor: AppTheme.rougeAlerte,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Dépenses hebdomadaires
              _buildWeeklyChart(context, f),
              const SizedBox(height: 14),

              // Conseil FinBot (Pastel Ocre)
              _buildFinBotTipCard(
                context,
                _buildCoachTip(f, remaining, usagePercent, catExpenses),
              ),
              const SizedBox(height: 20),

              // Prêts & Dettes
              _buildLoansSection(context, f),
              const SizedBox(height: 20),

              // Dernières transactions
              _buildRecentTransactionsSection(context, recentTx, f),
              const SizedBox(height: 20),

              // Répartition des dépenses (Pie Chart)
              if (catExpenses.isNotEmpty) ...[
                Text(
                  'Répartition des dépenses',
                  style: AppTheme.headlineMd(
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 12),
                _buildPieChart(context, catExpenses, totalExpenses, f),
                const SizedBox(height: 20),
              ],

              // Évolution sur 6 mois (Bar Chart)
              Text(
                'Évolution mensuelle',
                style: AppTheme.headlineMd(
                  color: AppTheme.textPrimary(context),
                ),
              ),
              const SizedBox(height: 12),
              _buildBarChart(context, monthlyHistory, f),

              // Alerte dépassement si seuil franchi
              if (db.isOverBudgetThreshold()) ...[
                const SizedBox(height: 16),
                _buildAlertBanner(context, usagePercent),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeroCard(
    BuildContext context,
    NumberFormat f,
    double budget,
    double balance,
    double remaining,
    double usagePercent,
  ) {
    final isNegative = balance < 0;
    final isOverBudget = remaining < 0;
    final monthLabel =
        _capitalize(DateFormat('MMMM yyyy', 'fr_FR').format(DateTime.now()));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.heroCardDecoration(isAlert: isNegative),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Solde du mois',
                style: AppTheme.labelMd(
                  color: AppTheme.blancPur.withValues(alpha: 0.85),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isNegative
                      ? Colors.black.withValues(alpha: 0.2)
                      : AppTheme.vertProfond,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  monthLabel,
                  style: AppTheme.badgeSm(color: AppTheme.blancPur),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${f.format(balance)} FCFA',
              style: AppTheme.displayLg(color: AppTheme.blancPur),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isNegative
                ? 'Solde négatif ce mois-ci. Prends un moment pour ajuster tes dépenses.'
                : isOverBudget
                    ? 'Budget dépassé de ${f.format(-remaining)} FCFA.'
                    : 'Il te reste ${f.format(remaining)} FCFA sur ton budget du mois.',
            style: AppTheme.bodySm(
              color: AppTheme.blancPur.withValues(alpha: 0.88),
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: (usagePercent / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: isNegative
                  ? Colors.black.withValues(alpha: 0.22)
                  : AppTheme.vertProfond,
              valueColor: AlwaysStoppedAnimation<Color>(
                isNegative ? AppTheme.blancPur : AppTheme.ocreEnergie,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Budget : ${f.format(budget)} FCFA',
                style: AppTheme.bodySm(
                  color: AppTheme.blancPur.withValues(alpha: 0.85),
                  tabular: true,
                ),
              ),
              Text(
                '${usagePercent.toStringAsFixed(0)} % utilisé',
                style: AppTheme.labelMd(
                  color: AppTheme.blancPur,
                  tabular: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryMiniCard({
    required BuildContext context,
    required String label,
    required String value,
    required IconData icon,
    required Color pillBg,
    required Color pillFg,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(context),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: pillBg,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Icon(icon, color: pillFg, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTheme.bodySm(color: AppTheme.textMuted(context)),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTheme.titleMd(color: valueColor, tabular: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart(BuildContext context, NumberFormat f) {
    final now = DateTime.now();
    final weeks = db.getWeeklyExpensesForMonth(now.year, now.month);
    final total = weeks.fold(0.0, (a, b) => a + b);
    final avg = total / 4;
    final maxVal = weeks.reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(AppTheme.cardPadding),
      decoration: AppTheme.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Dépenses hebdomadaires',
                  style:
                      AppTheme.titleMd(color: AppTheme.textPrimary(context)),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.greenPillBg(context),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Moy : ${f.format(avg)} F',
                  style: AppTheme.labelMd(
                    color: AppTheme.greenPillFg(context),
                    tabular: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(4, (i) {
              final val = weeks[i];
              final pct = maxVal == 0 ? 0.0 : (val / maxVal).clamp(0.0, 1.0);
              final isAboveAvg = val > avg && avg > 0;
              final barColor =
                  isAboveAvg ? AppTheme.rougeAlerte : AppTheme.vertBourse;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Column(
                    children: [
                      Text(
                        val > 0 ? f.format(val) : '—',
                        style: AppTheme.bodySm(
                          color: AppTheme.textMuted(context),
                          tabular: true,
                        ).copyWith(fontSize: 10),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 82,
                        alignment: Alignment.bottomCenter,
                        decoration: BoxDecoration(
                          color: AppTheme.cardLow(context),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOut,
                          width: double.infinity,
                          height: val > 0 ? (78 * pct + 6).clamp(6, 82) : 4,
                          decoration: BoxDecoration(
                            color: val > 0
                                ? barColor
                                : AppTheme.border(context),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'S${i + 1}',
                        style: AppTheme.labelMd(
                          color: AppTheme.textMuted(context),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _legendDot(context, AppTheme.vertBourse, 'Sous la moyenne'),
              const SizedBox(width: 16),
              _legendDot(context, AppTheme.rougeAlerte, 'Au-dessus'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(BuildContext context, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTheme.bodySm(color: AppTheme.textMuted(context)),
        ),
      ],
    );
  }

  Widget _buildFinBotTipCard(BuildContext context, String tip) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      onTap: () => onNavigateTab?.call(5),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.cardPadding),
        decoration: BoxDecoration(
          color: AppTheme.ocrePillBg(context),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: AppTheme.ocreEnergie.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.ocreEnergie,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: AppTheme.encreExpresso,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Conseil FinBot',
                        style: AppTheme.labelLg(
                          color: AppTheme.ocrePillFg(context),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppTheme.ocrePillFg(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tip,
                    style: AppTheme.bodySm(
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoansSection(BuildContext context, NumberFormat f) {
    final activeLoans = db.getActiveLoans();
    final totalLent = db.getTotalLentOut();
    final totalBorrowed = db.getTotalBorrowed();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Prêts & Dettes',
              style: AppTheme.headlineMd(color: AppTheme.textPrimary(context)),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => AddLoanScreen(db: db)),
                );
                if (result == true && context.mounted) {
                  AppTheme.showSnackBar(context, 'Opération enregistrée');
                }
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.greenPillBg(context),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      size: 16,
                      color: AppTheme.greenPillFg(context),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Ajouter',
                      style: AppTheme.labelMd(
                        color: AppTheme.greenPillFg(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: _buildSummaryMiniCard(
                context: context,
                label: 'J\'ai prêté',
                value: '${f.format(totalLent)} F',
                icon: Icons.north_east_rounded,
                pillBg: AppTheme.ocrePillBg(context),
                pillFg: AppTheme.ocrePillFg(context),
                valueColor: AppTheme.ocrePillFg(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildSummaryMiniCard(
                context: context,
                label: 'J\'ai emprunté',
                value: '${f.format(totalBorrowed)} F',
                icon: Icons.south_west_rounded,
                pillBg: AppTheme.greenPillBg(context),
                pillFg: AppTheme.greenPillFg(context),
                valueColor: AppTheme.vertBourse,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (activeLoans.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: AppTheme.cardDecoration(context),
            child: Row(
              children: [
                Icon(
                  Icons.handshake_outlined,
                  color: AppTheme.textMuted(context),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Text(
                  'Aucun prêt ou emprunt en cours',
                  style: AppTheme.bodyMd(color: AppTheme.textMuted(context)),
                ),
              ],
            ),
          )
        else
          ...activeLoans.map((loan) => _buildLoanTile(context, loan, f)),
      ],
    );
  }

  Widget _buildLoanTile(
    BuildContext context,
    LoanModel loan,
    NumberFormat f,
  ) {
    final isGiven = loan.type == LoanType.given;
    final pillBg = isGiven
        ? AppTheme.ocrePillBg(context)
        : AppTheme.greenPillBg(context);
    final pillFg = isGiven
        ? AppTheme.ocrePillFg(context)
        : AppTheme.greenPillFg(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(context),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: pillBg,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Icon(
              isGiven ? Icons.north_east_rounded : Icons.south_west_rounded,
              color: pillFg,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loan.personName,
                  style: AppTheme.labelLg(color: AppTheme.textPrimary(context)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${isGiven ? 'Prêté le' : 'Emprunté le'} ${DateFormat('dd MMM yyyy', 'fr_FR').format(loan.date)}',
                  style: AppTheme.bodySm(color: AppTheme.textMuted(context)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${f.format(loan.amount)} F',
            style: AppTheme.labelLg(color: pillFg, tabular: true),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Marquer comme remboursé',
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _confirmRepaid(context, loan, f),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppTheme.greenPillBg(context),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.check_rounded,
                  color: AppTheme.greenPillFg(context),
                  size: 18,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRepaid(
    BuildContext context,
    LoanModel loan,
    NumberFormat f,
  ) async {
    final isGiven = loan.type == LoanType.given;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Confirmer le remboursement',
          style: AppTheme.titleMd(color: AppTheme.textPrimary(context)),
        ),
        content: Text(
          isGiven
              ? '${loan.personName} t\'a remboursé ${f.format(loan.amount)} FCFA ?'
              : 'Tu as remboursé ${f.format(loan.amount)} FCFA à ${loan.personName} ?',
          style: AppTheme.bodyMd(color: AppTheme.textMuted(context)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Annuler',
              style: AppTheme.labelLg(color: AppTheme.textMuted(context)),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await db.markLoanRepaid(loan.id);
      if (context.mounted) {
        AppTheme.showSnackBar(context, 'Remboursement enregistré');
      }
    }
  }

  Widget _buildRecentTransactionsSection(
    BuildContext context,
    List<TransactionModel> recentTx,
    NumberFormat f,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Dernières transactions',
              style: AppTheme.headlineMd(color: AppTheme.textPrimary(context)),
            ),
            if (onNavigateTab != null)
              GestureDetector(
                onTap: () => onNavigateTab!(1),
                child: Text(
                  'Tout voir',
                  style: AppTheme.labelLg(color: AppTheme.vertBourse),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (recentTx.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.cardDecoration(context),
            child: Text(
              'Aucune transaction enregistrée pour le moment. Appuie sur + pour commencer.',
              style: AppTheme.bodyMd(color: AppTheme.textMuted(context)),
            ),
          )
        else
          ...recentTx.map((t) {
            final cat =
                CategoryModel.getCategoryById(t.categoryId, db.customCategories);
            final isExpense = t.type == TransactionType.expense;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        EditTransactionScreen(db: db, transaction: t),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: AppTheme.cardDecoration(context),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: cat.color.withValues(alpha: 0.14),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMd),
                        ),
                        child: Icon(cat.icon, color: cat.color, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.title,
                              style: AppTheme.labelLg(
                                color: AppTheme.textPrimary(context),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${cat.name} • ${DateFormat('dd MMM', 'fr_FR').format(t.date)}',
                              style: AppTheme.bodySm(
                                color: AppTheme.textMuted(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${isExpense ? "-" : "+"}${f.format(t.amount)} F',
                        style: AppTheme.labelLg(
                          color: isExpense
                              ? AppTheme.rougeAlerte
                              : AppTheme.vertBourse,
                          tabular: true,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(
                                'Supprimer cette transaction ?',
                                style: AppTheme.titleMd(
                                  color: AppTheme.textPrimary(context),
                                ),
                              ),
                              content: Text(
                                '« ${t.title} » sera retirée et ton solde du mois sera mis à jour.',
                                style: AppTheme.bodyMd(
                                  color: AppTheme.textMuted(context),
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: Text(
                                    'Annuler',
                                    style: AppTheme.labelLg(
                                      color: AppTheme.textMuted(context),
                                    ),
                                  ),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.rougeAlerte,
                                  ),
                                  child: const Text('Supprimer'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await db.deleteTransaction(t.id);
                          }
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppTheme.rougeAlerte,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildPieChart(
    BuildContext context,
    Map<String, double> catExpenses,
    double total,
    NumberFormat f,
  ) {
    final entries = catExpenses.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      padding: const EdgeInsets.all(AppTheme.cardPadding),
      decoration: AppTheme.cardDecoration(context),
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                sectionsSpace: 3,
                centerSpaceRadius: 42,
                sections: entries.map((e) {
                  final cat = CategoryModel.getCategoryById(
                    e.key,
                    db.customCategories,
                  );
                  final pct = total > 0 ? (e.value / total * 100) : 0.0;
                  return PieChartSectionData(
                    value: e.value,
                    color: cat.color,
                    radius: 42,
                    title: pct >= 10 ? '${pct.toStringAsFixed(0)}%' : '',
                    titleStyle: AppTheme.badgeSm(color: AppTheme.blancPur),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ...entries.take(5).map((e) {
            final cat =
                CategoryModel.getCategoryById(e.key, db.customCategories);
            final pct = total > 0 ? (e.value / total * 100) : 0.0;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: cat.color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cat.name,
                      style:
                          AppTheme.bodyMd(color: AppTheme.textPrimary(context)),
                    ),
                  ),
                  Text(
                    '${f.format(e.value)} F',
                    style: AppTheme.labelMd(
                      color: AppTheme.textPrimary(context),
                      tabular: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 38,
                    child: Text(
                      '${pct.toStringAsFixed(0)}%',
                      textAlign: TextAlign.right,
                      style: AppTheme.bodySm(
                        color: AppTheme.textMuted(context),
                        tabular: true,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildBarChart(
    BuildContext context,
    List<MapEntry<String, double>> history,
    NumberFormat f,
  ) {
    final maxVal = history.fold(0.0, (m, e) => e.value > m ? e.value : m);

    return Container(
      padding: const EdgeInsets.all(AppTheme.cardPadding),
      decoration: AppTheme.cardDecoration(context),
      child: SizedBox(
        height: 190,
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: maxVal == 0 ? 10000 : maxVal * 1.2,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => FlLine(
                color: AppTheme.border(context),
                strokeWidth: 1,
              ),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              leftTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final idx = value.toInt();
                    if (idx < 0 || idx >= history.length) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        history[idx].key,
                        style: AppTheme.bodySm(
                          color: AppTheme.textMuted(context),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            barGroups: List.generate(history.length, (i) {
              final isLast = i == history.length - 1;
              return BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: history[i].value,
                    width: 20,
                    color: isLast ? AppTheme.vertBourse : AppTheme.ocreEnergie,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildAlertBanner(BuildContext context, double usagePercent) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.redPillBg(context),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.rougeAlerte.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppTheme.rougeAlerte,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Alerte budget : ${usagePercent.toStringAsFixed(0)} % de ton budget mensuel déjà consommé.',
              style: AppTheme.bodySm(color: AppTheme.redPillFg(context)),
            ),
          ),
        ],
      ),
    );
  }
}
