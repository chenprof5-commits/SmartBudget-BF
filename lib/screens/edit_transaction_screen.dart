import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../models/transaction_model.dart';
import 'widgets/category_selector.dart';

class EditTransactionScreen extends StatefulWidget {
  final DatabaseService db;
  final TransactionModel transaction;

  const EditTransactionScreen({
    super.key,
    required this.db,
    required this.transaction,
  });

  @override
  State<EditTransactionScreen> createState() => _EditTransactionScreenState();
}

class _EditTransactionScreenState extends State<EditTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late TransactionType _type;
  late String _selectedCategory;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final t = widget.transaction;
    _titleController = TextEditingController(text: t.title);
    _amountController =
        TextEditingController(text: t.amount.toStringAsFixed(0));
    _noteController = TextEditingController(text: t.note ?? '');
    _type = t.type;
    _selectedCategory = t.categoryId;
    _selectedDate = t.date;
  }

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
    final rawAmount =
        _amountController.text.replaceAll(',', '.').replaceAll(' ', '');
    final amount = double.tryParse(rawAmount);
    if (amount == null || amount <= 0) return;

    final updated = widget.transaction.copyWith(
      title: _titleController.text.trim(),
      amount: amount,
      categoryId: _selectedCategory,
      type: _type,
      date: _selectedDate,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
    );

    await widget.db.updateTransaction(updated);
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
        title: Text('Modifier la transaction', style: GoogleFonts.outfit()),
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

              // Montant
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
                  final normalized =
                      v.replaceAll(',', '.').replaceAll(' ', '');
                  if (double.tryParse(normalized) == null) {
                    return 'Montant invalide';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Libellé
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

              // Catégorie (hiérarchique)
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
                onCategorySelected: (id) =>
                    setState(() => _selectedCategory = id),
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

              // Bouton sauvegarder
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check),
                  label: Text(
                    'Mettre à jour',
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
}
