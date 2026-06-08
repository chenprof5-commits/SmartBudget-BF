import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../models/transaction_model.dart';
import '../models/category_model.dart';
import 'edit_transaction_screen.dart';

class TransactionsScreen extends StatefulWidget {
  final DatabaseService db;

  const TransactionsScreen({super.key, required this.db});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _searchQuery = '';
  String? _selectedCategory;
  TransactionType? _selectedType;

  List<TransactionModel> get _filteredTransactions {
    var list = widget.db.transactions;
    if (_searchQuery.isNotEmpty) {
      list = list
          .where((t) =>
              t.title.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }
    if (_selectedCategory != null) {
      list = list.where((t) => t.categoryId == _selectedCategory).toList();
    }
    if (_selectedType != null) {
      list = list.where((t) => t.type == _selectedType).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.db,
      builder: (context, _) {
        final transactions = _filteredTransactions;
        return Column(
          children: [
            // Search & Filter Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                children: [
                  // Search
                  TextField(
                    style: GoogleFonts.outfit(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Rechercher une transaction...',
                      prefixIcon: const Icon(Icons.search,
                          color: AppTheme.textMuted),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear,
                                  color: AppTheme.textMuted),
                              onPressed: () =>
                                  setState(() => _searchQuery = ''),
                            )
                          : null,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                  const SizedBox(height: 10),

                  // Filter chips
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _buildFilterChip(
                          'Tout',
                          _selectedType == null && _selectedCategory == null,
                          () => setState(() {
                            _selectedType = null;
                            _selectedCategory = null;
                          }),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          'Dépenses',
                          _selectedType == TransactionType.expense,
                          () => setState(() {
                            _selectedType = _selectedType == TransactionType.expense
                                ? null
                                : TransactionType.expense;
                          }),
                          color: AppTheme.expense,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          'Revenus',
                          _selectedType == TransactionType.income,
                          () => setState(() {
                            _selectedType = _selectedType == TransactionType.income
                                ? null
                                : TransactionType.income;
                          }),
                          color: AppTheme.income,
                        ),
                        const SizedBox(width: 8),
                        ...widget.db.allCategories.map(
                          (cat) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _buildFilterChip(
                              cat.name,
                              _selectedCategory == cat.id,
                              () => setState(() {
                                _selectedCategory =
                                    _selectedCategory == cat.id
                                        ? null
                                        : cat.id;
                              }),
                              color: cat.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Count
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    '${transactions.length} transaction${transactions.length > 1 ? 's' : ''}',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // List
            Expanded(
              child: transactions.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.receipt_long,
                              size: 64, color: AppTheme.textMuted.withValues(alpha: 0.3)),
                          const SizedBox(height: 12),
                          Text(
                            'Aucune transaction trouvée',
                            style: GoogleFonts.outfit(
                              fontSize: 16,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: transactions.length,
                      itemBuilder: (context, index) {
                        final t = transactions[index];
                        return _buildTransactionTile(t, context);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFilterChip(String label, bool selected, VoidCallback onTap,
      {Color? color}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? (color ?? AppTheme.primaryTeal).withValues(alpha: 0.2)
              : AppTheme.bgCardLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? (color ?? AppTheme.primaryTeal)
                : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected
                ? (color ?? AppTheme.primaryTeal)
                : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionTile(TransactionModel t, BuildContext context) {
    final cat = CategoryModel.getCategoryById(
      t.categoryId,
      widget.db.customCategories,
    );
    final f = NumberFormat('#,###', 'fr_FR');
    final isExpense = t.type == TransactionType.expense;

    return Dismissible(
      key: Key(t.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppTheme.danger,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('Supprimer', style: GoogleFonts.outfit()),
            content: Text(
              'Supprimer "${t.title}" ?',
              style: GoogleFonts.outfit(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Annuler', style: GoogleFonts.outfit()),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('Supprimer',
                    style: GoogleFonts.outfit(color: AppTheme.danger)),
              ),
            ],
          ),
        );
      },
      onDismissed: (_) => widget.db.deleteTransaction(t.id),
      // Tap → écran d'édition
      child: GestureDetector(
        onTap: () async {
          final result = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  EditTransactionScreen(db: widget.db, transaction: t),
            ),
          );
          if (result == true && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Transaction mise à jour ✓',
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
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: AppTheme.glassDecoration,
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cat.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(cat.icon, color: cat.color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.title,
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${cat.name} • ${DateFormat('dd MMM', 'fr_FR').format(t.date)}',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${isExpense ? "-" : "+"}${f.format(t.amount)} F',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isExpense ? AppTheme.expense : AppTheme.income,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Icon(Icons.edit_outlined,
                      size: 12, color: AppTheme.textMuted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
