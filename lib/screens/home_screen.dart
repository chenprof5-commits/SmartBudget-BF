import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';
import 'dashboard_screen.dart';
import 'transactions_screen.dart';
import 'add_transaction_screen.dart';
import 'add_goal_screen.dart';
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
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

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
      AppTheme.showSnackBar(
        context,
        'Alerte budget : tu as atteint ${percent.toStringAsFixed(0)} % de ton budget mensuel.',
        isWarning: true,
      );
    }
  }

  Future<void> _openAddTransaction() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(db: widget.db),
      ),
    );
    if (result == true && mounted) {
      AppTheme.showSnackBar(context, 'Transaction enregistrée');
    }
  }

  Future<void> _openAddGoal() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddGoalScreen(db: widget.db),
      ),
    );
    if (result == true && mounted) {
      AppTheme.showSnackBar(context, 'Objectif créé');
    }
  }

  void _navigate(int index) {
    setState(() => _currentIndex = index);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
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
        key: _scaffoldKey,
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
                  horizontal: AppTheme.pageMargin,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Bouton menu encadré 40x40
                    AppTheme.iconBoxButton(
                      context: context,
                      icon: Icons.menu_rounded,
                      tooltip: 'Ouvrir le menu',
                      onTap: () => _scaffoldKey.currentState?.openDrawer(),
                    ),

                    // Titre de marque SmartBudget BF
                    AppTheme.brandTitle(context),

                    // Bouton notifications 40x40 avec badge Ocre
                    ListenableBuilder(
                      listenable: widget.db,
                      builder: (_, __) {
                        final isOver = widget.db.isOverBudgetThreshold();
                        final activeLoans = widget.db.getActiveLoans().length;
                        final alertCount =
                            (isOver ? 1 : 0) + (activeLoans > 0 ? 1 : 0);

                        return AppTheme.iconBoxButton(
                          context: context,
                          icon: Icons.notifications_outlined,
                          tooltip: 'Alertes & notifications',
                          onTap: () => _showNotificationsSheet(context),
                          badge: alertCount > 0
                              ? Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 19,
                                    minHeight: 19,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 5, vertical: 2),
                                  decoration: const BoxDecoration(
                                    color: AppTheme.ocreEnergie,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '$alertCount',
                                      style: AppTheme.badgeSm(
                                        color: AppTheme.encreExpresso,
                                      ).copyWith(fontSize: 10),
                                    ),
                                  ),
                                )
                              : null,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        drawer: _buildDrawer(),
        body: IndexedStack(
          index: _currentIndex,
          children: [
            DashboardScreen(
              db: widget.db,
              onNavigateTab: (index) => setState(() => _currentIndex = index),
            ),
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
        floatingActionButton: _currentIndex <= 4
            ? Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppTheme.ocreEnergie,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.encreExpresso.withValues(alpha: 0.22),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    onTap: _currentIndex == 4
                        ? _openAddGoal
                        : _openAddTransaction,
                    child: const Icon(
                      Icons.add_rounded,
                      size: 28,
                      color: AppTheme.encreExpresso,
                    ),
                  ),
                ),
              )
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      ),
    );
  }

  Widget _buildDrawer() {
    final user = widget.db.currentUser;
    return Drawer(
      width: 288,
      backgroundColor: AppTheme.card(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Header du Drawer (Logo + Nom + Email + Fermer)
              Container(
                padding: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppTheme.border(context)),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppTheme.surface(context),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        border: Border.all(color: AppTheme.border(context)),
                      ),
                      child: Image.asset(
                        'images/SmartBudget bf logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? 'Étudiant',
                            style: AppTheme.titleMd(
                              color: AppTheme.textPrimary(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            user?.email ?? '',
                            style: AppTheme.bodySm(
                              color: AppTheme.textMuted(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppTheme.textMuted(context),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Sections de navigation
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDrawerSection('PRINCIPAL', [
                        _DrawerItem(
                          icon: Icons.dashboard_outlined,
                          label: 'Tableau de bord',
                          index: 0,
                        ),
                        _DrawerItem(
                          icon: Icons.receipt_long_outlined,
                          label: 'Transactions',
                          index: 1,
                        ),
                        _DrawerItem(
                          icon: Icons.picture_as_pdf_outlined,
                          label: 'Rapport PDF',
                          index: 2,
                        ),
                        _DrawerItem(
                          icon: Icons.person_outline_rounded,
                          label: 'Mon Profil',
                          index: 3,
                        ),
                      ]),
                      const SizedBox(height: 20),
                      _buildDrawerSection('OUTILS', [
                        _DrawerItem(
                          icon: Icons.savings_outlined,
                          label: 'Objectifs d\'épargne',
                          index: 4,
                        ),
                        _DrawerItem(
                          icon: Icons.auto_awesome_rounded,
                          label: 'Conseiller Financier IA',
                          index: 5,
                          accentIconColor: AppTheme.ocreEnergie,
                        ),
                      ]),
                    ],
                  ),
                ),
              ),

              // Bouton Se déconnecter en bas
              Container(
                padding: const EdgeInsets.only(top: 12),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: AppTheme.border(context)),
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  onTap: _confirmLogout,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 11),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.logout_rounded,
                          color: AppTheme.rougeAlerte,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Se déconnecter',
                          style: AppTheme.labelLg(color: AppTheme.rougeAlerte),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerSection(String title, List<_DrawerItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Text(
            title,
            style: AppTheme.badgeSm(color: AppTheme.textMuted(context)),
          ),
        ),
        ...items.map(_buildDrawerTile),
      ],
    );
  }

  Widget _buildDrawerTile(_DrawerItem item) {
    final isSelected = _currentIndex == item.index;
    final fg = isSelected
        ? AppTheme.greenPillFg(context)
        : AppTheme.textPrimary(context);
    final iconColor = isSelected
        ? AppTheme.greenPillFg(context)
        : (item.accentIconColor ?? AppTheme.textMuted(context));

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: isSelected ? AppTheme.greenPillBg(context) : Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          onTap: () => _navigate(item.index),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(item.icon, size: 20, color: iconColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.label,
                    style: AppTheme.labelLg(color: fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    Navigator.pop(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Se déconnecter ?',
          style: AppTheme.headlineMd(color: AppTheme.textPrimary(context)),
        ),
        content: Text(
          'Tu pourras te reconnecter à tout moment pour retrouver ton budget.',
          style: AppTheme.bodyMd(color: AppTheme.textMuted(context)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Annuler',
              style: AppTheme.labelLg(color: AppTheme.textMuted(context)),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.rougeAlerte,
            ),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
    );
    if (confirm == true) widget.onLogout();
  }

  void _showNotificationsSheet(BuildContext context) {
    final isOver = widget.db.isOverBudgetThreshold();
    final percent = widget.db.getBudgetUsagePercent();
    final activeLoans = widget.db.getActiveLoans();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.border(context),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Alertes & suivi',
              style: AppTheme.headlineMd(color: AppTheme.textPrimary(context)),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isOver
                    ? AppTheme.ocrePillBg(context)
                    : AppTheme.greenPillBg(context),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Row(
                children: [
                  Icon(
                    isOver
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline_rounded,
                    color: isOver
                        ? AppTheme.ocrePillFg(context)
                        : AppTheme.greenPillFg(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isOver
                          ? 'Attention : tu as utilisé ${percent.toStringAsFixed(0)} % de ton budget mensuel.'
                          : 'Tout roule ! Tu es à ${percent.toStringAsFixed(0)} % de ton budget mensuel.',
                      style: AppTheme.bodyMd(
                        color: isOver
                            ? AppTheme.ocrePillFg(context)
                            : AppTheme.greenPillFg(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (activeLoans.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: AppTheme.cardDecoration(
                  context,
                  radius: AppTheme.radiusMd,
                  backgroundColor: AppTheme.surface(context),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.handshake_outlined,
                      color: AppTheme.vertBourse,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${activeLoans.length} prêt${activeLoans.length > 1 ? 's' : ''} ou dette${activeLoans.length > 1 ? 's' : ''} en cours de suivi.',
                        style: AppTheme.bodyMd(
                            color: AppTheme.textPrimary(context)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
  final Color? accentIconColor;

  _DrawerItem({
    required this.icon,
    required this.label,
    required this.index,
    this.accentIconColor,
  });
}
