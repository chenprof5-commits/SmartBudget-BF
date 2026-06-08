import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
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

  Future<void> _saveBudget() async {
    final budget = double.tryParse(_budgetController.text);
    final threshold = double.tryParse(_thresholdController.text);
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Paramètres mis à jour', style: GoogleFonts.outfit()),
          backgroundColor: AppTheme.primaryTeal,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.db,
      builder: (context, _) {
        final user = widget.db.currentUser;
        final f = NumberFormat('#,###', 'fr_FR');
        final now = DateTime.now();
        final totalExpenses = widget.db.getTotalExpensesForMonth(now.year, now.month);
        final totalIncome = widget.db.getTotalIncomeForMonth(now.year, now.month);
        final txCount = widget.db.transactions.length;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Avatar
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: AppTheme.accentGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryTeal.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    user?.name.isNotEmpty == true
                        ? user!.name[0].toUpperCase()
                        : '?',
                    style: GoogleFonts.outfit(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                user?.name ?? 'Utilisateur',
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                user?.email ?? '',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: AppTheme.textMuted,
                ),
              ),
              const SizedBox(height: 24),

              // Stats row
              Row(
                children: [
                  _buildStatCard('Transactions', '$txCount', Icons.receipt_long),
                  const SizedBox(width: 10),
                  _buildStatCard(
                      'Dépensé', '${f.format(totalExpenses)} F', Icons.trending_down),
                  const SizedBox(width: 10),
                  _buildStatCard(
                      'Revenus', '${f.format(totalIncome)} F', Icons.trending_up),
                ],
              ),
              const SizedBox(height: 24),

              // Budget settings
              Container(
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.glassDecoration,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.settings, color: AppTheme.primaryTeal),
                        const SizedBox(width: 10),
                        Text(
                          'Paramètres du budget',
                          style: GoogleFonts.outfit(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _budgetController,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.outfit(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Budget mensuel (FCFA)',
                        prefixIcon: Icon(Icons.account_balance_wallet,
                            color: AppTheme.primaryTeal),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _thresholdController,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.outfit(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Seuil d\'alerte (%)',
                        prefixIcon: Icon(Icons.notifications_active,
                            color: AppTheme.warning),
                        hintText: 'Ex: 80',
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _saveBudget,
                        icon: const Icon(Icons.save),
                        label: Text('Sauvegarder',
                            style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _buildCategoriesSection(),
              const SizedBox(height: 20),

              // Logout
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title:
                            Text('Déconnexion', style: GoogleFonts.outfit()),
                        content: Text('Voulez-vous vous déconnecter ?',
                            style: GoogleFonts.outfit()),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child:
                                Text('Annuler', style: GoogleFonts.outfit()),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text('Déconnexion',
                                style:
                                    GoogleFonts.outfit(color: AppTheme.danger)),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) widget.onLogout();
                  },
                  icon: const Icon(Icons.logout, color: AppTheme.danger),
                  label: Text(
                    'Se déconnecter',
                    style: GoogleFonts.outfit(color: AppTheme.danger),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.danger),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // App info
              Text(
                'SmartBudget BF v1.0.0',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: AppTheme.textMuted,
                ),
              ),
              Text(
                'Projet Mini-Projet - Mai 2026',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  color: AppTheme.textMuted.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: AppTheme.glassDecoration,
        child: Column(
          children: [
            Icon(icon, color: AppTheme.primaryTeal, size: 22),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 10,
                color: AppTheme.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesSection() {
    final categories = widget.db.customCategories;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.glassDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.category, color: AppTheme.primaryTeal),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Catégories personnalisées',
                  style: GoogleFonts.outfit(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _showAddCategoryDialog,
                icon: const Icon(Icons.add, size: 16),
                label: Text(
                  'Ajouter',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (categories.isEmpty)
            Text(
              'Aucune catégorie personnalisée pour le moment.',
              style: GoogleFonts.outfit(fontSize: 13, color: AppTheme.textMuted),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories
                  .map(
                    (cat) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: cat.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: cat.color.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(cat.icon, size: 16, color: cat.color),
                          const SizedBox(width: 6),
                          Text(
                            cat.name,
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => widget.db.deleteCategory(cat.id),
                            child: const Icon(
                              Icons.close,
                              size: 14,
                              color: AppTheme.textMuted,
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
              backgroundColor: AppTheme.bgCard,
              title: Text(
                'Nouvelle catégorie',
                style: GoogleFonts.outfit(color: Colors.white),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      style: GoogleFonts.outfit(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Nom de la catégorie',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Icône',
                      style: GoogleFonts.outfit(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CategoryModel.availableIcons.map((icon) {
                        final selected = selectedIcon.codePoint == icon.codePoint;
                        return GestureDetector(
                          onTap: () => setModalState(() => selectedIcon = icon),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.primaryTeal.withValues(alpha: 0.2)
                                  : AppTheme.bgCardLight,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: selected
                                    ? AppTheme.primaryTeal
                                    : Colors.transparent,
                              ),
                            ),
                            child: Icon(icon, size: 18, color: Colors.white),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Couleur',
                      style: GoogleFonts.outfit(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CategoryModel.availableColors.map((color) {
                        final selected = selectedColor == color;
                        return GestureDetector(
                          onTap: () => setModalState(() => selectedColor = color),
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected ? Colors.white : Colors.transparent,
                                width: 2,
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
                    style: GoogleFonts.outfit(color: AppTheme.textMuted),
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

                    // Retourner les données, ne PAS appeler addCategory ici
                    Navigator.pop(ctx, {
                      'id': safeId,
                      'name': name,
                      'iconCodePoint': selectedIcon.codePoint,
                      'iconFontFamily': selectedIcon.fontFamily,
                      'colorValue': selectedColor.toARGB32(),
                    });
                  },
                  child: Text(
                    'Créer',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();

    // Ajouter la catégorie APRÈS la fermeture du dialog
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Catégorie ajoutée ✓', style: GoogleFonts.outfit()),
            backgroundColor: AppTheme.primaryTeal,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}
