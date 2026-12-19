import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const SplashScreen({super.key, required this.onComplete});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _scaleAnimation = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutBack),
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.2, 0.85, curve: Curves.easeOut),
      ),
    );

    _controller.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.wait([
        Future.delayed(const Duration(milliseconds: 2200)),
        context.read<AuthService>().initialize(),
      ]).then((_) {
        if (mounted) widget.onComplete();
      }).catchError((Object e) {
        debugPrint('[SmartBudget] SplashScreen init error: $e');
        if (mounted) widget.onComplete();
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: AppTheme.surface(context),
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Pill statut hors-ligne en haut (Stitch)
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.greenPillBg(context),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_done_outlined,
                          size: 16,
                          color: AppTheme.greenPillFg(context),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'MODE HORS LIGNE PRÊT',
                          style: AppTheme.badgeSm(
                            color: AppTheme.greenPillFg(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(),

                // Carte Logo centrale 144x144
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    width: 144,
                    height: 144,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.card(context)
                          : const Color(0xFFF6F6F4),
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      border: Border.all(color: AppTheme.border(context)),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.encreExpresso.withValues(alpha: 0.06),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'images/SmartBudget bf logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // Titre + Badge BF + Slogan
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      AppTheme.brandTitle(context, fontSize: 28),
                      const SizedBox(height: 10),
                      Text(
                        'Maîtrise ta bourse, chaque jour.',
                        style: AppTheme.bodyLg(
                          color: AppTheme.textMuted(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 36),
                      const SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                          color: AppTheme.vertBourse,
                          strokeWidth: 2.6,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Pied de page
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Text(
                    'SmartBudget BF • Burkina Faso',
                    style: AppTheme.bodySm(color: AppTheme.textMuted(context)),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
