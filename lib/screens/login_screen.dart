import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  final AuthService authService;
  final VoidCallback onLoginSuccess;
  final VoidCallback onGoToRegister;

  const LoginScreen({
    super.key,
    required this.authService,
    required this.onLoginSuccess,
    required this.onGoToRegister,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final error = await widget.authService.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (mounted) {
      setState(() => _isLoading = false);
      if (error == null) {
        widget.onLoginSuccess();
      } else {
        setState(() => _errorMessage = error);
      }
    }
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
        widget.onLoginSuccess();
      } else if (error.isNotEmpty) {
        setState(() => _errorMessage = error);
      }
    }
  }

  void _showForgotPasswordInfo() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Mot de passe oublié ?',
          style: AppTheme.headlineMd(color: AppTheme.textPrimary(context)),
        ),
        content: Text(
          'Contacte l\'administrateur ou réinitialise ton mot de passe depuis ton espace e-mail associé à ton compte SmartBudget BF.',
          style: AppTheme.bodyMd(color: AppTheme.textMuted(context)),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface(context),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo 96x96 encadré
                    Container(
                      width: 96,
                      height: 96,
                      padding: const EdgeInsets.all(10),
                      decoration: AppTheme.cardDecoration(
                        context,
                        radius: AppTheme.radiusXl,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'images/SmartBudget bf logo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    AppTheme.brandTitle(context, fontSize: 24),
                    const SizedBox(height: 6),
                    Text(
                      'Gère ta bourse simplement, même hors ligne.',
                      style: AppTheme.bodyMd(color: AppTheme.textMuted(context)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),

                    // Carte formulaire
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: AppTheme.cardDecoration(context),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Connexion',
                              style: AppTheme.headlineMd(
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Adresse e-mail
                            Text(
                              'Adresse e-mail',
                              style: AppTheme.labelMd(
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: AppTheme.bodyMd(
                                color: AppTheme.textPrimary(context),
                              ),
                              decoration: const InputDecoration(
                                hintText: 'nom@exemple.bf',
                                prefixIcon: Icon(
                                  Icons.mail_outline_rounded,
                                  color: AppTheme.vertBourse,
                                  size: 20,
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Veuillez entrer votre adresse e-mail';
                                }
                                if (!v.contains('@')) {
                                  return 'Adresse e-mail invalide';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Mot de passe
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Mot de passe',
                                  style: AppTheme.labelMd(
                                    color: AppTheme.textPrimary(context),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: _showForgotPasswordInfo,
                                  child: Text(
                                    'Mot de passe oublié ?',
                                    style: AppTheme.labelMd(
                                      color: AppTheme.vertBourse,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: AppTheme.bodyMd(
                                color: AppTheme.textPrimary(context),
                              ),
                              decoration: InputDecoration(
                                hintText: '••••••••',
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                  color: AppTheme.vertBourse,
                                  size: 20,
                                ),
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
                                  return 'Veuillez entrer votre mot de passe';
                                }
                                return null;
                              },
                            ),

                            if (_errorMessage != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.redPillBg(context),
                                  borderRadius:
                                      BorderRadius.circular(AppTheme.radiusMd),
                                  border: Border.all(
                                    color: AppTheme.rougeAlerte
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      color: AppTheme.rougeAlerte,
                                      size: 18,
                                    ),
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

                            const SizedBox(height: 22),

                            // Bouton Se connecter
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _login,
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
                                        'Se connecter',
                                        style: AppTheme.labelLg(
                                            color: AppTheme.blancPur),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Séparateur ou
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

                            // Bouton Continuer avec Google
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

                    const SizedBox(height: 22),

                    // Lien inscription
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Pas encore de compte ? ',
                          style: AppTheme.bodyMd(
                              color: AppTheme.textMuted(context)),
                        ),
                        GestureDetector(
                          onTap: widget.onGoToRegister,
                          child: Text(
                            'S\'inscrire',
                            style: AppTheme.labelLg(color: AppTheme.vertBourse),
                          ),
                        ),
                      ],
                    ),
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
