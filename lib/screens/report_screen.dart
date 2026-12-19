import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../services/pdf_service.dart';
import '../models/transaction_model.dart';
import '../models/category_model.dart';

class ReportScreen extends StatefulWidget {
  final DatabaseService db;

  const ReportScreen({super.key, required this.db});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  bool _isGenerating = false;

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  void _shiftMonth(int delta) {
    final next = DateTime(_selectedYear, _selectedMonth + delta, 1);
    setState(() {
      _selectedYear = next.year;
      _selectedMonth = next.month;
    });
  }

  String get _fileName =>
      'SmartBudget_${DateFormat('MMM_yyyy', 'fr_FR').format(DateTime(_selectedYear, _selectedMonth))}.pdf';

  Future<void> _generatePdf({required bool shareOnly}) async {
    setState(() => _isGenerating = true);
    try {
      final transactions =
          widget.db.getTransactionsForMonth(_selectedYear, _selectedMonth);

      final pdfBytes = await PdfService.generateMonthlyReport(
        userName: widget.db.currentUser?.name ?? 'Utilisateur',
        year: _selectedYear,
        month: _selectedMonth,
        budget: widget.db.currentUser?.monthlyBudget ?? 0,
        transactions: transactions,
      );

      if (mounted) {
        if (shareOnly) {
          await Printing.sharePdf(bytes: pdfBytes, filename: _fileName);
        } else {
          await Printing.layoutPdf(
            onLayout: (_) => pdfBytes,
            name: _fileName,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        AppTheme.showSnackBar(context, 'Erreur PDF : $e', isError: true);
      }
    }
    if (mounted) setState(() => _isGenerating = false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.db,
      builder: (context, _) {
        final f = NumberFormat('#,###', 'fr_FR');
        final transactions =
            widget.db.getTransactionsForMonth(_selectedYear, _selectedMonth);
        final totalExpenses = transactions
            .where((t) => t.type == TransactionType.expense)
            .fold(0.0, (s, t) => s + t.amount);
        final totalIncome = transactions
            .where((t) => t.type == TransactionType.income)
            .fold(0.0, (s, t) => s + t.amount);
        final netBalance = totalIncome - totalExpenses;
        final budget = widget.db.currentUser?.monthlyBudget ?? 0;
        final catExpenses =
            widget.db.getExpensesByCategory(_selectedYear, _selectedMonth);
        final sortedCats = catExpenses.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final periodLabel = _capitalize(
          DateFormat('MMMM yyyy', 'fr_FR')
              .format(DateTime(_selectedYear, _selectedMonth)),
        );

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
              // En-tête + Badge PDF
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Rapport mensuel',
                    style: AppTheme.headlineLg(
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.ocrePillBg(context),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'PDF',
                      style: AppTheme.badgeSm(
                        color: AppTheme.ocrePillFg(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Exporte un bilan clair de ton mois à archiver ou partager.',
                style: AppTheme.bodySm(color: AppTheme.textMuted(context)),
              ),
              const SizedBox(height: 16),

              // Sélecteur de période avec flèches < / >
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: AppTheme.cardDecoration(context),
                child: Row(
                  children: [
                    AppTheme.iconBoxButton(
                      context: context,
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Mois précédent',
                      onTap: () => _shiftMonth(-1),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value: _selectedMonth,
                              dropdownColor: AppTheme.card(context),
                              style: AppTheme.titleMd(
                                color: AppTheme.textPrimary(context),
                              ),
                              items: List.generate(12, (i) {
                                final m = i + 1;
                                return DropdownMenuItem(
                                  value: m,
                                  child: Text(
                                    _capitalize(
                                      DateFormat('MMMM', 'fr_FR')
                                          .format(DateTime(2026, m)),
                                    ),
                                  ),
                                );
                              }),
                              onChanged: (v) =>
                                  setState(() => _selectedMonth = v!),
                            ),
                          ),
                          const SizedBox(width: 6),
                          DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value: _selectedYear,
                              dropdownColor: AppTheme.card(context),
                              style: AppTheme.titleMd(
                                color: AppTheme.textPrimary(context),
                                tabular: true,
                              ),
                              items: [2024, 2025, 2026, 2027, 2028]
                                  .map(
                                    (y) => DropdownMenuItem(
                                      value: y,
                                      child: Text('$y'),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _selectedYear = v!),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AppTheme.iconBoxButton(
                      context: context,
                      icon: Icons.chevron_right_rounded,
                      tooltip: 'Mois suivant',
                      onTap: () => _shiftMonth(1),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Carte Hero Vert Bourse — Bilan net
              Container(
                padding: const EdgeInsets.all(20),
                decoration:
                    AppTheme.heroCardDecoration(isAlert: netBalance < 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Bilan net • $periodLabel',
                            style: AppTheme.labelMd(
                              color: AppTheme.blancPur.withValues(alpha: 0.85),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: netBalance < 0
                                ? Colors.black.withValues(alpha: 0.2)
                                : AppTheme.vertProfond,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${transactions.length} op.',
                            style: AppTheme.badgeSm(color: AppTheme.blancPur),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${netBalance >= 0 ? "+" : ""}${f.format(netBalance)} FCFA',
                        style:
                            AppTheme.displayLgMobile(color: AppTheme.blancPur),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _heroStatBox(
                            'Revenus',
                            '${f.format(totalIncome)} F',
                            netBalance < 0,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _heroStatBox(
                            'Dépenses',
                            '${f.format(totalExpenses)} F',
                            netBalance < 0,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Carte Aperçu chiffré
              Container(
                padding: const EdgeInsets.all(AppTheme.cardPadding),
                decoration: AppTheme.cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Aperçu chiffré',
                          style: AppTheme.titleMd(
                              color: AppTheme.textPrimary(context)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.greenPillBg(context),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'PRÊT',
                            style: AppTheme.badgeSm(
                              color: AppTheme.greenPillFg(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _fileName,
                      style: AppTheme.bodySm(color: AppTheme.textMuted(context)),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(),
                    ),
                    _summaryRow(
                      context,
                      'Budget mensuel défini',
                      '${f.format(budget)} FCFA',
                    ),
                    const SizedBox(height: 8),
                    if (sortedCats.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Aucune dépense enregistrée sur cette période.',
                          style: AppTheme.bodySm(
                              color: AppTheme.textMuted(context)),
                        ),
                      )
                    else
                      ...sortedCats.take(5).map((entry) {
                        final cat = CategoryModel.getCategoryById(
                          entry.key,
                          widget.db.customCategories,
                        );
                        final pct = totalExpenses > 0
                            ? (entry.value / totalExpenses).clamp(0.0, 1.0)
                            : 0.0;
                        return Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    cat.name,
                                    style: AppTheme.bodyMd(
                                      color: AppTheme.textPrimary(context),
                                    ),
                                  ),
                                  Text(
                                    '${f.format(entry.value)} F (${(pct * 100).toStringAsFixed(0)} %)',
                                    style: AppTheme.labelMd(
                                      color: AppTheme.textPrimary(context),
                                      tabular: true,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: pct,
                                  minHeight: 6,
                                  backgroundColor: AppTheme.cardLow(context),
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(cat.color),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Bouton principal Générer le PDF
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed:
                      _isGenerating ? null : () => _generatePdf(shareOnly: false),
                  icon: _isGenerating
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: AppTheme.blancPur,
                            strokeWidth: 2.2,
                          ),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(
                    _isGenerating
                        ? 'Génération en cours...'
                        : 'Générer le rapport PDF',
                    style: AppTheme.labelLg(color: AppTheme.blancPur),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Bouton secondaire Partager
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed:
                      _isGenerating ? null : () => _generatePdf(shareOnly: true),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppTheme.card(context),
                  ),
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: Text(
                    'Partager le rapport',
                    style:
                        AppTheme.labelLg(color: AppTheme.textPrimary(context)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _heroStatBox(String label, String value, bool isAlert) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isAlert
            ? Colors.black.withValues(alpha: 0.18)
            : AppTheme.vertProfond,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTheme.bodySm(
              color: AppTheme.blancPur.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTheme.titleMd(color: AppTheme.blancPur, tabular: true),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(BuildContext context, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTheme.bodyMd(color: AppTheme.textMuted(context))),
        Text(
          value,
          style: AppTheme.labelLg(
            color: AppTheme.textPrimary(context),
            tabular: true,
          ),
        ),
      ],
    );
  }
}
