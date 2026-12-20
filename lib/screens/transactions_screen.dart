import 'package:flutter/material.dart';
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
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategory;
  TransactionType? _selectedType;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<TransactionModel> get _filteredTransactions {
    var list = widget.db.transactions;
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list
          .where((t) =>
              t.title.toLowerCase().contains(q) ||
              (t.note?.toLowerCase().contains(q) ?? false))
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
            // En-tête + Recherche + Filtres
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.pageMargin,
                AppTheme.pageMargin,
                AppTheme.pageMargin,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        'Transactions',
                        style: AppTheme.headlineLg(
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      Text(
                        '${transactions.length} opération${transactions.length > 1 ? 's' : ''}',
                        style: AppTheme.bodySm(
                          color: AppTheme.textMuted(context),
                          tabular: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Barre de recherche blanche encadrée
                  TextField(
                    controller: _searchController,
                    style:
                        AppTheme.bodyMd(color: AppTheme.textPrimary(context)),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppTheme.card(context),
                      hintText: 'Rechercher une transaction...',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: AppTheme.textMuted(context),
                        size: 20,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                color: AppTheme.textMuted(context),
                                size: 18,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                  const SizedBox(height: 12),

                  // Pills de filtres horizontales
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _buildFilterPill(
                          label: 'Tout',
                          selected: _selectedType == null &&
                              _selectedCategory == null,
                          onTap: () => setState(() {
                            _selectedType = null;
                            _selectedCategory = null;
                          }),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterPill(
                          label: 'Dépenses',
                          selected: _selectedType == TransactionType.expense,
                          onTap: () => setState(() {
                            _selectedType =
                                _selectedType == TransactionType.expense
                                    ? null
                                    : TransactionType.expense;
                          }),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterPill(
                          label: 'Revenus',
                          selected: _selectedType == TransactionType.income,
                          onTap: () => setState(() {
                            _selectedType =
                                _selectedType == TransactionType.income
                                    ? null
                                    : TransactionType.income;
                          }),
                        ),
                        const SizedBox(width: 8),
                        ...widget.db.allCategories.map(
                          (cat) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _buildFilterPill(
                              label: cat.name,
                              selected: _selectedCategory == cat.id,
                              onTap: () => setState(() {
                                _selectedCategory =
                                    _selectedCategory == cat.id ? null : cat.id;
                              }),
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

            // Liste des transactions
            Expanded(
              child: transactions.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              decoration: AppTheme.cardDecoration(
                                context,
                                radius: AppTheme.radiusLg,
                              ),
                              child: Icon(
                                Icons.receipt_long_outlined,
                                size: 32,
                                color: AppTheme.textMuted(context),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Aucune transaction trouvée',
                              style: AppTheme.titleMd(
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Essaie un autre filtre ou ajoute une nouvelle opération avec +.',
                              style: AppTheme.bodySm(
                                color: AppTheme.textMuted(context),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        AppTheme.pageMargin,
                        0,
                        AppTheme.pageMargin,
                        96,
                      ),
                      itemCount: transactions.length,
                      itemBuilder: (context, index) {
                        return _buildTransactionTile(
                          transactions[index],
                          context,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFilterPill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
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
          color: AppTheme.rougeAlerte,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline_rounded,
            color: AppTheme.blancPur),
      ),
      confirmDismiss: (_) => _confirmDeleteDialog(context, t),
      onDismissed: (_) => widget.db.deleteTransaction(t.id),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          onTap: () => _openEdit(context, t),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: AppTheme.cardDecoration(context),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cat.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Icon(cat.icon, color: cat.color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.title,
                        style: AppTheme.titleMd(
                          color: AppTheme.textPrimary(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${cat.name} • ${DateFormat('dd MMM yyyy', 'fr_FR').format(t.date)}',
                        style:
                            AppTheme.bodySm(color: AppTheme.textMuted(context)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isExpense ? "-" : "+"}${f.format(t.amount)} F',
                      style: AppTheme.labelLg(
                        color: isExpense
                            ? AppTheme.rougeAlerte
                            : AppTheme.vertBourse,
                        tabular: true,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: AppTheme.textMuted(context),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () async {
                            final confirmed =
                                await _confirmDeleteDialog(context, t);
                            if (confirmed == true) {
                              await widget.db.deleteTransaction(t.id);
                            }
                          },
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppTheme.rougeAlerte,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool?> _confirmDeleteDialog(BuildContext context, TransactionModel t) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Supprimer cette transaction ?',
          style: AppTheme.titleMd(color: AppTheme.textPrimary(context)),
        ),
        content: Text(
          '« ${t.title} » sera retirée et ton solde du mois sera mis à jour.',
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
  }

  Future<void> _openEdit(BuildContext context, TransactionModel t) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditTransactionScreen(db: widget.db, transaction: t),
      ),
    );
    if (result == true && context.mounted) {
      AppTheme.showSnackBar(context, 'Transaction mise à jour');
    }
  }
}
