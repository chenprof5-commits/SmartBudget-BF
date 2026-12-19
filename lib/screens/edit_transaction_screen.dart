import 'package:flutter/material.dart';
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
  bool _showDeleteConfirm = false;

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

  Future<void> _deleteTransaction() async {
    await widget.db.deleteTransaction(widget.transaction.id);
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
                    'Modifier la transaction',
                    style: AppTheme.headlineMd(
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  AppTheme.iconBoxButton(
                    context: context,
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Supprimer',
                    backgroundColor: AppTheme.redPillBg(context),
                    iconColor: AppTheme.rougeAlerte,
                    borderColor: Colors.transparent,
                    onTap: () => setState(() => _showDeleteConfirm = true),
                  ),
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
              // Type Switcher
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

              // Catégorie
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
              ),
              const SizedBox(height: 16),

              // Carte Détails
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
                      style:
                          AppTheme.bodyMd(color: AppTheme.textPrimary(context)),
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
                      style:
                          AppTheme.bodyMd(color: AppTheme.textPrimary(context)),
                    ),
                  ],
                ),
              ),

              // Boîte de confirmation de suppression inline (Stitch)
              if (_showDeleteConfirm) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(AppTheme.cardPadding),
                  decoration: BoxDecoration(
                    color: AppTheme.redPillBg(context),
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    border: Border.all(
                      color: AppTheme.rougeAlerte.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Supprimer cette transaction ?',
                        style: AppTheme.titleMd(
                          color: AppTheme.redPillFg(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Cette action mettra à jour ton solde et tes statistiques du mois.',
                        style: AppTheme.bodySm(
                          color: AppTheme.redPillFg(context),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  setState(() => _showDeleteConfirm = false),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: AppTheme.card(context),
                              ),
                              child: const Text('Annuler'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _deleteTransaction,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.rougeAlerte,
                              ),
                              child: const Text('Supprimer'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Enregistrer les modifications
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(
                    'Enregistrer les modifications',
                    style: AppTheme.labelLg(color: AppTheme.blancPur),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Supprimer la transaction
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _showDeleteConfirm = true),
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppTheme.rougeAlerte, size: 18),
                  label: Text(
                    'Supprimer la transaction',
                    style: AppTheme.labelLg(color: AppTheme.rougeAlerte),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppTheme.card(context),
                    side: const BorderSide(color: AppTheme.rougeAlerte),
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
}
