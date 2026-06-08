import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme/app_theme.dart';
import 'services/auth_service.dart';
import 'services/database_service.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'package:flutter/foundation.dart';

/// Version des données. Incrémenter = efface les anciennes données au prochain lancement.
const String _kDataVersion = 'v2.0';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  //await FirebaseAppCheck.instance.activate(
    //androidProvider: kDebugMode
      //  ? AndroidProvider.debug
       // : AndroidProvider.playIntegrity,
 // );

  // 🔑 TEMPORAIRE — récupère le token debug
  if (kDebugMode) {
    try {
      final token = await FirebaseAppCheck.instance.getToken(true);
      debugPrint('🔑 APP CHECK TOKEN: $token');
    } catch (e) {
      debugPrint('❌ APP CHECK ERREUR: $e');
    }
  }

  // Migration : efface les données de l'ancienne version si nécessaire
  // Migration : efface les données de l'ancienne version si nécessaire
  await _migrateDataIfNeeded();
  await initializeDateFormatting('fr_FR', null);
  runApp(const SmartBudgetApp());
}

/// Efface le SharedPreferences si la version stockée ne correspond pas
/// à [_kDataVersion]. Permet de repartir proprement après une refonte.
Future<void> _migrateDataIfNeeded() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('app_data_version');
    if (stored != _kDataVersion) {
      debugPrint('[SmartBudget] Migration $stored → $_kDataVersion : effacement des données');
      await prefs.clear();
      await prefs.setString('app_data_version', _kDataVersion);
    }
  } catch (e) {
    debugPrint('[SmartBudget] Erreur migration: $e');
  }
}

class SmartBudgetApp extends StatelessWidget {
  const SmartBudgetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>(create: (_) => AuthService()),
        ChangeNotifierProvider<DatabaseService>(
            create: (_) => DatabaseService()),
      ],
      child: MaterialApp(
        title: 'SmartBudget BF',
        theme: AppTheme.darkTheme,
        debugShowCheckedModeBanner: false,
        home: const AppNavigator(),
      ),
    );
  }
}

class AppNavigator extends StatefulWidget {
  const AppNavigator({super.key});

  @override
  State<AppNavigator> createState() => _AppNavigatorState();
}

enum AppScreen { splash, login, register, home }

class _AppNavigatorState extends State<AppNavigator> {
  AppScreen _currentScreen = AppScreen.splash;
  // Références stockées une seule fois — évite context.read() dans build()
  late AuthService _auth;
  late DatabaseService _db;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _auth = context.read<AuthService>();
    _db = context.read<DatabaseService>();
  }

  // ──── Chargement données après authentification ────

  Future<void> _loadUserData() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      _db.setUser(user);
      await _db.loadUser(user.uid);
      await _db.loadTransactions(user.uid);
      await _db.loadLoans(user.uid);
      await _db.loadCategories(user.uid);
      await _db.loadGoals(user.uid);
      if (_db.currentUser == null) {
        await _db.saveUser(user);
      }
    } catch (e) {
      debugPrint('[SmartBudget] Erreur chargement données: $e');
    }
  }

  void _onSplashComplete() {
    final auth = context.read<AuthService>();
    if (auth.isLoggedIn) {
      // FIX : try-catch explicite pour éviter l'écran noir en cas d'erreur
      _loadUserData().then((_) {
        if (mounted) setState(() => _currentScreen = AppScreen.home);
      }).catchError((Object e) {
        debugPrint('[SmartBudget] Erreur splash → login: $e');
        if (mounted) setState(() => _currentScreen = AppScreen.login);
      });
    } else {
      setState(() => _currentScreen = AppScreen.login);
    }
  }

  void _onLoginSuccess() async {
    await _loadUserData();
    if (mounted) setState(() => _currentScreen = AppScreen.home);
  }

  void _onLogout() async {
    await _auth.logout();
    _db.clear();
    if (mounted) setState(() => _currentScreen = AppScreen.login);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      transitionBuilder: (child, animation) {
        return FadeTransition(opacity: animation, child: child);
      },
      child: _buildCurrentScreen(),
    );
  }

  Widget _buildCurrentScreen() {
    switch (_currentScreen) {
      case AppScreen.splash:
        return SplashScreen(
          key: const ValueKey('splash'),
          onComplete: _onSplashComplete,
        );
      case AppScreen.login:
        return LoginScreen(
          key: const ValueKey('login'),
          authService: _auth,
          onLoginSuccess: _onLoginSuccess,
          onGoToRegister: () =>
              setState(() => _currentScreen = AppScreen.register),
        );
      case AppScreen.register:
        return RegisterScreen(
          key: const ValueKey('register'),
          authService: _auth,
          onRegisterSuccess: _onLoginSuccess,
          onGoToLogin: () =>
              setState(() => _currentScreen = AppScreen.login),
        );
      case AppScreen.home:
        return HomeScreen(
          key: const ValueKey('home'),
          db: _db,
          authService: _auth,
          onLogout: _onLogout,
        );
    }
  }
}
