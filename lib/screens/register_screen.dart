import 'package:flutter/material.dart';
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
  bool _obscureConfirm = true;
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
      duration: const Duration(milliseconds: 650),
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

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final error = await widget.authService.signInWithGoogle();
    if (mounted) {
      setState(() => _isLoading = false);
      if (error == null) {
        widget.onRegisterSuccess();
      } else if (error.isNotEmpty) {
        setState(() => _errorMessage = error);
      }
    }
  }

  Future<void> _showConsentDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.privacy_tip_outlined,
                color: AppTheme.vertBourse, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Politique de confidentialité',
                style: AppTheme.titleMd(color: AppTheme.textPrimary(context)),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _contractSection(context, 'Données collectées', [
                '• Nom complet et adresse e-mail',
                '• Budget mensuel défini par l\'utilisateur',
                '• Transactions (dépenses, revenus, prêts)',
                '• Catégories et objectifs d\'épargne',
                '• Date et heure de création du compte',
              ]),
              const SizedBox(height: 12),
              _contractSection(context, 'Finalité de l\'utilisation', [
                '• Fournir le service de gestion budgétaire',
                '• Générer des rapports et statistiques personnalisés',
                '• Alimenter l\'assistant IA budgétaire FinBot',
                '• Améliorer l\'application et l\'expérience utilisateur',
              ]),
              const SizedBox(height: 12),
              _contractSection(context, 'Stockage & Sécurité', [
                '• Données stockées sur Firebase (Google Cloud)',
                '• Authentification sécurisée par Firebase Auth',
                '• Chaque utilisateur accède uniquement à ses propres données',
                '• Aucune donnée bancaire sensible n\'est collectée',
              ]),
              const SizedBox(height: 12),
              _contractSection(context, 'Tes droits', [
                '• Droit d\'accès à tes données depuis l\'application',
                '• Droit de suppression de ton compte et tes données',
                '• Droit de modification de tes informations personnelles',
                '• Droit de retrait du consentement à tout moment',
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.greenPillBg(context),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Text(
                  'En acceptant, tu consens à ce que SmartBudget BF collecte et traite tes données conformément à cette politique.',
                  style: AppTheme.bodySm(
                    color: AppTheme.greenPillFg(context),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Fermer',
              style: AppTheme.labelLg(color: AppTheme.textMuted(context)),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => _consentAccepted = true);
              Navigator.pop(ctx);
            },
            child: const Text('J\'accepte'),
          ),
        ],
      ),
    );
  }

  Widget _contractSection(
      BuildContext context, String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTheme.labelLg(color: AppTheme.vertBourse),
        ),
        const SizedBox(height: 4),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(
              item,
              style: AppTheme.bodySm(color: AppTheme.textMuted(context)),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_consentAccepted) {
      setState(() => _errorMessage =
          'Tu dois lire et accepter la politique de confidentialité.');
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final budget = double.tryParse(
            _budgetController.text.replaceAll(' ', '').replaceAll(',', '.')) ??
        30000;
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
      backgroundColor: AppTheme.surface(context),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  children: [
                    // Logo 80x80 encadré
                    Container(
                      width: 80,
                      height: 80,
                      padding: const EdgeInsets.all(8),
                      decoration: AppTheme.cardDecoration(
                        context,
                        radius: AppTheme.radiusLg,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'images/SmartBudget bf logo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Créer un compte',
                      style: AppTheme.headlineLg(
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Commence à gérer ta bourse en moins de 5 minutes.',
                      style:
                          AppTheme.bodyMd(color: AppTheme.textMuted(context)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 22),

                    // Carte formulaire
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration(context),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _fieldLabel(context, 'Nom complet'),
                            TextFormField(
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              style: AppTheme.bodyMd(
                                  color: AppTheme.textPrimary(context)),
                              decoration: const InputDecoration(
                                hintText: 'Ex. : Aminata Kaboré',
                                prefixIcon: Icon(Icons.person_outline_rounded,
                                    color: AppTheme.vertBourse, size: 20),
                              ),
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Champ requis'
                                  : null,
                            ),
                            const SizedBox(height: 14),

                            _fieldLabel(context, 'Adresse e-mail'),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: AppTheme.bodyMd(
                                  color: AppTheme.textPrimary(context)),
                              decoration: const InputDecoration(
                                hintText: 'nom@exemple.bf',
                                prefixIcon: Icon(Icons.mail_outline_rounded,
                                    color: AppTheme.vertBourse, size: 20),
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Champ requis';
                                }
                                if (!v.contains('@')) return 'E-mail invalide';
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            _fieldLabel(context, 'Mot de passe'),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: AppTheme.bodyMd(
                                  color: AppTheme.textPrimary(context)),
                              decoration: InputDecoration(
                                hintText: 'Min. 6 caractères',
                                prefixIcon: const Icon(
                                    Icons.lock_outline_rounded,
                                    color: AppTheme.vertBourse,
                                    size: 20),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: AppTheme.textMuted(context),
                                    size: 20,
                                  ),
                                  onPressed: () => setState(() =>
                                      _obscurePassword = !_obscurePassword),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Champ requis';
                                }
                                if (v.length < 6) return 'Min. 6 caractères';
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            _fieldLabel(context, 'Confirmer le mot de passe'),
                            TextFormField(
                              controller: _confirmPasswordController,
                              obscureText: _obscureConfirm,
                              style: AppTheme.bodyMd(
                                  color: AppTheme.textPrimary(context)),
                              decoration: InputDecoration(
                                hintText: 'Répète ton mot de passe',
                                prefixIcon: const Icon(
                                    Icons.lock_outline_rounded,
                                    color: AppTheme.vertBourse,
                                    size: 20),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscureConfirm
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: AppTheme.textMuted(context),
                                    size: 20,
                                  ),
                                  onPressed: () => setState(() =>
                                      _obscureConfirm = !_obscureConfirm),
                                ),
                              ),
                              validator: (v) {
                                if (v != _passwordController.text) {
                                  return 'Les mots de passe ne correspondent pas';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            _fieldLabel(context, 'Budget mensuel (FCFA)'),
                            TextFormField(
                              controller: _budgetController,
                              keyboardType: TextInputType.number,
                              style: AppTheme.bodyMd(
                                color: AppTheme.textPrimary(context),
                                tabular: true,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Ex. : 30000',
                                prefixIcon: const Icon(Icons.payments_outlined,
                                    color: AppTheme.vertBourse, size: 20),
                                suffixText: 'FCFA',
                                suffixStyle: AppTheme.labelMd(
                                    color: AppTheme.textMuted(context)),
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Champ requis';
                                }
                                if (double.tryParse(v.replaceAll(' ', '')) ==
                                    null) {
                                  return 'Montant invalide';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Tu pourras le modifier à tout moment dans Mon Profil.',
                              style: AppTheme.bodySm(
                                  color: AppTheme.textMuted(context)),
                            ),
                            const SizedBox(height: 16),

                            // Consentement
                            Container(
                              decoration: BoxDecoration(
                                color: _consentAccepted
                                    ? AppTheme.greenPillBg(context)
                                    : AppTheme.surface(context),
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusMd),
                                border: Border.all(
                                  color: _consentAccepted
                                      ? AppTheme.vertBourse
                                      : AppTheme.border(context),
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
                                activeColor: AppTheme.vertBourse,
                                checkColor: AppTheme.blancPur,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                contentPadding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                dense: true,
                                title: GestureDetector(
                                  onTap: _showConsentDialog,
                                  child: RichText(
                                    text: TextSpan(
                                      style: AppTheme.bodySm(
                                        color: AppTheme.textPrimary(context),
                                      ),
                                      children: [
                                        const TextSpan(
                                            text: 'J\'ai lu et j\'accepte la '),
                                        TextSpan(
                                          text: 'politique de confidentialité',
                                          style: AppTheme.labelMd(
                                            color: AppTheme.vertBourse,
                                          ).copyWith(
                                            decoration:
                                                TextDecoration.underline,
                                            decorationColor:
                                                AppTheme.vertBourse,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            if (_errorMessage != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.redPillBg(context),
                                  borderRadius:
                                      BorderRadius.circular(AppTheme.radiusMd),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.error_outline_rounded,
                                        color: AppTheme.rougeAlerte, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _errorMessage!,
                                        style: AppTheme.bodySm(
                                          color: AppTheme.redPillFg(context),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 20),

                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _register,
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          color: AppTheme.blancPur,
                                          strokeWidth: 2.2,
                                        ),
                                      )
                                    : Text(
                                        'S\'inscrire',
                                        style: AppTheme.labelLg(
                                            color: AppTheme.blancPur),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            Row(
                              children: [
                                Expanded(
                                    child: Divider(
                                        color: AppTheme.border(context))),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  child: Text(
                                    'ou',
                                    style: AppTheme.bodySm(
                                        color: AppTheme.textMuted(context)),
                                  ),
                                ),
                                Expanded(
                                    child: Divider(
                                        color: AppTheme.border(context))),
                              ],
                            ),
                            const SizedBox(height: 16),

                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: OutlinedButton(
                                onPressed:
                                    _isLoading ? null : _signInWithGoogle,
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: AppTheme.surface(context),
                                  side: BorderSide(
                                      color: AppTheme.border(context)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                        AppTheme.radiusMd),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: AppTheme.card(context),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: AppTheme.border(context)),
                                      ),
                                      child: const Text(
                                        'G',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF4285F4),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Continuer avec Google',
                                      style: AppTheme.labelLg(
                                        color: AppTheme.textPrimary(context),
                                      ),
                                    ),
                                  ],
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
                          style: AppTheme.bodyMd(
                              color: AppTheme.textMuted(context)),
                        ),
                        GestureDetector(
                          onTap: widget.onGoToLogin,
                          child: Text(
                            'Se connecter',
                            style: AppTheme.labelLg(color: AppTheme.vertBourse),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: AppTheme.labelMd(color: AppTheme.textPrimary(context)),
      ),
    );
  }
}
