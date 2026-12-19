import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';
import '../models/category_model.dart';

class ProfileScreen extends StatefulWidget {
  final DatabaseService db;
  final AuthService authService;
  final VoidCallback onLogout;

  const ProfileScreen({
    super.key,
    required this.db,
    required this.authService,
    required this.onLogout,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _budgetController = TextEditingController();
  final _thresholdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = widget.db.currentUser;
    if (user != null) {
      _budgetController.text = user.monthlyBudget.toStringAsFixed(0);
      _thresholdController.text = user.alertThreshold.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _budgetController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  String _initials(String? name) {
    if (name == null || name.trim().isEmpty) return '?';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Future<void> _saveBudget() async {
    final budget = double.tryParse(
      _budgetController.text.replaceAll(' ', '').replaceAll(',', '.'),
    );
    final threshold = double.tryParse(
      _thresholdController.text.replaceAll(' ', '').replaceAll(',', '.'),
    );
    if (budget != null && budget > 0) {
      await widget.db.updateBudget(budget);
    }
    if (threshold != null && threshold > 0 && threshold <= 100) {
      await widget.db.updateAlertThreshold(threshold);
    }
    if (widget.db.currentUser != null) {
      await widget.authService.updateUser(widget.db.currentUser!);
    }
    if (mounted) {
      AppTheme.showSnackBar(context, 'Paramètres enregistrés');
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return ListenableBuilder(
      listenable: widget.db,
      builder: (context, _) {
        final user = widget.db.currentUser;
        final f = NumberFormat('#,###', 'fr_FR');
        final now = DateTime.now();
        final totalExpenses =
            widget.db.getTotalExpensesForMonth(now.year, now.month);
        final totalIncome =
            widget.db.getTotalIncomeForMonth(now.year, now.month);
        final txCount = widget.db.transactions.length;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.pageMargin,
            AppTheme.pageMargin,
            AppTheme.pageMargin,
            96,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Paramètres du compte',
                style:
                    AppTheme.headlineLg(color: AppTheme.textPrimary(context)),
              ),
              const SizedBox(height: 4),
              Text(
                'Gère ton budget, tes préférences et tes catégories.',
                style: AppTheme.bodySm(color: AppTheme.textMuted(context)),
              ),
              const SizedBox(height: 16),

              // Carte Identité
              Container(
                padding: const EdgeInsets.all(AppTheme.cardPadding),
                decoration: AppTheme.cardDecoration(context),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppTheme.vertBourse,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: Center(
                        child: Text(
                          _initials(user?.name),
                          style: AppTheme.headlineMd(color: AppTheme.blancPur),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? 'Étudiant',
                            style: AppTheme.titleMd(
                              color: AppTheme.textPrimary(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.email ?? '',
                            style: AppTheme.bodySm(
                              color: AppTheme.textMuted(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.greenPillBg(context),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'ÉTUDIANT',
                              style: AppTheme.badgeSm(
                                color: AppTheme.greenPillFg(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3 statistiques
              Row(
                children: [
                  _buildStatCard(
                    context,
                    'Transactions',
                    '$txCount',
                    Icons.receipt_long_outlined,
                    AppTheme.vertBourse,
                  ),
                  const SizedBox(width: 8),
                  _buildStatCard(
                    context,
                    'Dépensé',
                    '${f.format(totalExpenses)} F',
                    Icons.arrow_upward_rounded,
                    AppTheme.rougeAlerte,
                  ),
                  const SizedBox(width: 8),
                  _buildStatCard(
                    context,
                    'Revenus',
                    '${f.format(totalIncome)} F',
                    Icons.arrow_downward_rounded,
                    AppTheme.vertBourse,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Paramètres du budget
              Container(
                padding: const EdgeInsets.all(AppTheme.cardPadding),
                decoration: AppTheme.cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.greenPillBg(context),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusMd),
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            color: AppTheme.greenPillFg(context),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Paramètres du budget',
                          style: AppTheme.titleMd(
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Budget mensuel (FCFA)',
                      style: AppTheme.labelMd(
                          color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _budgetController,
                      keyboardType: TextInputType.number,
                      style: AppTheme.bodyMd(
                        color: AppTheme.textPrimary(context),
                        tabular: true,
                      ),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.payments_outlined,
                            color: AppTheme.vertBourse, size: 20),
                        suffixText: 'FCFA',
                        suffixStyle: AppTheme.labelMd(
                            color: AppTheme.textMuted(context)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Seuil d\'alerte (%)',
                      style: AppTheme.labelMd(
                          color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _thresholdController,
                      keyboardType: TextInputType.number,
                      style: AppTheme.bodyMd(
                        color: AppTheme.textPrimary(context),
                        tabular: true,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Ex. : 80',
                        prefixIcon: const Icon(
                            Icons.notifications_active_outlined,
                            color: AppTheme.ocreEnergie,
                            size: 20),
                        suffixText: '%',
                        suffixStyle: AppTheme.labelMd(
                            color: AppTheme.textMuted(context)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _saveBudget,
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: const Text('Sauvegarder'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Préférences (Mode sombre & Mode hors ligne)
              Container(
                padding: const EdgeInsets.all(AppTheme.cardPadding),
                decoration: AppTheme.cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Préférences',
                      style: AppTheme.titleMd(
                          color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.dark_mode_outlined,
                          size: 20,
                          color: AppTheme.textMuted(context),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Mode sombre',
                                style: AppTheme.labelLg(
                                    color: AppTheme.textPrimary(context)),
                              ),
                              Text(
                                'Thème expresso pour la nuit',
                                style: AppTheme.bodySm(
                                    color: AppTheme.textMuted(context)),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: themeProvider.isDarkMode,
                          activeTrackColor: AppTheme.vertBourse,
                          onChanged: (v) => themeProvider.toggleDarkMode(v),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(),
                    ),
                    Row(
                      children: [
                        Icon(
                          Icons.cloud_done_outlined,
                          size: 20,
                          color: AppTheme.textMuted(context),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Mode hors ligne',
                                style: AppTheme.labelLg(
                                    color: AppTheme.textPrimary(context)),
                              ),
                              Text(
                                'Synchronisation automatique Firebase',
                                style: AppTheme.bodySm(
                                    color: AppTheme.textMuted(context)),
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
                            'ACTIF',
                            style: AppTheme.badgeSm(
                                color: AppTheme.greenPillFg(context)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Catégories personnalisées
              _buildCategoriesSection(context),
              const SizedBox(height: 16),

              // Déconnexion
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _confirmLogout,
                  icon: const Icon(Icons.logout_rounded,
                      color: AppTheme.rougeAlerte, size: 18),
                  label: Text(
                    'Se déconnecter',
                    style: AppTheme.labelLg(color: AppTheme.rougeAlerte),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppTheme.card(context),
                    side: const BorderSide(color: AppTheme.rougeAlerte),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Center(
                child: Text(
                  'SmartBudget BF v1.0.0 • Burkina Faso',
                  style: AppTheme.bodySm(color: AppTheme.textMuted(context)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: AppTheme.cardDecoration(context),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              style: AppTheme.labelLg(
                color: AppTheme.textPrimary(context),
                tabular: true,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTheme.bodySm(color: AppTheme.textMuted(context))
                  .copyWith(fontSize: 11),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesSection(BuildContext context) {
    final categories = widget.db.customCategories;

    return Container(
      padding: const EdgeInsets.all(AppTheme.cardPadding),
      decoration: AppTheme.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.ocrePillBg(context),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(
                  Icons.category_outlined,
                  color: AppTheme.ocrePillFg(context),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Catégories personnalisées',
                  style: AppTheme.titleMd(color: AppTheme.textPrimary(context)),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: _showAddCategoryDialog,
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
                            color: AppTheme.greenPillFg(context)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (categories.isEmpty)
            Text(
              'Aucune catégorie personnalisée pour le moment.',
              style: AppTheme.bodySm(color: AppTheme.textMuted(context)),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories
                  .map(
                    (cat) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppTheme.surface(context),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppTheme.border(context)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(cat.icon, size: 15, color: cat.color),
                          const SizedBox(width: 6),
                          Text(
                            cat.name,
                            style: AppTheme.labelMd(
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => widget.db.deleteCategory(cat.id),
                            child: Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: AppTheme.textMuted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Se déconnecter ?',
          style: AppTheme.titleMd(color: AppTheme.textPrimary(context)),
        ),
        content: Text(
          'Veux-tu te déconnecter de ton compte SmartBudget BF ?',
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
            child: const Text('Déconnexion'),
          ),
        ],
      ),
    );
    if (confirm == true) widget.onLogout();
  }

  Future<void> _showAddCategoryDialog() async {
    final nameController = TextEditingController();
    IconData selectedIcon = CategoryModel.availableIcons.first;
    Color selectedColor = CategoryModel.availableColors.first;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return AlertDialog(
              title: Text(
                'Nouvelle catégorie',
                style: AppTheme.titleMd(color: AppTheme.textPrimary(context)),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      style: AppTheme.bodyMd(
                          color: AppTheme.textPrimary(context)),
                      decoration: const InputDecoration(
                        labelText: 'Nom de la catégorie',
                        hintText: 'Ex. : Photocopie, Connexion...',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Icône',
                      style: AppTheme.labelMd(
                          color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CategoryModel.availableIcons.map((icon) {
                        final selected =
                            selectedIcon.codePoint == icon.codePoint;
                        return GestureDetector(
                          onTap: () =>
                              setModalState(() => selectedIcon = icon),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.greenPillBg(context)
                                  : AppTheme.surface(context),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: selected
                                    ? AppTheme.vertBourse
                                    : AppTheme.border(context),
                              ),
                            ),
                            child: Icon(
                              icon,
                              size: 18,
                              color: selected
                                  ? AppTheme.greenPillFg(context)
                                  : AppTheme.textMuted(context),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Couleur',
                      style: AppTheme.labelMd(
                          color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CategoryModel.availableColors.map((color) {
                        final selected = selectedColor == color;
                        return GestureDetector(
                          onTap: () =>
                              setModalState(() => selectedColor = color),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? AppTheme.textPrimary(context)
                                    : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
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
                    final name = nameController.text.trim();
                    if (name.isEmpty) return;
                    final exists = widget.db.allCategories.any(
                      (c) => c.name.toLowerCase() == name.toLowerCase(),
                    );
                    if (exists) {
                      Navigator.pop(ctx);
                      return;
                    }
                    final safeId = name
                        .toLowerCase()
                        .replaceAll(RegExp(r'\s+'), '_')
                        .replaceAll(RegExp(r'[^a-z0-9_]'), '');
                    Navigator.pop(ctx, {
                      'id': safeId,
                      'name': name,
                      'iconCodePoint': selectedIcon.codePoint,
                      'iconFontFamily': selectedIcon.fontFamily,
                      'colorValue': selectedColor.toARGB32(),
                    });
                  },
                  child: const Text('Créer'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();

    if (result != null && mounted) {
      final newCat = CategoryModel(
        id: result['id'] as String,
        name: result['name'] as String,
        icon: IconData(
          result['iconCodePoint'] as int,
          fontFamily: result['iconFontFamily'] as String?,
        ),
        color: Color(result['colorValue'] as int),
        isCustom: true,
      );
      await widget.db.addCategory(newCat);
      if (mounted) {
        AppTheme.showSnackBar(context, 'Catégorie « ${newCat.name} » ajoutée');
      }
    }
  }
}
