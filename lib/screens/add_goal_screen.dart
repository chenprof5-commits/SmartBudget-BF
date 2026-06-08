import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../models/goal_model.dart';

class AddGoalScreen extends StatefulWidget {
  final DatabaseService db;
  const AddGoalScreen({super.key, required this.db});

  @override
  State<AddGoalScreen> createState() => _AddGoalScreenState();
}

class _AddGoalScreenState extends State<AddGoalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _targetController = TextEditingController();
  final _initialController = TextEditingController(text: '0');
  DateTime _deadline = DateTime.now().add(const Duration(days: 30));

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _initialController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppTheme.primaryTeal,
            onPrimary: Colors.white,
            surface: AppTheme.bgCard,
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (date != null) setState(() => _deadline = date);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final target = double.tryParse(
        _targetController.text.replaceAll(',', '.').replaceAll(' ', ''));
    final initial = double.tryParse(
        _initialController.text.replaceAll(',', '.').replaceAll(' ', '')) ?? 0;
    if (target == null || target <= 0) return;

    await widget.db.addGoal(GoalModel(
      id: '',
      title: _titleController.text.trim(),
      targetAmount: target,
      currentAmount: initial.clamp(0, target),
      deadline: _deadline,
    ));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('Nouvel objectif', style: GoogleFonts.outfit()),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 70, height: 70,
                  decoration: BoxDecoration(
                    gradient: AppTheme.accentGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(
                      color: AppTheme.primaryTeal.withValues(alpha: 0.3),
                      blurRadius: 16, offset: const Offset(0, 6),
                    )],
                  ),
                  child: const Icon(Icons.flag, color: Colors.white, size: 34),
                ),
              ),
              const SizedBox(height: 28),
              TextFormField(
                controller: _titleController,
                style: GoogleFonts.outfit(color: Colors.white),
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nom de l\'objectif',
                  hintText: 'Ex: Téléphone, Voyage, Frais scolaires...',
                  prefixIcon: Icon(Icons.edit, color: AppTheme.primaryTeal),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Champ requis' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _targetController,
                keyboardType: TextInputType.number,
                style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Montant cible (FCFA)',
                  hintText: '15 000',
                  hintStyle: GoogleFonts.outfit(fontSize: 24, color: AppTheme.textMuted, fontWeight: FontWeight.w700),
                  prefixIcon: const Icon(Icons.savings, color: AppTheme.primaryTeal),
                  suffixText: 'FCFA',
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Champ requis';
                  final n = double.tryParse(v.replaceAll(',', '.').replaceAll(' ', ''));
                  if (n == null || n <= 0) return 'Montant invalide';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _initialController,
                keyboardType: TextInputType.number,
                style: GoogleFonts.outfit(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Déjà épargné (optionnel)',
                  prefixIcon: Icon(Icons.account_balance_wallet, color: AppTheme.accent),
                  suffixText: 'FCFA',
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: _pickDeadline,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.bgCardLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.event, color: AppTheme.primaryTeal),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Date limite', style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.textMuted)),
                          Text(
                            DateFormat('dd MMMM yyyy', 'fr_FR').format(_deadline),
                            style: GoogleFonts.outfit(fontSize: 15, color: Colors.white, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryTeal.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'dans ${_deadline.difference(DateTime.now()).inDays}j',
                          style: GoogleFonts.outfit(fontSize: 12, color: AppTheme.primaryTeal, fontWeight: FontWeight.w500),
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppTheme.textMuted),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity, height: 54,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check),
                  label: Text('Créer l\'objectif', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryTeal,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
