import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../services/pdf_service.dart';
import '../models/transaction_model.dart';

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

  Future<void> _generateAndShare() async {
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
        await Printing.layoutPdf(
          onLayout: (_) => pdfBytes,
          name:
              'SmartBudget_Rapport_${DateFormat('MMM_yyyy').format(DateTime(_selectedYear, _selectedMonth))}.pdf',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e', style: GoogleFonts.outfit()),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    }
    if (mounted) setState(() => _isGenerating = false);
  }

  @override
  Widget build(BuildContext context) {
    final f = NumberFormat('#,###', 'fr_FR');
    final transactions =
        widget.db.getTransactionsForMonth(_selectedYear, _selectedMonth);
    final totalExpenses = transactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);
    final totalIncome = transactions
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rapport mensuel',
            style: GoogleFonts.outfit(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Générez et exportez votre rapport en PDF',
            style: GoogleFonts.outfit(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 24),

          // Month/Year selector
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.glassDecoration,
            child: Row(
              children: [
                const Icon(Icons.calendar_month, color: AppTheme.primaryTeal),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _selectedMonth,
                      dropdownColor: AppTheme.bgCard,
                      style: GoogleFonts.outfit(color: Colors.white),
                      items: List.generate(12, (i) {
                        final m = i + 1;
                        return DropdownMenuItem(
                          value: m,
                          child: Text(
                            DateFormat('MMMM', 'fr_FR')
                                .format(DateTime(2026, m)),
                          ),
                        );
                      }),
                      onChanged: (v) => setState(() => _selectedMonth = v!),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _selectedYear,
                    dropdownColor: AppTheme.bgCard,
                    style: GoogleFonts.outfit(color: Colors.white),
                    items: [2025, 2026, 2027].map((y) {
                      return DropdownMenuItem(
                        value: y,
                        child: Text('$y'),
                      );
                    }).toList(),
                    onChanged: (v) => setState(() => _selectedYear = v!),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Preview summary
          Container(
            padding: const EdgeInsets.all(20),
            decoration: AppTheme.glassDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aperçu du rapport',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const Divider(color: AppTheme.bgCardLight, height: 24),
                _buildReportRow('Période',
                    DateFormat('MMMM yyyy', 'fr_FR').format(DateTime(_selectedYear, _selectedMonth))),
                _buildReportRow('Transactions', '${transactions.length}'),
                _buildReportRow('Total revenus', '${f.format(totalIncome)} FCFA',
                    color: AppTheme.income),
                _buildReportRow(
                    'Total dépenses', '${f.format(totalExpenses)} FCFA',
                    color: AppTheme.expense),
                _buildReportRow(
                    'Solde', '${f.format(totalIncome - totalExpenses)} FCFA',
                    color: totalIncome - totalExpenses >= 0
                        ? AppTheme.income
                        : AppTheme.expense),
                _buildReportRow('Budget',
                    '${f.format(widget.db.currentUser?.monthlyBudget ?? 0)} FCFA'),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Generate button
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _isGenerating ? null : _generateAndShare,
              icon: _isGenerating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.picture_as_pdf),
              label: Text(
                _isGenerating ? 'Génération...' : 'Générer le rapport PDF',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryTeal,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              'Le rapport sera généré au format PDF',
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: AppTheme.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color ?? Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
