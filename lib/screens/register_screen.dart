import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  final AuthService authService;
  final VoidCallback onRegisterSuccess;
  final VoidCallback onGoToLogin;

  const RegisterScreen({
    super.key,
    required this.authService,
    required this.onRegisterSuccess,
    required this.onGoToLogin,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _budgetController = TextEditingController(text: '30000');
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;
  bool _consentAccepted = false;
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  Future<void> _showConsentDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.privacy_tip_outlined, color: AppTheme.primaryTeal, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Politique de confidentialité',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _contractSection('📋 Données collectées', [
                '• Nom complet et adresse e-mail',
                '• Budget mensuel défini par l\'utilisateur',
                '• Transactions (dépenses, revenus, prêts)',
                '• Catégories et objectifs d\'épargne',
                '• Date et heure de création du compte',
              ]),
              const SizedBox(height: 12),
              _contractSection('🎯 Finalité de l\'utilisation', [
                '• Fournir le service de gestion budgétaire',
                '• Générer des rapports et statistiques personnalisés',
                '• Alimenter l\'assistant IA budgétaire',
                '• Améliorer l\'application et l\'expérience utilisateur',
                '• Assurer la sécurité et la continuité du service',
              ]),
              const SizedBox(height: 12),
              _contractSection('🔒 Stockage & Sécurité', [
                '• Données stockées sur Firebase (Google Cloud)',
                '• Authentification sécurisée par Firebase Auth',
                '• Chaque utilisateur accède uniquement à ses propres données',
                '• Aucune donnée financière sensible (numéros de carte, etc.) n\'est collectée',
              ]),
              const SizedBox(height: 12),
              _contractSection('⚖️ Vos droits', [
                '• Droit d\'accès à vos données depuis l\'application',
                '• Droit de suppression de votre compte et données',
                '• Droit de modification de vos informations personnelles',
                '• Droit de retrait du consentement à tout moment',
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.primaryTeal.withValues(alpha: 0.3)),
                ),
                child: Text(
                  'En acceptant, vous consentez à ce que SmartBudget BF collecte et traite vos données personnelles conformément à cette politique. Ce consentement est enregistré avec la date et l\'heure d\'acceptation.',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Fermer', style: GoogleFonts.outfit(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => _consentAccepted = true);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryTeal),
            child: Text('J\'accepte', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _contractSection(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.outfit(
            color: AppTheme.primaryLight,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 6),
        ...items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Text(
            item,
            style: GoogleFonts.outfit(
              fontSize: 12,
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
          ),
        )),
      ],
    );
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_consentAccepted) {
      setState(() => _errorMessage =
          'Vous devez lire et accepter la politique de confidentialité.');
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final budget = double.tryParse(_budgetController.text) ?? 30000;
    final error = await widget.authService.register(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      monthlyBudget: budget,
      consentAccepted: true,
    );
    if (mounted) {
      setState(() => _isLoading = false);
      if (error == null) {
        widget.onRegisterSuccess();
      } else {
        setState(() => _errorMessage = error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0A1628),
              AppTheme.bgDark,
              Color(0xFF0D2137),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),
                    // Logo
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: AppTheme.accentGradient,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryTeal.withValues(alpha: 0.4),
                            blurRadius: 25,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.person_add,
                        size: 40,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Créer un compte',
                      style: GoogleFonts.outfit(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Commencez à gérer votre budget',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 30),

                    // Form
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: AppTheme.glassDecoration,
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _nameController,
                              style: GoogleFonts.outfit(color: Colors.white),
                              decoration: const InputDecoration(
                                labelText: 'Nom complet',
                                prefixIcon: Icon(Icons.person_outline,
                                    color: AppTheme.primaryTeal),
                              ),
                              validator: (v) => v == null || v.isEmpty
                                  ? 'Champ requis'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: GoogleFonts.outfit(color: Colors.white),
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                prefixIcon: Icon(Icons.email_outlined,
                                    color: AppTheme.primaryTeal),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return 'Champ requis';
                                if (!v.contains('@')) return 'Email invalide';
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: GoogleFonts.outfit(color: Colors.white),
                              decoration: InputDecoration(
                                labelText: 'Mot de passe',
                                prefixIcon: const Icon(Icons.lock_outline,
                                    color: AppTheme.primaryTeal),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                    color: AppTheme.textMuted,
                                  ),
                                  onPressed: () => setState(
                                      () => _obscurePassword = !_obscurePassword),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return 'Champ requis';
                                if (v.length < 6) return 'Min. 6 caractères';
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _confirmPasswordController,
                              obscureText: true,
                              style: GoogleFonts.outfit(color: Colors.white),
                              decoration: const InputDecoration(
                                labelText: 'Confirmer le mot de passe',
                                prefixIcon: Icon(Icons.lock_outline,
                                    color: AppTheme.primaryTeal),
                              ),
                              validator: (v) {
                                if (v != _passwordController.text) {
                                  return 'Les mots de passe ne correspondent pas';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _budgetController,
                              keyboardType: TextInputType.number,
                              style: GoogleFonts.outfit(color: Colors.white),
                              decoration: const InputDecoration(
                                labelText: 'Budget mensuel (FCFA)',
                                prefixIcon: Icon(Icons.account_balance_wallet,
                                    color: AppTheme.primaryTeal),
                                hintText: 'Ex: 30000',
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return 'Champ requis';
                                if (double.tryParse(v) == null) return 'Montant invalide';
                                return null;
                              },
                            ),
                            const SizedBox(height: 18),

                            // ── Consentement ──
                            Container(
                              decoration: BoxDecoration(
                                color: _consentAccepted
                                    ? AppTheme.primaryTeal.withValues(alpha: 0.08)
                                    : AppTheme.bgCardLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _consentAccepted
                                      ? AppTheme.primaryTeal.withValues(alpha: 0.5)
                                      : Colors.transparent,
                                ),
                              ),
                              child: CheckboxListTile(
                                value: _consentAccepted,
                                onChanged: (val) {
                                  if (val == true) {
                                    _showConsentDialog();
                                  } else {
                                    setState(() => _consentAccepted = false);
                                  }
                                },
                                activeColor: AppTheme.primaryTeal,
                                checkColor: Colors.white,
                                controlAffinity: ListTileControlAffinity.leading,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                                title: GestureDetector(
                                  onTap: _showConsentDialog,
                                  child: RichText(
                                    text: TextSpan(
                                      style: GoogleFonts.outfit(
                                        fontSize: 12.5,
                                        color: AppTheme.textSecondary,
                                      ),
                                      children: [
                                        const TextSpan(text: 'J\'ai lu et j\'accepte la '),
                                        TextSpan(
                                          text: 'politique de confidentialité',
                                          style: GoogleFonts.outfit(
                                            fontSize: 12.5,
                                            color: AppTheme.primaryTeal,
                                            fontWeight: FontWeight.w600,
                                            decoration: TextDecoration.underline,
                                            decorationColor: AppTheme.primaryTeal,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            if (_errorMessage != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppTheme.danger.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.error_outline,
                                          color: AppTheme.danger, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(_errorMessage!,
                                            style: GoogleFonts.outfit(
                                                color: AppTheme.danger, fontSize: 13)),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            const SizedBox(height: 24),

                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _register,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _consentAccepted
                                      ? AppTheme.primaryTeal
                                      : AppTheme.textMuted.withValues(alpha: 0.3),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        'S\'inscrire',
                                        style: GoogleFonts.outfit(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Déjà un compte ? ',
                          style: GoogleFonts.outfit(color: AppTheme.textSecondary),
                        ),
                        GestureDetector(
                          onTap: widget.onGoToLogin,
                          child: Text(
                            'Se connecter',
                            style: GoogleFonts.outfit(
                              color: AppTheme.primaryTeal,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
