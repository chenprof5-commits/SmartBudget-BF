import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../models/loan_model.dart';

class AddLoanScreen extends StatefulWidget {
  final DatabaseService db;

  const AddLoanScreen({super.key, required this.db});

  @override
  State<AddLoanScreen> createState() => _AddLoanScreenState();
}

class _AddLoanScreenState extends State<AddLoanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _personController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  LoanType _type = LoanType.given;
  DateTime _selectedDate = DateTime.now();

  @override
  void dispose() {
    _personController.dispose();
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
    if (date != null) setState(() => _selectedDate = date);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final rawAmount =
        _amountController.text.replaceAll(',', '.').replaceAll(' ', '');
    final amount = double.tryParse(rawAmount);
    if (amount == null || amount <= 0) return;

    final loan = LoanModel(
      id: '',
      type: _type,
      personName: _personController.text.trim(),
      amount: amount,
      date: _selectedDate,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
    );

    await widget.db.addLoan(loan);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isGiven = _type == LoanType.given;
    final typeColor = isGiven ? AppTheme.warning : AppTheme.accent;

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        title: Text('Nouveau prêt / emprunt', style: GoogleFonts.outfit()),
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
                        'J\'ai prêté',
                        Icons.call_made,
                        LoanType.given,
                        AppTheme.warning,
                      ),
                    ),
                    Expanded(
                      child: _buildTypeButton(
                        'J\'ai emprunté',
                        Icons.call_received,
                        LoanType.received,
                        AppTheme.accent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Info banner
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: typeColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(isGiven ? Icons.call_made : Icons.call_received,
                        color: typeColor, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isGiven
                            ? 'Vous avez prêté de l\'argent à quelqu\'un'
                            : 'Quelqu\'un vous a prêté de l\'argent',
                        style: GoogleFonts.outfit(
                            fontSize: 13, color: AppTheme.textSecondary),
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
                    fontSize: 14, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                style: GoogleFonts.outfit(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Colors.white),
                decoration: InputDecoration(
                  hintText: '0',
                  hintStyle: GoogleFonts.outfit(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textMuted),
                  suffixText: 'FCFA',
                  suffixStyle:
                      GoogleFonts.outfit(fontSize: 16, color: AppTheme.textMuted),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Montant requis';
                  final n = v.replaceAll(',', '.').replaceAll(' ', '');
                  if (double.tryParse(n) == null) return 'Montant invalide';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Person name
              TextFormField(
                controller: _personController,
                style: GoogleFonts.outfit(color: Colors.white),
                decoration: InputDecoration(
                  labelText: isGiven ? 'Prêté à (nom)' : 'Emprunté auprès de (nom)',
                  prefixIcon:
                      const Icon(Icons.person_outline, color: AppTheme.primaryTeal),
                ),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Nom requis' : null,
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
                            fontSize: 15, color: Colors.white),
                      ),
                      const Spacer(),
                      const Icon(Icons.chevron_right, color: AppTheme.textMuted),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Note
              TextFormField(
                controller: _noteController,
                maxLines: 2,
                style: GoogleFonts.outfit(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Note (optionnel)',
                  prefixIcon:
                      Icon(Icons.note, color: AppTheme.primaryTeal),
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
                    isGiven ? 'Enregistrer le prêt' : 'Enregistrer l\'emprunt',
                    style: GoogleFonts.outfit(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: typeColor,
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
      String label, IconData icon, LoanType type, Color color) {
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
            Icon(icon, size: 20, color: selected ? color : AppTheme.textMuted),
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
