import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../models/goal_model.dart';

class AddGoalScreen extends StatefulWidget {
  final DatabaseService db;
  const AddGoalScreen({super.key, required this.db});

  @override
  State<AddGoalScreen> createState() => _AddGoalScreenState();
}

class _AddGoalScreenState extends State<AddGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _targetController = TextEditingController();
  final _initialController = TextEditingController(text: '0');
  DateTime _deadline = DateTime.now().add(const Duration(days: 90));
  int _selectedPresetIndex = 0;

  static const List<({IconData icon, String label})> _presets = [
    (icon: Icons.laptop_mac_rounded, label: 'Matériel'),
    (icon: Icons.smartphone_rounded, label: 'Téléphone'),
    (icon: Icons.school_rounded, label: 'Études'),
    (icon: Icons.two_wheeler_rounded, label: 'Mobilité'),
    (icon: Icons.savings_outlined, label: 'Réserve'),
    (icon: Icons.flag_outlined, label: 'Projet'),
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _initialController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (date != null) setState(() => _deadline = date);
  }

  double? _monthlyEstimate() {
    final target = double.tryParse(
        _targetController.text.replaceAll(',', '.').replaceAll(' ', ''));
    final initial = double.tryParse(
            _initialController.text.replaceAll(',', '.').replaceAll(' ', '')) ??
        0;
    if (target == null || target <= 0) return null;
    final remaining = (target - initial).clamp(0.0, target);
    final days = _deadline.difference(DateTime.now()).inDays.clamp(1, 3650);
    final months = (days / 30).clamp(1.0, 120.0);
    return remaining / months;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final target = double.tryParse(
        _targetController.text.replaceAll(',', '.').replaceAll(' ', ''));
    final initial = double.tryParse(
            _initialController.text.replaceAll(',', '.').replaceAll(' ', '')) ??
        0;
    if (target == null || target <= 0) return;

    await widget.db.addGoal(
      GoalModel(
        id: '',
        title: _titleController.text.trim(),
        targetAmount: target,
        currentAmount: initial.clamp(0, target),
        deadline: _deadline,
      ),
    );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final f = NumberFormat('#,###', 'fr_FR');
    final estimate = _monthlyEstimate();

    return Scaffold(
      backgroundColor: AppTheme.surface(context),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.surface(context),
            border: Border(
              bottom: BorderSide(color: AppTheme.border(context)),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.pageMargin, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppTheme.iconBoxButton(
                    context: context,
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Retour',
                    onTap: () => Navigator.pop(context),
                  ),
                  Text(
                    'Nouvel objectif',
                    style: AppTheme.headlineMd(
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pageMargin,
          AppTheme.pageMargin,
          AppTheme.pageMargin,
          32,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Carte Montant cible
              Container(
                padding: const EdgeInsets.all(AppTheme.cardPadding),
                decoration: AppTheme.cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Montant cible',
                      style: AppTheme.labelMd(
                        color: AppTheme.textMuted(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _targetController,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            style: AppTheme.displayLgMobile(
                              color: AppTheme.textPrimary(context),
                            ),
                            decoration: InputDecoration(
                              hintText: '50 000',
                              hintStyle: AppTheme.displayLgMobile(
                                color: AppTheme.textMuted(context)
                                    .withValues(alpha: 0.45),
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Montant cible requis';
                              }
                              final n = double.tryParse(
                                  v.replaceAll(',', '.').replaceAll(' ', ''));
                              if (n == null || n <= 0) {
                                return 'Montant invalide';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.cardLow(context),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusSm),
                          ),
                          child: Text(
                            'FCFA',
                            style: AppTheme.labelMd(
                              color: AppTheme.textMuted(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Icône de l'objectif (Grille 3 colonnes)
              Text(
                'Icône de l\'objectif',
                style: AppTheme.labelMd(color: AppTheme.textPrimary(context)),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.32,
                ),
                itemCount: _presets.length,
                itemBuilder: (context, idx) {
                  final preset = _presets[idx];
                  final selected = _selectedPresetIndex == idx;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedPresetIndex = idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.greenPillBg(context)
                            : AppTheme.card(context),
                        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                        border: Border.all(
                          color: selected
                              ? AppTheme.vertBourse
                              : AppTheme.border(context),
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            preset.icon,
                            size: 22,
                            color: selected
                                ? AppTheme.greenPillFg(context)
                                : AppTheme.textMuted(context),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            preset.label,
                            style: AppTheme.labelMd(
                              color: selected
                                  ? AppTheme.greenPillFg(context)
                                  : AppTheme.textPrimary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // Détails : Nom, Date limite, Versement initial
              Container(
                padding: const EdgeInsets.all(AppTheme.cardPadding),
                decoration: AppTheme.cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nom de l\'objectif',
                      style: AppTheme.labelMd(
                          color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _titleController,
                      textCapitalization: TextCapitalization.sentences,
                      style:
                          AppTheme.bodyMd(color: AppTheme.textPrimary(context)),
                      decoration: const InputDecoration(
                        hintText: 'Ex. : Ordinateur portable, Téléphone...',
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Nom requis' : null,
                    ),
                    const SizedBox(height: 14),

                    Text(
                      'Date limite',
                      style: AppTheme.labelMd(
                          color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      onTap: _pickDeadline,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppTheme.surface(context),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMd),
                          border: Border.all(color: AppTheme.border(context)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.event_outlined,
                                color: AppTheme.vertBourse, size: 18),
                            const SizedBox(width: 10),
                            Text(
                              DateFormat('dd MMMM yyyy', 'fr_FR')
                                  .format(_deadline),
                              style: AppTheme.bodyMd(
                                color: AppTheme.textPrimary(context),
                                tabular: true,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.greenPillBg(context),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'dans ${_deadline.difference(DateTime.now()).inDays} j',
                                style: AppTheme.badgeSm(
                                  color: AppTheme.greenPillFg(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Text(
                      'Versement initial (optionnel)',
                      style: AppTheme.labelMd(
                          color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _initialController,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      style: AppTheme.bodyMd(
                        color: AppTheme.textPrimary(context),
                        tabular: true,
                      ),
                      decoration: InputDecoration(
                        hintText: '0',
                        suffixText: 'FCFA',
                        suffixStyle: AppTheme.labelMd(
                            color: AppTheme.textMuted(context)),
                      ),
                    ),
                  ],
                ),
              ),

              // Estimation mensuelle (Pastel Vert — Stitch)
              if (estimate != null && estimate > 0) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.greenPillBg(context),
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    border: Border.all(
                      color: AppTheme.vertBourse.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.tips_and_updates_outlined,
                        size: 20,
                        color: AppTheme.greenPillFg(context),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Estimation : environ ${f.format(estimate.ceil())} FCFA / mois pour atteindre ton objectif à temps.',
                          style: AppTheme.bodySm(
                            color: AppTheme.greenPillFg(context),
                            tabular: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Bouton Créer
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.savings_outlined),
                  label: Text(
                    'Créer l\'objectif',
                    style: AppTheme.labelLg(color: AppTheme.blancPur),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
