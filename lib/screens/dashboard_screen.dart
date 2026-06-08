import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../models/category_model.dart';
import '../models/loan_model.dart';
import 'add_loan_screen.dart';

class DashboardScreen extends StatelessWidget {
  final DatabaseService db;

  const DashboardScreen({super.key, required this.db});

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
        final monthlyHistory = db.getMonthlyExpensesHistory(6);

        // FIX #1 : AlwaysScrollableScrollPhysics pour garantir le scroll
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting
              Text(
                'Bonjour, ${db.currentUser?.name ?? 'Étudiant'} 👋',
                style: GoogleFonts.outfit(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(now),
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 20),

              // Budget Overview Card
              _buildBudgetCard(
                  f, budget, totalExpenses, balance, remaining, usagePercent),
              const SizedBox(height: 14),

              // Weekly expenses chart
              _buildWeeklyChart(context, f),
              const SizedBox(height: 16),

              // Summary Row
              Row(
                children: [
                  Expanded(
                    child: _buildMiniCard(
                      'Revenus',
                      '${f.format(totalIncome)} F',
                      Icons.trending_up,
                      AppTheme.income,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMiniCard(
                      'Dépenses',
                      '${f.format(totalExpenses)} F',
                      Icons.trending_down,
                      AppTheme.expense,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ── Section Prêts & Dettes (NEW) ──
              _buildLoansSection(context, f),
              const SizedBox(height: 24),

              // Pie Chart
              if (catExpenses.isNotEmpty) ...[
                Text(
                  'Répartition des dépenses',
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                _buildPieChart(catExpenses, totalExpenses, f),
                const SizedBox(height: 24),
              ],

              // Bar Chart
              Text(
                'Évolution mensuelle',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              _buildBarChart(monthlyHistory, f),

              // Alert banner
              if (db.isOverBudgetThreshold()) ...[
                const SizedBox(height: 20),
                _buildAlertBanner(usagePercent),
              ],
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  // ── Loans Section ──────────────────────────────────────────────────────────

  Widget _buildLoansSection(BuildContext context, NumberFormat f) {
    final activeLoans = db.getActiveLoans();
    final totalLent = db.getTotalLentOut();
    final totalBorrowed = db.getTotalBorrowed();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Prêts & Dettes',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            GestureDetector(
              onTap: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddLoanScreen(db: db),
                  ),
                );
                if (result == true && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Enregistré ✓',
                          style: GoogleFonts.outfit()),
                      backgroundColor: AppTheme.primaryTeal,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: AppTheme.primaryTeal.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.add, color: AppTheme.primaryTeal, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      'Ajouter',
                      style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: AppTheme.primaryTeal,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Summary cards
        Row(
          children: [
            Expanded(
              child: _buildLoanSummaryCard(
                'J\'ai prêté',
                totalLent,
                AppTheme.warning,
                Icons.call_made,
                f,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildLoanSummaryCard(
                'J\'ai emprunté',
                totalBorrowed,
                AppTheme.accent,
                Icons.call_received,
                f,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Balance diagram
        _buildLoansBalanceDiagram(totalLent, totalBorrowed, f),

        // Active loans list
        if (activeLoans.isNotEmpty) ...[
          const SizedBox(height: 12),
          ...activeLoans.map((loan) => _buildLoanTile(context, loan, f)),
        ] else ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: AppTheme.glassDecoration,
            child: Row(
              children: [
                Icon(Icons.handshake_outlined,
                    color: AppTheme.textMuted.withValues(alpha: 0.5), size: 20),
                const SizedBox(width: 10),
                Text(
                  'Aucun prêt ou emprunt en cours',
                  style: GoogleFonts.outfit(
                      fontSize: 13, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLoanSummaryCard(
      String label, double amount, Color color, IconData icon, NumberFormat f) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.glassDecoration,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: GoogleFonts.outfit(
                        fontSize: 11, color: AppTheme.textMuted)),
                const SizedBox(height: 2),
                Text(
                  '${f.format(amount)} F',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoanTile(
      BuildContext context, LoanModel loan, NumberFormat f) {
    final isGiven = loan.type == LoanType.given;
    final color = isGiven ? AppTheme.warning : AppTheme.accent;
    final icon = isGiven ? Icons.call_made : Icons.call_received;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: AppTheme.glassDecoration,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loan.personName,
                  style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.white),
                ),
                Text(
                  '${isGiven ? 'Prêté le' : 'Emprunté le'} ${DateFormat('dd MMM yyyy', 'fr_FR').format(loan.date)}',
                  style: GoogleFonts.outfit(
                      fontSize: 11, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${f.format(loan.amount)} F',
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(width: 8),
          // Mark as repaid button
          Tooltip(
            message: 'Marquer comme remboursé',
            child: GestureDetector(
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: AppTheme.bgCard,
                    title: Text('Remboursement',
                        style: GoogleFonts.outfit(color: Colors.white)),
                    content: Text(
                      isGiven
                          ? '${loan.personName} vous a remboursé ${f.format(loan.amount)} F ?'
                          : 'Vous avez remboursé ${f.format(loan.amount)} F à ${loan.personName} ?',
                      style: GoogleFonts.outfit(
                          color: AppTheme.textSecondary),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text('Annuler',
                            style: GoogleFonts.outfit(
                                color: AppTheme.textMuted)),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text('Confirmer',
                            style: GoogleFonts.outfit(
                                color: AppTheme.primaryTeal,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await db.markLoanRepaid(loan.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Remboursement enregistré ✓',
                            style: GoogleFonts.outfit()),
                        backgroundColor: AppTheme.income,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                }
              },
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.income.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.check, color: AppTheme.income, size: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Weekly Chart ──────────────────────────────────────────────────────────

  Widget _buildWeeklyChart(BuildContext context, NumberFormat f) {
    final now = DateTime.now();
    final weeks = db.getWeeklyExpensesForMonth(now.year, now.month);
    final total = weeks.fold(0.0, (a, b) => a + b);
    final avg = total / 4;
    final maxVal = weeks.reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.glassDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Dépenses hebdomadaires',
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Moy: ${f.format(avg)} F',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: AppTheme.primaryTeal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(4, (i) {
              final val = weeks[i];
              final pct = maxVal == 0 ? 0.0 : (val / maxVal).clamp(0.0, 1.0);
              final isAboveAvg = val > avg && avg > 0;
              final barColor = isAboveAvg ? AppTheme.expense : AppTheme.income;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    children: [
                      Text(
                        val > 0 ? f.format(val) : '—',
                        style: GoogleFonts.outfit(
                          fontSize: 9,
                          color: AppTheme.textMuted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOut,
                        height: 70 * pct + 4,
                        decoration: BoxDecoration(
                          color: barColor.withValues(alpha: 0.85),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'S${i + 1}',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(width: 8, height: 8,
                  decoration: const BoxDecoration(color: AppTheme.income, shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Text('Sous la moyenne', style: GoogleFonts.outfit(fontSize: 10, color: AppTheme.textMuted)),
              const SizedBox(width: 12),
              Container(width: 8, height: 8,
                  decoration: const BoxDecoration(color: AppTheme.expense, shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Text('Au-dessus de la moyenne', style: GoogleFonts.outfit(fontSize: 10, color: AppTheme.textMuted)),
            ],
          ),
        ],
      ),
    );
  }

  // ── Loans Balance Diagram ──────────────────────────────────────────────────

  Widget _buildLoansBalanceDiagram(double lent, double borrowed, NumberFormat f) {
    final total = lent + borrowed;

    if (total == 0) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.bgCardLight.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.pie_chart_outline, color: AppTheme.textMuted, size: 18),
            const SizedBox(width: 8),
            Text('Aucun prêt pour le diagramme',
                style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.textMuted)),
          ],
        ),
      );
    }

    final lentPct = (lent / total * 100);
    final borrowedPct = (borrowed / total * 100);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.bgCardLight.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        children: [
          Text('Répartition des prêts',
              style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white)),
          const SizedBox(height: 10),
          SizedBox(
            height: 120,
            child: PieChart(
              PieChartData(
                sectionsSpace: 3,
                centerSpaceRadius: 28,
                sections: [
                  if (lent > 0)
                    PieChartSectionData(
                      value: lent,
                      color: AppTheme.warning,
                      radius: 32,
                      title: '${lentPct.toStringAsFixed(0)}%',
                      titleStyle: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white),
                    ),
                  if (borrowed > 0)
                    PieChartSectionData(
                      value: borrowed,
                      color: AppTheme.accent,
                      radius: 32,
                      title: '${borrowedPct.toStringAsFixed(0)}%',
                      titleStyle: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 10, height: 10,
                  decoration: BoxDecoration(
                      color: AppTheme.warning,
                      borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 4),
              Text('Prêté: ${f.format(lent)} F',
                  style: GoogleFonts.outfit(
                      fontSize: 11, color: AppTheme.textSecondary)),
              const SizedBox(width: 14),
              Container(width: 10, height: 10,
                  decoration: BoxDecoration(
                      color: AppTheme.accent,
                      borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 4),
              Text('Emprunté: ${f.format(borrowed)} F',
                  style: GoogleFonts.outfit(
                      fontSize: 11, color: AppTheme.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }

  // ── Existing widgets ───────────────────────────────────────────────────────

  Widget _buildBudgetCard(
    NumberFormat f,
    double budget,
    double expenses,
    double balance,
    double remaining,
    double usagePercent,
  ) {
    final isOver = balance < 0;
    final isOverBudget = remaining < 0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isOver
              ? [const Color(0xFFB71C1C), const Color(0xFF7F0000)]
              : [AppTheme.primaryTeal, const Color(0xFF00695C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isOver ? AppTheme.danger : AppTheme.primaryTeal)
                .withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Solde du mois',
                style: GoogleFonts.outfit(fontSize: 14, color: Colors.white70),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  DateFormat('MMM yyyy', 'fr_FR').format(DateTime.now()),
                  style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: Colors.white,
                      fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${f.format(balance)} FCFA',
            style: GoogleFonts.outfit(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: Colors.white),
          ),
          Text(
            isOver
                ? 'Solde négatif ce mois'
                : isOverBudget
                    ? 'Budget dépassé de ${f.format(-remaining)} FCFA'
                    : '${f.format(remaining)} FCFA restants sur budget',
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: (isOver || isOverBudget)
                  ? const Color(0xFFFFCDD2)
                  : Colors.white60,
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (usagePercent / 100).clamp(0, 1),
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(
                usagePercent > 90
                    ? AppTheme.danger
                    : usagePercent > 70
                        ? AppTheme.warning
                        : Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Budget : ${f.format(budget)} FCFA',
                style: GoogleFonts.outfit(fontSize: 11, color: Colors.white60),
              ),
              Text(
                '${usagePercent.toStringAsFixed(0)}% utilisé',
                style: GoogleFonts.outfit(fontSize: 12, color: Colors.white60),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.glassDecoration,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: GoogleFonts.outfit(
                        fontSize: 12, color: AppTheme.textMuted)),
                const SizedBox(height: 2),
                Text(value,
                    style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: color),
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPieChart(
      Map<String, double> catExpenses, double total, NumberFormat f) {
    final entries = catExpenses.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.glassDecoration,
      child: Column(
        children: [
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 40,
                sections: entries.map((e) {
                  final cat = CategoryModel.getCategoryById(
                    e.key,
                    db.customCategories,
                  );
                  final pct = (e.value / total * 100);
                  return PieChartSectionData(
                    value: e.value,
                    color: cat.color,
                    radius: 50,
                    title: '${pct.toStringAsFixed(0)}%',
                    titleStyle: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: entries.map((e) {
              final cat = CategoryModel.getCategoryById(
                e.key,
                db.customCategories,
              );
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                        color: cat.color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 4),
                  Text('${cat.name}: ${f.format(e.value)} F',
                      style: GoogleFonts.outfit(
                          fontSize: 11, color: AppTheme.textSecondary)),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(List<double> history, NumberFormat f) {
    final now = DateTime.now();
    final maxVal =
        history.isEmpty ? 1.0 : history.reduce((a, b) => a > b ? a : b);
    final maxY = maxVal == 0 ? 10000.0 : maxVal * 1.3;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.glassDecoration,
      height: 220,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          barGroups: List.generate(history.length, (i) {
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: history[i],
                  width: 20,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(6)),
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryTeal, AppTheme.accent],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                ),
              ],
            );
          }),
          titlesData: FlTitlesData(
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, meta) {
                  final idx = val.toInt();
                  if (idx < 0 || idx >= history.length) return const SizedBox();
                  final month = DateTime(
                      now.year, now.month - (history.length - 1 - idx));
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      DateFormat('MMM', 'fr_FR').format(month),
                      style: GoogleFonts.outfit(
                          fontSize: 11, color: AppTheme.textMuted),
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 50,
                getTitlesWidget: (val, meta) {
                  if (val == 0) return const SizedBox();
                  return Text(f.format(val),
                      style: GoogleFonts.outfit(
                          fontSize: 10, color: AppTheme.textMuted));
                },
              ),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (val) =>
                FlLine(color: AppTheme.bgCardLight, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }

  Widget _buildAlertBanner(double percent) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.danger.withValues(alpha: 0.2),
            AppTheme.warning.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: AppTheme.warning, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Attention !',
                    style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.warning)),
                Text(
                  'Vous avez utilisé ${percent.toStringAsFixed(0)}% de votre budget mensuel.',
                  style: GoogleFonts.outfit(
                      fontSize: 13, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
