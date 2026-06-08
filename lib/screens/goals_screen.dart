import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../models/goal_model.dart';
import 'add_goal_screen.dart';

class GoalsScreen extends StatelessWidget {
  final DatabaseService db;
  const GoalsScreen({super.key, required this.db});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: db,
      builder: (context, _) {
        final goals = db.goals;
        final activeGoals = goals.where((g) => !g.isCompleted).toList();
        final completedGoals = goals.where((g) => g.isCompleted).toList();
        final f = NumberFormat('#,###', 'fr_FR');

        return goals.isEmpty
            ? _buildEmptyState(context)
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats header
                    if (activeGoals.isNotEmpty) ...[
                      _buildStatsHeader(activeGoals, f),
                      const SizedBox(height: 20),
                    ],

                    // Active goals
                    if (activeGoals.isNotEmpty) ...[
                      Text(
                        'Objectifs en cours',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...activeGoals.map(
                        (g) => _GoalCard(goal: g, db: db, f: f),
                      ),
                    ],

                    // Completed goals
                    if (completedGoals.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text(
                        'Objectifs atteints ✅',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.income,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...completedGoals.map(
                        (g) => _GoalCard(goal: g, db: db, f: f, completed: true),
                      ),
                    ],

                    // Add goal button
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () => _openAddGoal(context),
                        icon: const Icon(Icons.add, color: Colors.white),
                        label: Text(
                          'Nouvel objectif',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryTeal,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              );
      },
    );
  }

  Widget _buildStatsHeader(List<GoalModel> active, NumberFormat f) {
    final totalTarget = active.fold(0.0, (s, g) => s + g.targetAmount);
    final totalSaved = active.fold(0.0, (s, g) => s + g.currentAmount);
    final overallPct = totalTarget > 0 ? (totalSaved / totalTarget * 100).clamp(0, 100) : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A3040), Color(0xFF0D2137)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primaryTeal.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.track_changes, color: AppTheme.primaryTeal, size: 20),
              const SizedBox(width: 8),
              Text(
                '${active.length} objectif${active.length > 1 ? 's' : ''} actif${active.length > 1 ? 's' : ''}',
                style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${f.format(totalSaved)} FCFA',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          Text(
            'épargnés sur ${f.format(totalTarget)} FCFA au total',
            style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: overallPct / 100,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryTeal),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${overallPct.toStringAsFixed(0)}% de progression globale',
            style: GoogleFonts.outfit(fontSize: 11, color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.bgCardLight,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(Icons.flag_outlined,
                  size: 40, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 20),
            Text(
              'Aucun objectif',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Fixez-vous un objectif d\'épargne\net suivez votre progression !',
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: () => _openAddGoal(context),
              icon: const Icon(Icons.add),
              label: Text('Créer un objectif', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryTeal,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAddGoal(BuildContext context) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddGoalScreen(db: db)),
    );
  }
}

class _GoalCard extends StatelessWidget {
  final GoalModel goal;
  final DatabaseService db;
  final NumberFormat f;
  final bool completed;

  const _GoalCard({
    required this.goal,
    required this.db,
    required this.f,
    this.completed = false,
  });

  @override
  Widget build(BuildContext context) {
    final pct = goal.progressPercent;
    final daysLeft = goal.deadline.difference(DateTime.now()).inDays;
    final isOverdue = goal.isOverdue;

    Color progressColor = AppTheme.primaryTeal;
    if (pct >= 100) progressColor = AppTheme.income;
    else if (isOverdue) progressColor = AppTheme.danger;
    else if (pct >= 70) progressColor = AppTheme.income;
    else if (pct >= 40) progressColor = AppTheme.warning;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: completed
              ? AppTheme.income.withValues(alpha: 0.3)
              : Colors.white.withValues(alpha: 0.07),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: (completed ? AppTheme.income : AppTheme.primaryTeal)
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  completed ? Icons.check_circle : Icons.flag,
                  color: completed ? AppTheme.income : AppTheme.primaryTeal,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    if (!completed)
                      Text(
                        isOverdue
                            ? '⚠️ Délai dépassé'
                            : daysLeft == 0
                                ? '⏰ Aujourd\'hui !'
                                : '📅 ${daysLeft}j restants — ${DateFormat('dd/MM/yy').format(goal.deadline)}',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          color: isOverdue
                              ? AppTheme.danger
                              : AppTheme.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              // Delete button
              if (!completed)
                GestureDetector(
                  onTap: () => _confirmDelete(context),
                  child: const Icon(Icons.delete_outline,
                      color: AppTheme.textMuted, size: 18),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Amounts
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${f.format(goal.currentAmount)} FCFA',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: progressColor,
                ),
              ),
              Text(
                '/ ${f.format(goal.targetAmount)} FCFA',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct / 100,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${pct.toStringAsFixed(0)}% accompli',
                style: GoogleFonts.outfit(fontSize: 11, color: AppTheme.textMuted),
              ),
              if (!completed)
                Text(
                  'Reste: ${f.format(goal.remaining)} FCFA',
                  style: GoogleFonts.outfit(fontSize: 11, color: AppTheme.textMuted),
                ),
            ],
          ),

          // Add amount button
          if (!completed) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _addAmount(context),
                icon: const Icon(Icons.add, size: 16, color: AppTheme.primaryTeal),
                label: Text(
                  'Ajouter une épargne',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: AppTheme.primaryTeal,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppTheme.primaryTeal.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _addAmount(BuildContext context) async {
    final ctrl = TextEditingController();
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Ajouter à l\'épargne',
            style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Combien avez-vous mis de côté pour\n"${goal.title}" ?',
              style: GoogleFonts.outfit(color: AppTheme.textSecondary, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: GoogleFonts.outfit(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                hintText: '0',
                hintStyle: GoogleFonts.outfit(color: AppTheme.textMuted, fontSize: 20),
                suffixText: 'FCFA',
                suffixStyle: GoogleFonts.outfit(color: AppTheme.textMuted),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Annuler', style: GoogleFonts.outfit(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryTeal),
            child: Text('Confirmer', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (result != null) {
      await db.addAmountToGoal(goal.id, result);
      if (context.mounted) {
        final newPct = (goal.currentAmount + result) / goal.targetAmount * 100;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newPct >= 100 ? '🎉 Objectif atteint !' : '✓ ${f.format(result)} FCFA ajoutés',
              style: GoogleFonts.outfit(),
            ),
            backgroundColor: newPct >= 100 ? AppTheme.income : AppTheme.primaryTeal,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        title: Text('Supprimer', style: GoogleFonts.outfit(color: Colors.white)),
        content: Text('Supprimer l\'objectif "${goal.title}" ?',
            style: GoogleFonts.outfit(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Annuler', style: GoogleFonts.outfit(color: AppTheme.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Supprimer', style: GoogleFonts.outfit(color: AppTheme.danger)),
          ),
        ],
      ),
    );
    if (confirm == true) await db.deleteGoal(goal.id);
  }
}
