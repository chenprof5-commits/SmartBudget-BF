import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/transaction_model.dart';
import '../models/category_model.dart';

class PdfService {
  static Future<Uint8List> generateMonthlyReport({
    required String userName,
    required int year,
    required int month,
    required double budget,
    required List<TransactionModel> transactions,
  }) async {
    final pdf = pw.Document();
    final monthName = DateFormat('MMMM yyyy', 'fr_FR').format(DateTime(year, month));
    final f = NumberFormat('#,###', 'fr_FR');

    final expenses = transactions.where((t) => t.type == TransactionType.expense).toList();
    final incomes = transactions.where((t) => t.type == TransactionType.income).toList();
    final totalExpenses = expenses.fold(0.0, (s, t) => s + t.amount);
    final totalIncome = incomes.fold(0.0, (s, t) => s + t.amount);
    final balance = totalIncome - totalExpenses;

    // expenses by category
    final catMap = <String, double>{};
    for (final t in expenses) {
      catMap[t.categoryId] = (catMap[t.categoryId] ?? 0) + t.amount;
    }

    final teal = PdfColor.fromHex('#008080');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                color: teal,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'SmartBudget BF',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Rapport mensuel - $monthName',
                    style: const pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 14,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Utilisateur: $userName',
                    style: const pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
          ],
        ),
        build: (context) => [
          // Summary section
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem('Budget', '${f.format(budget)} FCFA', teal),
                _buildSummaryItem('Revenus', '${f.format(totalIncome)} FCFA', PdfColors.green),
                _buildSummaryItem('Dépenses', '${f.format(totalExpenses)} FCFA', PdfColors.red),
                _buildSummaryItem(
                  'Solde',
                  '${f.format(balance)} FCFA',
                  balance >= 0 ? PdfColors.green : PdfColors.red,
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // Category breakdown
          pw.Text(
            'Répartition par catégorie',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headers: ['Catégorie', 'Montant (FCFA)', '% du total'],
            data: catMap.entries.map((e) {
              final cat = CategoryModel.getCategoryById(e.key);
              final pct = totalExpenses > 0 ? (e.value / totalExpenses * 100) : 0;
              return [cat.name, f.format(e.value), '${pct.toStringAsFixed(1)}%'];
            }).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: pw.BoxDecoration(color: teal),
            cellPadding: const pw.EdgeInsets.all(8),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerRight,
              2: pw.Alignment.center,
            },
          ),
          pw.SizedBox(height: 20),

          // Transactions list
          pw.Text(
            'Détail des transactions',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Libellé', 'Catégorie', 'Type', 'Montant (FCFA)'],
            data: transactions.map((t) {
              final cat = CategoryModel.getCategoryById(t.categoryId);
              return [
                DateFormat('dd/MM/yyyy').format(t.date),
                t.title,
                cat.name,
                t.type == TransactionType.expense ? 'Dépense' : 'Revenu',
                '${t.type == TransactionType.expense ? "-" : "+"}${f.format(t.amount)}',
              ];
            }).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: pw.BoxDecoration(color: teal),
            cellPadding: const pw.EdgeInsets.all(6),
            cellAlignments: {
              0: pw.Alignment.center,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerLeft,
              3: pw.Alignment.center,
              4: pw.Alignment.centerRight,
            },
          ),
          pw.SizedBox(height: 30),

          // Footer
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Text(
              'Rapport généré automatiquement par SmartBudget BF le ${DateFormat('dd/MM/yyyy à HH:mm').format(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
              textAlign: pw.TextAlign.center,
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildSummaryItem(String label, String value, PdfColor color) {
    return pw.Column(
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
        pw.SizedBox(height: 4),
        pw.Text(value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: color)),
      ],
    );
  }
}
