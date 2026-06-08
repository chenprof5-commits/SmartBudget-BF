import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryTeal,
              onPrimary: Colors.white,
              surface: AppTheme.bgCard,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (date != null) {
      setState(() => _selectedDate = date);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    // Accepter la virgule française comme séparateur décimal
    final rawAmount = _amountController.text.replaceAll(',', '.').replaceAll(' ', '');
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

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        title: Text('Nouvelle transaction', style: GoogleFonts.outfit()),
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Type toggle
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppTheme.bgCardLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildTypeButton(
                        'Dépense',
                        Icons.trending_down,
                        TransactionType.expense,
                        AppTheme.expense,
                      ),
                    ),
                    Expanded(
                      child: _buildTypeButton(
                        'Revenu',
                        Icons.trending_up,
                        TransactionType.income,
                        AppTheme.income,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Amount
              Text(
                'Montant (FCFA)',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                style: GoogleFonts.outfit(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                decoration: InputDecoration(
                  hintText: '0',
                  hintStyle: GoogleFonts.outfit(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMuted,
                  ),
                  suffixText: 'FCFA',
                  suffixStyle: GoogleFonts.outfit(
                    fontSize: 16,
                    color: AppTheme.textMuted,
                  ),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Montant requis';
                  final normalized = v.replaceAll(',', '.').replaceAll(' ', '');
                  if (double.tryParse(normalized) == null) return 'Montant invalide';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Title
              TextFormField(
                controller: _titleController,
                style: GoogleFonts.outfit(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Libellé',
                  prefixIcon: Icon(Icons.edit, color: AppTheme.primaryTeal),
                ),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Libellé requis' : null,
              ),
              const SizedBox(height: 20),

              // Category (hiérarchique)
              Text(
                'Catégorie',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              CategorySelector(
                db: widget.db,
                selectedCategoryId: _selectedCategory,
                onCategorySelected: (id) => setState(() => _selectedCategory = id),
                onAddCategoryTap: _showAddCategoryDialog,
              ),
              const SizedBox(height: 20),

              // Date
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.bgCardLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today,
                          color: AppTheme.primaryTeal),
                      const SizedBox(width: 12),
                      Text(
                        DateFormat('dd MMMM yyyy', 'fr_FR')
                            .format(_selectedDate),
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.chevron_right,
                          color: AppTheme.textMuted),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Note
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                style: GoogleFonts.outfit(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Note (optionnel)',
                  prefixIcon: Icon(Icons.note, color: AppTheme.primaryTeal),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 30),

              // Save button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check),
                  label: Text(
                    'Enregistrer',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _type == TransactionType.expense
                        ? AppTheme.primaryTeal
                        : AppTheme.income,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeButton(
    String label,
    IconData icon,
    TransactionType type,
    Color color,
  ) {
    final selected = _type == type;
    return GestureDetector(
      onTap: () => setState(() => _type = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 20,
                color: selected ? color : AppTheme.textMuted),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? color : AppTheme.textMuted,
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
    String? selectedParentId; // null = catégorie racine

    final allCats = widget.db.allCategories;
    final rootCats = CategoryModel.getRootCategories(allCats);

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return AlertDialog(
              backgroundColor: AppTheme.bgCard,
              title: Text('Nouvelle catégorie',
                  style: GoogleFonts.outfit(color: Colors.white)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      style: GoogleFonts.outfit(color: Colors.white),
                      decoration: const InputDecoration(
                          labelText: 'Nom de la catégorie'),
                    ),
                    const SizedBox(height: 16),

                    // Choix catégorie parente (optionnel)
                    Text('Catégorie parente (optionnel)',
                        style: GoogleFonts.outfit(color: AppTheme.textSecondary, fontSize: 13)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.bgCardLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButton<String?>(
                        value: selectedParentId,
                        isExpanded: true,
                        dropdownColor: AppTheme.bgCard,
                        underline: const SizedBox(),
                        hint: Text('Aucune (catégorie principale)',
                            style: GoogleFonts.outfit(
                                color: AppTheme.textMuted, fontSize: 13)),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Aucune (catégorie principale)',
                                style: GoogleFonts.outfit(
                                    color: AppTheme.textSecondary, fontSize: 13)),
                          ),
                          ...rootCats.map((cat) => DropdownMenuItem<String?>(
                                value: cat.id,
                                child: Row(
                                  children: [
                                    Icon(cat.icon, size: 16, color: cat.color),
                                    const SizedBox(width: 8),
                                    Text(cat.name,
                                        style: GoogleFonts.outfit(
                                            color: Colors.white, fontSize: 13)),
                                  ],
                                ),
                              )),
                        ],
                        onChanged: (val) =>
                            setModalState(() => selectedParentId = val),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text('Icône',
                        style: GoogleFonts.outfit(
                            color: AppTheme.textSecondary)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          CategoryModel.availableIcons.map((icon) {
                        final sel =
                            selectedIcon.codePoint == icon.codePoint;
                        return GestureDetector(
                          onTap: () =>
                              setModalState(() => selectedIcon = icon),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: sel
                                  ? AppTheme.primaryTeal
                                      .withValues(alpha: 0.2)
                                  : AppTheme.bgCardLight,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: sel
                                    ? AppTheme.primaryTeal
                                    : Colors.transparent,
                              ),
                            ),
                            child: Icon(icon,
                                size: 18, color: Colors.white),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text('Couleur',
                        style: GoogleFonts.outfit(
                            color: AppTheme.textSecondary)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          CategoryModel.availableColors.map((color) {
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
                                    ? Colors.white
                                    : Colors.transparent,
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
                  child: Text('Annuler',
                      style:
                          GoogleFonts.outfit(color: AppTheme.textMuted)),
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
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryTeal),
                  child: Text('Créer',
                      style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600)),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newCat.parentId != null
                  ? 'Sous-catégorie "${newCat.name}" créée ✓'
                  : 'Catégorie "${newCat.name}" créée ✓',
              style: GoogleFonts.outfit(),
            ),
            backgroundColor: AppTheme.primaryTeal,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }
}
