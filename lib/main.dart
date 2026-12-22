import 'dart:async';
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
import 'services/security_service.dart';
import 'screens/auth_flow_screen.dart';
import 'screens/home_screen.dart';
import 'package:flutter/foundation.dart';

/// Version des données. Incrémenter = efface les anciennes données au prochain lancement.
const String _kDataVersion = 'v2.0';
const String _kSealedVersionKey = 'app_data_version_sealed';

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

/// Écran d'erreur neutre : empêche tout affichage de code, stack trace ou
/// message d'exception Flutter en cas d'erreur de rendu.
Widget buildSafeErrorWidget(FlutterErrorDetails _) {
  return const Material(
    color: AppTheme.cremePapier,
    child: Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.shield_outlined,
              size: 48,
              color: AppTheme.vertBourse,
            ),
            SizedBox(height: 16),
            Text(
              'Une erreur inattendue est survenue',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.encreExpresso,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Veuillez relancer SmartBudget BF. Aucune donnée sensible n\'a été exposée.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF5C544B),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

void _configureSafeErrorHandling() {
  ErrorWidget.builder = buildSafeErrorWidget;

  FlutterError.onError = (FlutterErrorDetails details) {
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    return !kDebugMode;
  };
}

void main() {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    _configureSafeErrorHandling();

    final configIntact = SecurityService.verifyConfigIntegrity(
      expectedProjectId: 'smartbudget-cda9b',
      actualProjectId: _iosFirebaseOptions.projectId,
      expectedBundleId: 'com.smartbudgetbf.smartbudgetBf',
      actualBundleId: _iosFirebaseOptions.iosBundleId ?? '',
    );
    if (!configIntact && kReleaseMode) {
      runApp(const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: AppTheme.cremePapier,
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Vérification d\'intégrité échouée. Réinstallez SmartBudget BF depuis la source officielle.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ));
      return;
    }

    try {
      if (kIsWeb) {
        await Firebase.initializeApp(options: _webFirebaseOptions);
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        await Firebase.initializeApp(options: _iosFirebaseOptions);
      } else {
        await Firebase.initializeApp();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[SmartBudget] Erreur Firebase.initializeApp: $e');
      }
    }

    if (!kIsWeb) {
      try {
        await FirebaseAppCheck.instance.activate(
          androidProvider:
              kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
          appleProvider:
              kDebugMode ? AppleProvider.debug : AppleProvider.appAttest,
        );
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[SmartBudget] App Check init ignorée: $e');
        }
      }
    }

    await _migrateDataIfNeeded();
    try {
      await initializeDateFormatting('fr_FR', null);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[SmartBudget] Erreur initializeDateFormatting: $e');
      }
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
  }, (Object error, StackTrace stack) {
    if (kDebugMode) {
      debugPrint('[SmartBudget] Exception non gérée: $error');
    }
  });
}

Future<void> _migrateDataIfNeeded() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final sealed = prefs.getString(_kSealedVersionKey);
    final verified =
        sealed != null ? SecurityService.verifyAndUnseal(sealed) : null;
    final storedVersion = verified?['version'] as String?;

    if (storedVersion != _kDataVersion) {
      await prefs.clear();
      final newSealed = SecurityService.sealPayload({
        'version': _kDataVersion,
        'app': 'smartbudget_bf',
      });
      await prefs.setString(_kSealedVersionKey, newSealed);
    }
  } catch (e) {
    if (kDebugMode) {
      debugPrint('[SmartBudget] Erreur migration: $e');
    }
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

enum AppScreen { authFlow, home }

class _AppNavigatorState extends State<AppNavigator> {
  AppScreen _currentScreen = AppScreen.authFlow;
  bool _playSplash = true;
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
      if (kDebugMode) {
        debugPrint('[SmartBudget] Erreur chargement données: $e');
      }
    }
  }

  void _onAuthSuccess() async {
    await _loadUserData();
    if (mounted) setState(() => _currentScreen = AppScreen.home);
  }

  void _onLogout() async {
    await _auth.logout();
    _db.clear();
    if (mounted) {
      setState(() {
        _playSplash = false;
        _currentScreen = AppScreen.authFlow;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      transitionBuilder: (child, animation) {
        return FadeTransition(opacity: animation, child: child);
      },
      child: _buildCurrentScreen(),
    );
  }

  Widget _buildCurrentScreen() {
    switch (_currentScreen) {
      case AppScreen.authFlow:
        return AuthFlowScreen(
          key: ValueKey('authFlow_$_playSplash'),
          authService: _auth,
          playSplash: _playSplash,
          onAuthSuccess: _onAuthSuccess,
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
