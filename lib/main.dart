import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

const FirebaseOptions _iosFirebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyCmefwF-TUa_rYq_rvu1ytNxMRZ5od3Rew',
  appId: '1:158356486634:ios:877659052f447c64211a93',
  messagingSenderId: '158356486634',
  projectId: 'smartbudget-cda9b',
  storageBucket: 'smartbudget-cda9b.firebasestorage.app',
  iosClientId:
      '158356486634-fs68cisahurlvmfroame474ba6ibmkek.apps.googleusercontent.com',
  iosBundleId: 'com.smartbudgetbf.smartbudgetBf',
);

final FirebaseOptions _webFirebaseOptions = FirebaseOptions(
  apiKey: _iosFirebaseOptions.apiKey,
  appId: _iosFirebaseOptions.appId,
  messagingSenderId: _iosFirebaseOptions.messagingSenderId,
  projectId: _iosFirebaseOptions.projectId,
  authDomain: '${_iosFirebaseOptions.projectId}.firebaseapp.com',
  storageBucket: _iosFirebaseOptions.storageBucket,
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    if (kIsWeb) {
      await Firebase.initializeApp(options: _webFirebaseOptions);
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      await Firebase.initializeApp(options: _iosFirebaseOptions);
    } else {
      await Firebase.initializeApp();
    }
  } catch (e) {
    debugPrint('[SmartBudget] Erreur Firebase.initializeApp: $e');
  }

  if (kDebugMode) {
    try {
      final token = await FirebaseAppCheck.instance.getToken(true);
      debugPrint('🔑 APP CHECK TOKEN: $token');
    } catch (e) {
      debugPrint('❌ APP CHECK ERREUR: $e');
    }
  }

  await _migrateDataIfNeeded();
  try {
    await initializeDateFormatting('fr_FR', null);
  } catch (e) {
    debugPrint('[SmartBudget] Erreur initializeDateFormatting: $e');
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppTheme.cremePapier,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const SmartBudgetApp());
}

Future<void> _migrateDataIfNeeded() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('app_data_version');
    if (stored != _kDataVersion) {
      debugPrint(
          '[SmartBudget] Migration $stored → $_kDataVersion : effacement des données');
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
        ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
        ChangeNotifierProvider<AuthService>(create: (_) => AuthService()),
        ChangeNotifierProvider<DatabaseService>(
            create: (_) => DatabaseService()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'SmartBudget BF',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            debugShowCheckedModeBanner: false,
            home: const AppNavigator(),
          );
        },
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
  late AuthService _auth;
  late DatabaseService _db;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _auth = context.read<AuthService>();
    _db = context.read<DatabaseService>();
  }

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
      duration: const Duration(milliseconds: 350),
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
          onGoToLogin: () => setState(() => _currentScreen = AppScreen.login),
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
