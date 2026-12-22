import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/security_service.dart';
import '../widgets/google_logo_icon.dart';

/// Écran unifié Splash → Connexion ↔ Inscription avec animations fluides :
/// 1. Intro logo au centre puis apparition horizontale de « SmartBudget BF »
/// 2. Glissement du logo en haut à gauche + vague dégradée animée + montée du formulaire arrondi
/// 3. Morphing continu Connexion ↔ Inscription (fond, vague, titre, champs et bouton)
class AuthFlowScreen extends StatefulWidget {
  final AuthService authService;
  final VoidCallback onAuthSuccess;
  final bool playSplash;

  const AuthFlowScreen({
    super.key,
    required this.authService,
    required this.onAuthSuccess,
    this.playSplash = true,
  });

  @override
  State<AuthFlowScreen> createState() => _AuthFlowScreenState();
}

class _AuthFlowScreenState extends State<AuthFlowScreen>
    with TickerProviderStateMixin {
  // Contrôleurs d'animation
  late final AnimationController _splashController;
  late final AnimationController _revealController;
  late final AnimationController _modeController;
  late final AnimationController _waveDriftController;

  // Animations Splash
  late final Animation<double> _logoPop;
  late final Animation<double> _wordmarkReveal;

  // Animations Transition Splash -> Auth
  late final Animation<double> _heroProgress;
  late final Animation<double> _sheetSlide;
  late final Animation<double> _headerFade;
  late final Animation<double> _fieldsStagger1;
  late final Animation<double> _fieldsStagger2;
  late final Animation<double> _fieldsStagger3;

  // Animation Morphing Login (0.0) <-> Register (1.0)
  late final Animation<double> _modeCurve;

  // État formulaire
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _budgetController = TextEditingController(text: '30000');

  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _consentAccepted = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    _splashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _modeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _waveDriftController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);

    _logoPop = Tween<double>(begin: 0.45, end: 1.0).animate(
      CurvedAnimation(
        parent: _splashController,
        curve: const Interval(0.0, 0.52, curve: Curves.easeOutBack),
      ),
    );
    _wordmarkReveal = CurvedAnimation(
      parent: _splashController,
      curve: const Interval(0.42, 1.0, curve: Curves.easeOutCubic),
    );

    _heroProgress = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.0, 0.72, curve: Curves.easeInOutCubic),
    );
    _sheetSlide = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.14, 0.86, curve: Curves.easeOutCubic),
    );
    _headerFade = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.35, 0.90, curve: Curves.easeOut),
    );
    _fieldsStagger1 = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.45, 0.88, curve: Curves.easeOutCubic),
    );
    _fieldsStagger2 = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.56, 0.95, curve: Curves.easeOutCubic),
    );
    _fieldsStagger3 = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.66, 1.0, curve: Curves.easeOutCubic),
    );

    _modeCurve = CurvedAnimation(
      parent: _modeController,
      curve: Curves.easeInOutCubic,
    );

    if (widget.playSplash) {
      _runSplashSequence();
    } else {
      _splashController.value = 1.0;
      _revealController.forward();
    }
  }

  Future<void> _runSplashSequence() async {
    _splashController.forward();
    try {
      await Future.wait([
        Future.delayed(const Duration(milliseconds: 1650)),
        widget.authService.initialize(),
      ]);
    } catch (_) {
      // Ne rien afficher de technique
    }
    if (!mounted) return;
    if (widget.authService.isLoggedIn) {
      widget.onAuthSuccess();
      return;
    }
    _revealController.forward();
  }

  @override
  void dispose() {
    _splashController.dispose();
    _revealController.dispose();
    _modeController.dispose();
    _waveDriftController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _toggleMode() {
    FocusScope.of(context).unfocus();
    setState(() {
      _isRegister = !_isRegister;
      _errorMessage = null;
    });
    if (_isRegister) {
      _modeController.forward();
    } else {
      _modeController.reverse();
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (_isRegister && !_consentAccepted) {
      setState(() {
        _errorMessage =
            'Tu dois lire et accepter la politique de confidentialité.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    String? error;
    if (_isRegister) {
      final budget = double.tryParse(
            _budgetController.text.replaceAll(' ', '').replaceAll(',', '.'),
          ) ??
          30000;
      error = await widget.authService.register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        monthlyBudget: budget,
        consentAccepted: true,
      );
    } else {
      error = await widget.authService.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
    if (error == null) {
      widget.onAuthSuccess();
    } else {
      setState(() => _errorMessage = error);
    }
  }

  Future<void> _signInWithGoogle() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final error = await widget.authService.signInWithGoogle();
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (error == null) {
      widget.onAuthSuccess();
    } else if (error.isNotEmpty) {
      setState(() => _errorMessage = error);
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
          'Contacte l\'administrateur ou réinitialise ton mot de passe depuis l\'adresse e-mail associée à ton compte SmartBudget BF.',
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
              _policySection(context, 'Données collectées', [
                '• Nom complet et adresse e-mail',
                '• Budget mensuel défini par l\'utilisateur',
                '• Transactions (dépenses, revenus, prêts)',
                '• Catégories et objectifs d\'épargne',
              ]),
              const SizedBox(height: 12),
              _policySection(context, 'Sécurité & Confidentialité', [
                '• Stockage chiffré et protégé sur Firebase',
                '• Authentification sécurisée par Firebase Auth',
                '• Accès strictement limité à ton propre compte',
                '• Aucune donnée bancaire sensible collectée',
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.greenPillBg(context),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Text(
                  'En acceptant, tu consens à ce que SmartBudget BF traite tes données conformément à cette politique.',
                  style: AppTheme.bodySm(color: AppTheme.greenPillFg(context)),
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

  Widget _policySection(
      BuildContext context, String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTheme.labelLg(color: AppTheme.vertBourse)),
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

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screenH = media.size.height;
    final topPad = media.padding.top;
    final isDark = AppTheme.isDark(context);
    final sheetBg = isDark ? AppTheme.darkSurfaceContainer : AppTheme.blancPur;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppTheme.vertBourse,
        resizeToAvoidBottomInset: true,
        body: AnimatedBuilder(
          animation: Listenable.merge([
            _splashController,
            _revealController,
            _modeController,
            _waveDriftController,
          ]),
          builder: (context, _) {
            final reveal = _heroProgress.value;
            final mode = _modeCurve.value;
            final drift = _waveDriftController.value;

            // Couleur de fond animée :
            // Splash = Vert Bourse -> Login = Encre Expresso profond -> Register = Vert Bourse vibrant
            final authBg = Color.lerp(
              const Color(0xFF141C18), // Nuit forêt profonde (Login)
              AppTheme.vertBourse, // Vert Bourse vibrant (Register)
              mode,
            )!;
            final bgColor = Color.lerp(AppTheme.vertBourse, authBg, reveal)!;

            // Hauteur dynamique du header (plus compact sur Register pour laisser place aux champs)
            final targetHeaderHeight =
                lerpDouble(screenH * 0.30, screenH * 0.23, mode)!
                    .clamp(175.0, 265.0);

            // Position & échelle du logo : centre -> haut gauche
            final logoAlignY = lerpDouble(0.0, -1.0, reveal)!;
            final logoAlignX = lerpDouble(0.0, -1.0, reveal)!;
            final logoScale = lerpDouble(1.0, 0.72, reveal)!;

            return Stack(
              children: [
                // 1. Fond animé + vague dégradée organique
                Positioned.fill(
                  child: Container(
                    color: bgColor,
                    child: CustomPaint(
                      painter: _AuthWavePainter(
                        reveal: reveal,
                        mode: mode,
                        drift: drift,
                      ),
                    ),
                  ),
                ),

                // 2. Logo + "SmartBudget BF" qui glisse du centre vers le haut gauche
                Positioned.fill(
                  child: SafeArea(
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: lerpDouble(0, 22, reveal)!,
                        top: lerpDouble(0, 14, reveal)!,
                      ),
                      child: Align(
                        alignment: Alignment(logoAlignX, logoAlignY),
                        child: Transform.scale(
                          scale: _logoPop.value * logoScale,
                          alignment: Alignment.lerp(
                            Alignment.center,
                            Alignment.topLeft,
                            reveal,
                          )!,
                          child: _buildBrandMark(),
                        ),
                      ),
                    ),
                  ),
                ),

                // 3. Contenu Auth (Titre dans le header + Sheet blanc qui monte)
                if (reveal > 0.01)
                  Positioned.fill(
                    child: Column(
                      children: [
                        // Zone Header (Titre + Sous-titre)
                        SizedBox(
                          height: topPad + targetHeaderHeight,
                          width: double.infinity,
                          child: Padding(
                            padding: EdgeInsets.only(
                              top: topPad + 64,
                              left: 24,
                              right: 24,
                              bottom: 18,
                            ),
                            child: Align(
                              alignment: Alignment.bottomLeft,
                              child: Opacity(
                                opacity: _headerFade.value,
                                child: Transform.translate(
                                  offset: Offset(
                                    0,
                                    (1 - _headerFade.value) * 20,
                                  ),
                                  child: _buildAnimatedHeaderCopy(),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Feuille arrondie qui monte depuis le bas
                        Expanded(
                          child: FractionalTranslation(
                            translation: Offset(0, 1.0 - _sheetSlide.value),
                            child: Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 480),
                                child: Container(
                                  width: double.infinity,
                                  height: double.infinity,
                                  decoration: BoxDecoration(
                                    color: sheetBg,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(32),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.18),
                                        blurRadius: 32,
                                        offset: const Offset(0, -8),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(32),
                                    ),
                                    child: SingleChildScrollView(
                                      keyboardDismissBehavior:
                                          ScrollViewKeyboardDismissBehavior
                                              .onDrag,
                                      padding: const EdgeInsets.fromLTRB(
                                        24,
                                        28,
                                        24,
                                        28,
                                      ),
                                      child: Form(
                                        key: _formKey,
                                        child: _buildFormBody(context),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBrandMark() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppTheme.blancPur,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Image.asset(
            'images/SmartBudget bf logo.png',
            fit: BoxFit.contain,
          ),
        ),
        ClipRect(
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: _wordmarkReveal.value.clamp(0.0, 1.0),
            child: Opacity(
              opacity: _wordmarkReveal.value.clamp(0.0, 1.0),
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'SmartBudget',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        color: AppTheme.blancPur,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.ocreEnergie,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: const Text(
                        'BF',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.blancPur,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedHeaderCopy() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: Offset(0, _isRegister ? 0.25 : -0.25),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: Column(
        key: ValueKey(_isRegister),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _isRegister ? 'Créer un\ncompte' : 'Bon retour',
            style: const TextStyle(
              fontSize: 32,
              height: 1.12,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: AppTheme.blancPur,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isRegister
                ? 'Maîtrise ta bourse en quelques secondes.'
                : 'Reprends exactement là où tu t\'es arrêté.',
            style: TextStyle(
              fontSize: 14.5,
              color: AppTheme.blancPur.withValues(alpha: 0.82),
            ),
          ),
        ],
      ),
    );
  }

  Widget _staggered(Animation<double> anim, Widget child) {
    return Opacity(
      opacity: anim.value,
      child: Transform.translate(
        offset: Offset(0, (1 - anim.value) * 18),
        child: child,
      ),
    );
  }

  Widget _buildFormBody(BuildContext context) {
    final textPrimary = AppTheme.textPrimary(context);
    final textMuted = AppTheme.textMuted(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Champ Nom complet (expansion fluide en mode Inscription)
        _ExpandableSection(
          visible: _isRegister,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              style: AppTheme.bodyMd(color: textPrimary),
              decoration: _inputDecoration(
                context,
                hint: 'Nom complet',
                icon: Icons.person_outline_rounded,
              ),
              validator: (v) {
                if (!_isRegister) return null;
                if (v == null || v.trim().isEmpty) {
                  return 'Veuillez entrer votre nom complet';
                }
                return null;
              },
            ),
          ),
        ),

        // Champ E-mail
        _staggered(
          _fieldsStagger1,
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: AppTheme.bodyMd(color: textPrimary),
            decoration: _inputDecoration(
              context,
              hint: 'Adresse e-mail',
              icon: Icons.mail_outline_rounded,
            ),
            validator: (v) {
              if (v == null || !SecurityService.isValidEmail(v)) {
                return 'Adresse e-mail invalide';
              }
              return null;
            },
          ),
        ),
        const SizedBox(height: 14),

        // Champ Mot de passe
        _staggered(
          _fieldsStagger1,
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            style: AppTheme.bodyMd(color: textPrimary),
            decoration: _inputDecoration(
              context,
              hint: _isRegister ? 'Mot de passe (8+ car.)' : 'Mot de passe',
              icon: Icons.lock_outline_rounded,
              suffix: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: textMuted,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) {
                return 'Veuillez entrer votre mot de passe';
              }
              if (_isRegister) {
                return SecurityService.validatePasswordStrength(v);
              }
              return null;
            },
          ),
        ),

        // Lien Mot de passe oublié (mode Connexion uniquement)
        _ExpandableSection(
          visible: !_isRegister,
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _showForgotPasswordInfo,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              ),
              child: Text(
                'Mot de passe oublié ?',
                style: AppTheme.labelMd(color: AppTheme.vertBourse),
              ),
            ),
          ),
        ),

        // Champs supplémentaires Inscription : Confirmation + Budget + Consentement
        _ExpandableSection(
          visible: _isRegister,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 14),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirm,
                style: AppTheme.bodyMd(color: textPrimary),
                decoration: _inputDecoration(
                  context,
                  hint: 'Confirmer le mot de passe',
                  icon: Icons.lock_outline_rounded,
                  suffix: IconButton(
                    icon: Icon(
                      _obscureConfirm
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: textMuted,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                ),
                validator: (v) {
                  if (!_isRegister) return null;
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
                style: AppTheme.bodyMd(color: textPrimary, tabular: true),
                decoration: _inputDecoration(
                  context,
                  hint: 'Budget mensuel (ex: 30000)',
                  icon: Icons.payments_outlined,
                  suffix: Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        'FCFA',
                        style: AppTheme.labelMd(color: textMuted),
                      ),
                    ),
                  ),
                ),
                validator: (v) {
                  if (!_isRegister) return null;
                  final parsed = double.tryParse(
                    (v ?? '').replaceAll(' ', '').replaceAll(',', '.'),
                  );
                  if (parsed == null || !SecurityService.isValidAmount(parsed)) {
                    return 'Montant invalide';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: _consentAccepted
                      ? AppTheme.greenPillBg(context)
                      : AppTheme.surface(context),
                  borderRadius: BorderRadius.circular(14),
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
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  dense: true,
                  title: GestureDetector(
                    onTap: _showConsentDialog,
                    child: RichText(
                      text: TextSpan(
                        style: AppTheme.bodySm(color: textPrimary),
                        children: [
                          const TextSpan(text: 'J\'accepte la '),
                          TextSpan(
                            text: 'politique de confidentialité',
                            style: AppTheme.labelMd(color: AppTheme.vertBourse)
                                .copyWith(
                              decoration: TextDecoration.underline,
                              decorationColor: AppTheme.vertBourse,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Message d'erreur animé
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          child: _errorMessage == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.redPillBg(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.rougeAlerte.withValues(alpha: 0.35),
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
                ),
        ),

        const SizedBox(height: 18),

        // Bouton principal animé
        _staggered(
          _fieldsStagger2,
          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.vertBourse,
                foregroundColor: AppTheme.blancPur,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: AppTheme.blancPur,
                        strokeWidth: 2.3,
                      ),
                    )
                  : AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      child: Text(
                        _isRegister ? 'Créer un compte' : 'Se connecter',
                        key: ValueKey(_isRegister),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.blancPur,
                        ),
                      ),
                    ),
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Séparateur "ou continuer avec"
        _staggered(
          _fieldsStagger3,
          Column(
            children: [
              Row(
                children: [
                  Expanded(child: Divider(color: AppTheme.border(context))),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'ou continuer avec',
                      style: AppTheme.bodySm(color: textMuted),
                    ),
                  ),
                  Expanded(child: Divider(color: AppTheme.border(context))),
                ],
              ),
              const SizedBox(height: 16),

              // Bouton Google avec icône 4 couleurs officielle
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: _isLoading ? null : _signInWithGoogle,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppTheme.surface(context),
                    side: BorderSide(color: AppTheme.border(context)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const GoogleLogoIcon(size: 20),
                      const SizedBox(width: 12),
                      Text(
                        'Continuer avec Google',
                        style: AppTheme.labelLg(color: textPrimary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Bascule Connexion <-> Inscription
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                child: Row(
                  key: ValueKey(_isRegister),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isRegister
                          ? 'Déjà un compte ? '
                          : 'Nouveau sur SmartBudget BF ? ',
                      style: AppTheme.bodyMd(color: textMuted),
                    ),
                    GestureDetector(
                      onTap: _toggleMode,
                      child: Text(
                        _isRegister ? 'Se connecter' : 'S\'inscrire',
                        style: AppTheme.labelLg(color: AppTheme.vertBourse),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(
    BuildContext context, {
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppTheme.surface(context),
      prefixIcon: Icon(icon, color: AppTheme.vertBourse, size: 20),
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: AppTheme.border(context)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: AppTheme.border(context)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppTheme.vertBourse, width: 1.6),
      ),
    );
  }
}

/// Section qui s'ouvre et se referme fluidement lors du morphing Connexion ↔ Inscription
class _ExpandableSection extends StatelessWidget {
  final bool visible;
  final Widget child;

  const _ExpandableSection({required this.visible, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: visible ? 1.0 : 0.0,
        child: visible ? child : const SizedBox.shrink(),
      ),
    );
  }
}

/// Peintre de la vague organique dégradée en arrière-plan (inspiré de l'animation vidéo)
class _AuthWavePainter extends CustomPainter {
  final double reveal;
  final double mode;
  final double drift;

  _AuthWavePainter({
    required this.reveal,
    required this.mode,
    required this.drift,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shift = math.sin(drift * math.pi) * 18;

    // Ruban principal diagonal / courbé (Vert Bourse lumineux -> Ocre Énergie)
    final ribbonStart = Color.lerp(
      AppTheme.vertBourse.withValues(alpha: 0.75),
      const Color(0xFF1A8D59).withValues(alpha: 0.90),
      mode,
    )!;
    final ribbonEnd = Color.lerp(
      AppTheme.ocreEnergie.withValues(alpha: 0.55),
      AppTheme.vertProfond.withValues(alpha: 0.85),
      mode,
    )!;

    final wave1 = Path()
      ..moveTo(-w * 0.1, h * (0.28 - 0.12 * reveal) + shift)
      ..cubicTo(
        w * 0.30,
        h * (0.08 + 0.08 * mode) - shift,
        w * 0.65,
        h * (0.34 - 0.10 * mode) + shift,
        w * 1.15,
        h * (0.12 + 0.05 * mode),
      )
      ..lineTo(w * 1.15, h * 0.48)
      ..cubicTo(
        w * 0.72,
        h * (0.42 - 0.06 * mode),
        w * 0.35,
        h * (0.25 + 0.06 * mode),
        -w * 0.1,
        h * 0.44,
      )
      ..close();

    final paint1 = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [ribbonStart, ribbonEnd],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.55));
    canvas.drawPath(wave1, paint1);

    // Halo doux supérieur droit
    final glowCenter = Offset(
      w * (0.88 - 0.15 * mode),
      h * (0.08 + 0.04 * drift),
    );
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Color.lerp(
            AppTheme.ocreEnergie.withValues(alpha: 0.28),
            const Color(0xFF39C482).withValues(alpha: 0.32),
            mode,
          )!,
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: glowCenter, radius: w * 0.55));
    canvas.drawCircle(glowCenter, w * 0.55, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _AuthWavePainter oldDelegate) {
    return oldDelegate.reveal != reveal ||
        oldDelegate.mode != mode ||
        oldDelegate.drift != drift;
  }
}
