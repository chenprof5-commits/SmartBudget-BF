import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../models/transaction_model.dart';
import '../models/category_model.dart';
import 'widgets/category_selector.dart';

class AddTransactionScreen extends StatefulWidget {
  final DatabaseService db;

  const AddTransactionScreen({super.key, required this.db});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  TransactionType _type = TransactionType.expense;
  String _selectedCategory = 'alimentation';
  DateTime _selectedDate = DateTime.now();

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
    if (date != null) {
      setState(() => _selectedDate = date);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final rawAmount =
        _amountController.text.replaceAll(',', '.').replaceAll(' ', '');
    final amount = double.tryParse(rawAmount);
    if (amount == null || amount <= 0) return;

    final transaction = TransactionModel(
      id: '',
      title: _titleController.text.trim(),
      amount: amount,
      categoryId: _selectedCategory,
      type: _type,
      date: _selectedDate,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
    );

    await widget.db.addTransaction(transaction);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.db.allCategories;
    if (!categories.any((cat) => cat.id == _selectedCategory) &&
        categories.isNotEmpty) {
      _selectedCategory = categories.first.id;
    }

    final isExpense = _type == TransactionType.expense;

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
                    'Nouvelle transaction',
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
              // Type Switcher (Dépense / Revenu)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: AppTheme.cardDecoration(context),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildTypeTab(
                        label: 'Dépense',
                        icon: Icons.arrow_upward_rounded,
                        type: TransactionType.expense,
                        activeBg: AppTheme.rougeAlerte,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _buildTypeTab(
                        label: 'Revenu',
                        icon: Icons.arrow_downward_rounded,
                        type: TransactionType.income,
                        activeBg: AppTheme.vertBourse,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Carte Montant
              Container(
                padding: const EdgeInsets.all(AppTheme.cardPadding),
                decoration: AppTheme.cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Montant',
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
                            controller: _amountController,
                            keyboardType: TextInputType.number,
                            style: AppTheme.displayLgMobile(
                              color: AppTheme.textPrimary(context),
                            ),
                            decoration: InputDecoration(
                              hintText: '0',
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
                                return 'Montant requis';
                              }
                              final normalized =
                                  v.replaceAll(',', '.').replaceAll(' ', '');
                              final parsed = double.tryParse(normalized);
                              if (parsed == null || parsed <= 0) {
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

              // Catégorie (Grille 3 colonnes)
              Text(
                'Catégorie',
                style: AppTheme.labelMd(color: AppTheme.textPrimary(context)),
              ),
              const SizedBox(height: 8),
              CategorySelector(
                db: widget.db,
                selectedCategoryId: _selectedCategory,
                onCategorySelected: (id) =>
                    setState(() => _selectedCategory = id),
                onAddCategoryTap: _showAddCategoryDialog,
              ),
              const SizedBox(height: 16),

              // Carte Détails (Titre, Date, Note)
              Container(
                padding: const EdgeInsets.all(AppTheme.cardPadding),
                decoration: AppTheme.cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Titre',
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
                        hintText: 'Ex. : Déjeuner resto U, Bourse...',
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Titre requis' : null,
                    ),
                    const SizedBox(height: 14),

                    Text(
                      'Date',
                      style: AppTheme.labelMd(
                          color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      onTap: _pickDate,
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
                            const Icon(Icons.calendar_today_outlined,
                                color: AppTheme.vertBourse, size: 18),
                            const SizedBox(width: 10),
                            Text(
                              DateFormat('dd MMMM yyyy', 'fr_FR')
                                  .format(_selectedDate),
                              style: AppTheme.bodyMd(
                                color: AppTheme.textPrimary(context),
                                tabular: true,
                              ),
                            ),
                            const Spacer(),
                            Icon(Icons.chevron_right_rounded,
                                color: AppTheme.textMuted(context), size: 20),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Text(
                      'Note (optionnel)',
                      style: AppTheme.labelMd(
                          color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _noteController,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      style:
                          AppTheme.bodyMd(color: AppTheme.textPrimary(context)),
                      decoration: const InputDecoration(
                        hintText: 'Ajouter un détail utile...',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Bouton Enregistrer
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    isExpense
                        ? 'Enregistrer la dépense'
                        : 'Enregistrer le revenu',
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

  Widget _buildTypeTab({
    required String label,
    required IconData icon,
    required TransactionType type,
    required Color activeBg,
  }) {
    final selected = _type == type;
    return GestureDetector(
      onTap: () => setState(() => _type = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? AppTheme.blancPur : AppTheme.textMuted(context),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTheme.labelLg(
                color:
                    selected ? AppTheme.blancPur : AppTheme.textMuted(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddCategoryDialog() async {
    final nameController = TextEditingController();
    IconData selectedIcon = CategoryModel.availableIcons.first;
    Color selectedColor = CategoryModel.availableColors.first;
    String? selectedParentId;

    final allCats = widget.db.allCategories;
    final rootCats = CategoryModel.getRootCategories(allCats);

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
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Catégorie parente (optionnel)',
                      style: AppTheme.labelMd(
                          color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface(context),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        border: Border.all(color: AppTheme.border(context)),
                      ),
                      child: DropdownButton<String?>(
                        value: selectedParentId,
                        isExpanded: true,
                        dropdownColor: AppTheme.card(context),
                        underline: const SizedBox(),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              'Aucune (catégorie principale)',
                              style: AppTheme.bodySm(
                                  color: AppTheme.textMuted(context)),
                            ),
                          ),
                          ...rootCats.map(
                            (cat) => DropdownMenuItem<String?>(
                              value: cat.id,
                              child: Row(
                                children: [
                                  Icon(cat.icon, size: 16, color: cat.color),
                                  const SizedBox(width: 8),
                                  Text(
                                    cat.name,
                                    style: AppTheme.bodyMd(
                                        color: AppTheme.textPrimary(context)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        onChanged: (val) =>
                            setModalState(() => selectedParentId = val),
                      ),
                    ),
                    const SizedBox(height: 14),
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
                        final sel = selectedIcon.codePoint == icon.codePoint;
                        return GestureDetector(
                          onTap: () => setModalState(() => selectedIcon = icon),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: sel
                                  ? AppTheme.greenPillBg(context)
                                  : AppTheme.surface(context),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: sel
                                    ? AppTheme.vertBourse
                                    : AppTheme.border(context),
                              ),
                            ),
                            child: Icon(
                              icon,
                              size: 18,
                              color: sel
                                  ? AppTheme.greenPillFg(context)
                                  : AppTheme.textMuted(context),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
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
                        final sel = selectedColor == color;
                        return GestureDetector(
                          onTap: () =>
                              setModalState(() => selectedColor = color),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: sel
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
                      if (ctx.mounted) Navigator.pop(ctx);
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
                      'parentId': selectedParentId,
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
        parentId: result['parentId'] as String?,
      );
      await widget.db.addCategory(newCat);
      if (mounted) {
        setState(() => _selectedCategory = newCat.id);
        AppTheme.showSnackBar(
          context,
          newCat.parentId != null
              ? 'Sous-catégorie « ${newCat.name} » créée'
              : 'Catégorie « ${newCat.name} » créée',
        );
      }
    }
  }
}
