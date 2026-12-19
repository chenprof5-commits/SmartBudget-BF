import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../models/goal_model.dart';
import 'add_goal_screen.dart';

class GoalsScreen extends StatefulWidget {
  final DatabaseService db;
  const GoalsScreen({super.key, required this.db});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  String _filter = 'all'; // all | active | completed

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.db,
      builder: (context, _) {
        final goals = widget.db.goals;
        final activeGoals = goals.where((g) => !g.isCompleted).toList();
        final completedGoals = goals.where((g) => g.isCompleted).toList();
        final f = NumberFormat('#,###', 'fr_FR');

        final displayedGoals = _filter == 'active'
            ? activeGoals
            : _filter == 'completed'
                ? completedGoals
                : goals;

        if (goals.isEmpty) {
          return _buildEmptyState(context);
        }

        final totalSaved = goals.fold(0.0, (s, g) => s + g.currentAmount);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.pageMargin,
            AppTheme.pageMargin,
            AppTheme.pageMargin,
            96,
          ),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    'Objectifs d\'épargne',
                    style: AppTheme.headlineLg(
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  Text(
                    '${goals.length} objectif${goals.length > 1 ? 's' : ''}',
                    style: AppTheme.bodySm(
                      color: AppTheme.textMuted(context),
                      tabular: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Carte Hero Vert Bourse — Épargne totale
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.heroCardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Épargne totale mise de côté',
                      style: AppTheme.labelMd(
                        color: AppTheme.blancPur.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${f.format(totalSaved)} FCFA',
                        style: AppTheme.displayLg(color: AppTheme.blancPur),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      completedGoals.isNotEmpty
                          ? 'Bravo ! Tu as déjà atteint ${completedGoals.length} objectif${completedGoals.length > 1 ? 's' : ''}.'
                          : 'Chaque petit versement te rapproche de tes projets.',
                      style: AppTheme.bodySm(
                        color: AppTheme.blancPur.withValues(alpha: 0.88),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _heroPill(
                          '${activeGoals.length} en cours',
                          Icons.timelapse_rounded,
                        ),
                        _heroPill(
                          '${completedGoals.length} atteint${completedGoals.length > 1 ? 's' : ''}',
                          Icons.check_circle_outline_rounded,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Pills de filtres
              Row(
                children: [
                  _buildFilterPill('Tout', 'all'),
                  const SizedBox(width: 8),
                  _buildFilterPill('En cours', 'active'),
                  const SizedBox(width: 8),
                  _buildFilterPill('Atteints', 'completed'),
                ],
              ),
              const SizedBox(height: 14),

              if (displayedGoals.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.cardDecoration(context),
                  child: Text(
                    'Aucun objectif dans cette catégorie.',
                    style: AppTheme.bodyMd(color: AppTheme.textMuted(context)),
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ...displayedGoals.map(
                  (g) => _GoalCard(
                    goal: g,
                    db: widget.db,
                    f: f,
                    completed: g.isCompleted,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _heroPill(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.vertProfond,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.blancPur),
          const SizedBox(width: 5),
          Text(
            text,
            style: AppTheme.labelMd(color: AppTheme.blancPur, tabular: true),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPill(String label, String key) {
    final selected = _filter == key;
    return GestureDetector(
      onTap: () => setState(() => _filter = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.vertBourse : AppTheme.card(context),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppTheme.vertBourse : AppTheme.border(context),
          ),
        ),
        child: Text(
          label,
          style: AppTheme.labelMd(
            color: selected ? AppTheme.blancPur : AppTheme.textMuted(context),
          ),
        ),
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
              width: 76,
              height: 76,
              decoration: AppTheme.cardDecoration(
                context,
                radius: AppTheme.radiusXl,
              ),
              child: const Icon(
                Icons.savings_outlined,
                size: 36,
                color: AppTheme.vertBourse,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Aucun objectif d\'épargne',
              style: AppTheme.headlineMd(color: AppTheme.textPrimary(context)),
            ),
            const SizedBox(height: 6),
            Text(
              'Fixe-toi un projet concret (ordinateur, téléphone, frais scolaires...) et suis ton avancée pas à pas.',
              style: AppTheme.bodyMd(color: AppTheme.textMuted(context)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => AddGoalScreen(db: widget.db)),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Créer un objectif'),
            ),
          ],
        ),
      ),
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
    final pct = goal.progressPercent.clamp(0.0, 100.0);
    final isOverdue = goal.isOverdue;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(AppTheme.cardPadding),
      decoration: AppTheme.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: completed
                      ? AppTheme.greenPillBg(context)
                      : AppTheme.ocrePillBg(context),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(
                  completed ? Icons.check_circle_rounded : Icons.savings_outlined,
                  color: completed
                      ? AppTheme.greenPillFg(context)
                      : AppTheme.ocrePillFg(context),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: AppTheme.titleMd(
                          color: AppTheme.textPrimary(context)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      completed
                          ? 'Objectif atteint'
                          : isOverdue
                              ? 'Échéance dépassée (${DateFormat('dd MMM yyyy', 'fr_FR').format(goal.deadline)})'
                              : 'Échéance : ${DateFormat('dd MMM yyyy', 'fr_FR').format(goal.deadline)}',
                      style: AppTheme.bodySm(
                        color: isOverdue && !completed
                            ? AppTheme.rougeAlerte
                            : AppTheme.textMuted(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: completed
                      ? AppTheme.greenPillBg(context)
                      : AppTheme.ocrePillBg(context),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  completed ? 'Atteint' : '${pct.toStringAsFixed(0)} %',
                  style: AppTheme.labelMd(
                    color: completed
                        ? AppTheme.greenPillFg(context)
                        : AppTheme.ocrePillFg(context),
                    tabular: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Barre de progression
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: pct / 100,
              minHeight: 8,
              backgroundColor: AppTheme.cardLow(context),
              valueColor: AlwaysStoppedAnimation<Color>(
                isOverdue && !completed
                    ? AppTheme.rougeAlerte
                    : AppTheme.vertBourse,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Montants
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${f.format(goal.currentAmount)} FCFA',
                style: AppTheme.titleMd(
                  color: AppTheme.vertBourse,
                  tabular: true,
                ),
              ),
              Text(
                'sur ${f.format(goal.targetAmount)} FCFA',
                style: AppTheme.bodySm(
                  color: AppTheme.textMuted(context),
                  tabular: true,
                ),
              ),
            ],
          ),

          if (!completed) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    onTap: () => _addAmount(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.greenPillBg(context),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            size: 18,
                            color: AppTheme.greenPillFg(context),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Ajouter une épargne',
                            style: AppTheme.labelLg(
                              color: AppTheme.greenPillFg(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                AppTheme.iconBoxButton(
                  context: context,
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'Supprimer',
                  iconColor: AppTheme.rougeAlerte,
                  onTap: () => _confirmDelete(context),
                ),
              ],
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
        title: Text(
          'Ajouter à l\'épargne',
          style: AppTheme.titleMd(color: AppTheme.textPrimary(context)),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Combien as-tu mis de côté pour « ${goal.title} » ?',
              style: AppTheme.bodyMd(color: AppTheme.textMuted(context)),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: AppTheme.headlineMd(color: AppTheme.textPrimary(context)),
              decoration: InputDecoration(
                hintText: '0',
                suffixText: 'FCFA',
                suffixStyle:
                    AppTheme.labelMd(color: AppTheme.textMuted(context)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Annuler',
              style: AppTheme.labelLg(color: AppTheme.textMuted(context)),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final v = double.tryParse(
                  ctrl.text.replaceAll(',', '.').replaceAll(' ', ''));
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (result != null) {
      await db.addAmountToGoal(goal.id, result);
      if (context.mounted) {
        final newPct = (goal.currentAmount + result) / goal.targetAmount * 100;
        AppTheme.showSnackBar(
          context,
          newPct >= 100
              ? 'Bravo ! Objectif « ${goal.title} » atteint !'
              : '${f.format(result)} FCFA ajoutés à ton épargne',
        );
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Supprimer l\'objectif ?',
          style: AppTheme.titleMd(color: AppTheme.textPrimary(context)),
        ),
        content: Text(
          'Supprimer définitivement « ${goal.title} » ?',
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
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.rougeAlerte,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm == true) await db.deleteGoal(goal.id);
  }
}
