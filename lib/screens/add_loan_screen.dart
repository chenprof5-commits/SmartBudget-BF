import 'package:flutter/material.dart';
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
                    'Nouveau prêt / dette',
                    style: AppTheme.headlineMd(
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(width: 40),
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
              // Type Switcher (J'ai prêté / J'ai emprunté)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: AppTheme.cardDecoration(context),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildTypeTab(
                        label: 'J\'ai prêté',
                        icon: Icons.call_made_rounded,
                        type: LoanType.given,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _buildTypeTab(
                        label: 'J\'ai emprunté',
                        icon: Icons.call_received_rounded,
                        type: LoanType.received,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  isGiven
                      ? 'Tu as prêté de l\'argent à quelqu\'un qui devra te rembourser.'
                      : 'Quelqu\'un t\'a prêté de l\'argent que tu devras rembourser.',
                  style: AppTheme.bodySm(color: AppTheme.textMuted(context)),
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
                              final n =
                                  v.replaceAll(',', '.').replaceAll(' ', '');
                              final parsed = double.tryParse(n);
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

              // Carte Personne, Date & Note
              Container(
                padding: const EdgeInsets.all(AppTheme.cardPadding),
                decoration: AppTheme.cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Personne concernée',
                      style: AppTheme.labelMd(
                          color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _personController,
                      textCapitalization: TextCapitalization.words,
                      style:
                          AppTheme.bodyMd(color: AppTheme.textPrimary(context)),
                      decoration: const InputDecoration(
                        hintText: 'Ex. : Aminata Kaboré',
                        prefixIcon: Icon(Icons.person_outline_rounded,
                            color: AppTheme.vertBourse, size: 20),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Nom requis' : null,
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
                      textCapitalization: TextCapitalization.sentences,
                      style:
                          AppTheme.bodyMd(color: AppTheme.textPrimary(context)),
                      decoration: const InputDecoration(
                        hintText: 'Ex. : Dépannage ticket resto ou transport...',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Bouton Enregistrer
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    isGiven ? 'Enregistrer le prêt' : 'Enregistrer la dette',
                    style: AppTheme.labelLg(color: AppTheme.blancPur),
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
    required LoanType type,
  }) {
    final selected = _type == type;
    return GestureDetector(
      onTap: () => setState(() => _type = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppTheme.vertBourse : Colors.transparent,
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
