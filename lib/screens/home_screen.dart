import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';
import 'dashboard_screen.dart';
import 'transactions_screen.dart';
import 'add_transaction_screen.dart';
import 'report_screen.dart';
import 'profile_screen.dart';
import 'goals_screen.dart';
import 'chatbot_screen.dart';

class HomeScreen extends StatefulWidget {
  final DatabaseService db;
  final AuthService authService;
  final VoidCallback onLogout;

  const HomeScreen({
    super.key,
    required this.db,
    required this.authService,
    required this.onLogout,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// 0=Dashboard, 1=Transactions, 2=Rapport, 3=Profil, 4=Objectifs, 5=Conseiller IA
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    widget.db.addListener(_onDbChanged);
  }

  @override
  void dispose() {
    widget.db.removeListener(_onDbChanged);
    super.dispose();
  }

  void _onDbChanged() {
    if (widget.db.budgetAlertTriggered && mounted) {
      final percent = widget.db.getBudgetUsagePercent();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '⚠️ Alerte budget ! Vous avez atteint ${percent.toStringAsFixed(0)}% de votre budget.',
                  style: GoogleFonts.outfit(fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: AppTheme.warning,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _openAddTransaction() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(db: widget.db),
      ),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Transaction ajoutée ✓', style: GoogleFonts.outfit()),
          backgroundColor: AppTheme.primaryTeal,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _navigate(int index) {
    setState(() => _currentIndex = index);
    Navigator.pop(context); // Close drawer
  }

  String _getTitle() {
    switch (_currentIndex) {
      case 0:
        return 'SmartBudget BF';
      case 1:
        return 'Transactions';
      case 2:
        return 'Rapport';
      case 3:
        return 'Mon Profil';
      case 4:
        return 'Objectifs d\'épargne';
      case 5:
        return 'Conseiller Financier IA';
      default:
        return 'SmartBudget BF';
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          setState(() => _currentIndex = 0);
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.bgDark,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(
            _getTitle(),
            style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          actions: [
            if (_currentIndex == 0)
              IconButton(
                icon: ListenableBuilder(
                  listenable: widget.db,
                  builder: (_, child) {
                    final isOver = widget.db.isOverBudgetThreshold();
                    return Stack(
                      children: [
                        const Icon(Icons.notifications_outlined),
                        if (isOver)
                          Positioned(
                            right: 0,
                            top: 0,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppTheme.danger,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                onPressed: () => _showNotificationsInfo(context),
              ),
          ],
        ),
        drawer: _buildDrawer(),
        body: IndexedStack(
          index: _currentIndex,
          children: [
            DashboardScreen(db: widget.db),
            TransactionsScreen(db: widget.db),
            ReportScreen(db: widget.db),
            ProfileScreen(
              db: widget.db,
              authService: widget.authService,
              onLogout: widget.onLogout,
            ),
            GoalsScreen(db: widget.db),
            ChatbotScreen(db: widget.db),
          ],
        ),
        floatingActionButton: _currentIndex <= 3
            ? FloatingActionButton(
                onPressed: _openAddTransaction,
                elevation: 6,
                backgroundColor: AppTheme.primaryTeal,
                child: const Icon(Icons.add, size: 28),
              )
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      ),
    );
  }

  Widget _buildDrawer() {
    final user = widget.db.currentUser;
    return Drawer(
      backgroundColor: AppTheme.bgCard,
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primaryTeal, AppTheme.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        user?.name.isNotEmpty == true
                            ? user!.name[0].toUpperCase()
                            : '?',
                        style: GoogleFonts.outfit(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user?.name ?? 'Utilisateur',
                    style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user?.email ?? '',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Navigation items
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildDrawerSection('PRINCIPAL', [
                      _DrawerItem(
                        icon: Icons.dashboard_rounded,
                        label: 'Tableau de bord',
                        index: 0,
                      ),
                      _DrawerItem(
                        icon: Icons.receipt_long,
                        label: 'Transactions',
                        index: 1,
                      ),
                      _DrawerItem(
                        icon: Icons.picture_as_pdf,
                        label: 'Rapport PDF',
                        index: 2,
                      ),
                      _DrawerItem(
                        icon: Icons.person,
                        label: 'Mon Profil',
                        index: 3,
                      ),
                    ]),
                    const Divider(
                        color: AppTheme.bgCardLight, height: 1, indent: 16, endIndent: 16),
                    const SizedBox(height: 8),
                    _buildDrawerSection('OUTILS', [
                      _DrawerItem(
                        icon: Icons.flag_rounded,
                        label: 'Objectifs d\'épargne',
                        index: 4,
                      ),
                      _DrawerItem(
                        icon: Icons.psychology,
                        label: 'Conseiller Financier IA',
                        index: 5,
                        color: AppTheme.accent,
                      ),
                    ]),
                  ],
                ),
              ),
            ),

            // Logout at bottom
            const Divider(color: AppTheme.bgCardLight, height: 1),
            ListTile(
              leading: const Icon(Icons.logout, color: AppTheme.danger),
              title: Text(
                'Se déconnecter',
                style: GoogleFonts.outfit(color: AppTheme.danger),
              ),
              onTap: () async {
                Navigator.pop(context);
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: AppTheme.bgCard,
                    title: Text('Déconnexion',
                        style: GoogleFonts.outfit(color: Colors.white)),
                    content: Text('Voulez-vous vous déconnecter ?',
                        style: GoogleFonts.outfit(color: AppTheme.textSecondary)),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text('Annuler',
                            style: GoogleFonts.outfit(color: AppTheme.textMuted)),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text('Déconnexion',
                            style: GoogleFonts.outfit(color: AppTheme.danger)),
                      ),
                    ],
                  ),
                );
                if (confirm == true) widget.onLogout();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerSection(String title, List<_DrawerItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Text(
            title,
            style: GoogleFonts.outfit(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMuted,
              letterSpacing: 1.2,
            ),
          ),
        ),
        ...items.map((item) => _buildDrawerTile(item)),
      ],
    );
  }

  Widget _buildDrawerTile(_DrawerItem item) {
    final isSelected = _currentIndex == item.index;
    final color = item.color ?? AppTheme.primaryTeal;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: isSelected ? color.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(
          item.icon,
          color: isSelected ? color : AppTheme.textMuted,
          size: 22,
        ),
        title: Text(
          item.label,
          style: GoogleFonts.outfit(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected ? color : AppTheme.textSecondary,
          ),
        ),
        trailing: isSelected
            ? Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              )
            : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: () => _navigate(item.index),
      ),
    );
  }

  void _showNotificationsInfo(BuildContext context) {
    final isOver = widget.db.isOverBudgetThreshold();
    final percent = widget.db.getBudgetUsagePercent();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.textMuted.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Notifications',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            if (isOver)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppTheme.warning.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber, color: AppTheme.warning),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Vous avez utilisé ${percent.toStringAsFixed(0)}% de votre budget mensuel !',
                        style:
                            GoogleFonts.outfit(color: AppTheme.textSecondary),
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.income.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: AppTheme.income),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tout va bien ! Vous êtes à ${percent.toStringAsFixed(0)}% de votre budget.',
                        style:
                            GoogleFonts.outfit(color: AppTheme.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem {
  final IconData icon;
  final String label;
  final int index;
  final Color? color;

  _DrawerItem({
    required this.icon,
    required this.label,
    required this.index,
    this.color,
  });
}
