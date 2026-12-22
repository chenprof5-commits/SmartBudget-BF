import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';
import 'security_service.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  UserModel? _currentUser;
  bool _isLoading = false;

  UserModel? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isLoading => _isLoading;

  Future<void> initialize() async {
    _isLoading = true;
    final firebaseUser = _auth.currentUser;
    if (firebaseUser != null) {
      await _loadUserFromFirestore(firebaseUser.uid);
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadUserFromFirestore(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        _currentUser = UserModel.fromMap(doc.data()!);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[AuthService] Erreur chargement user Firestore: $e');
      }
    }
  }

  Future<String?> register({
    required String name,
    required String email,
    required String password,
    double monthlyBudget = 30000,
    bool consentAccepted = false,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = SecurityService.sanitizeText(name, maxLength: 80);
    if (cleanName.isEmpty) {
      return 'Veuillez renseigner un nom valide.';
    }
    if (!SecurityService.isValidEmail(cleanEmail)) {
      return 'Email invalide';
    }
    final pwdError = SecurityService.validatePasswordStrength(password);
    if (pwdError != null) {
      return pwdError;
    }
    final safeBudget =
        SecurityService.isValidAmount(monthlyBudget) ? monthlyBudget : 30000.0;

    _isLoading = true;
    notifyListeners();
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final uid = credential.user!.uid;
      final now = DateTime.now();
      final user = UserModel(
        uid: uid,
        name: cleanName,
        email: cleanEmail,
        monthlyBudget: safeBudget,
        consentAccepted: consentAccepted,
        consentAcceptedAt: consentAccepted ? now : null,
      );
      await _db.collection('users').doc(uid).set(user.toMap());
      _currentUser = user;
      _isLoading = false;
      notifyListeners();
      return null; // succès
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return _mapFirebaseError(e.code);
    } catch (_) {
      _isLoading = false;
      notifyListeners();
      return 'Erreur lors de l\'inscription. Veuillez réessayer.';
    }
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!SecurityService.isValidEmail(cleanEmail) || password.isEmpty) {
      return 'Email ou mot de passe incorrect';
    }
    _isLoading = true;
    notifyListeners();
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      await _loadUserFromFirestore(credential.user!.uid);
      _isLoading = false;
      notifyListeners();
      return null; // succès
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return _mapFirebaseError(e.code);
    } catch (_) {
      _isLoading = false;
      notifyListeners();
      return 'Erreur de connexion. Veuillez réessayer.';
    }
  }

  /// Retourne `null` en cas de succès, `''` si l'utilisateur annule, ou un message d'erreur.
  Future<String?> signInWithGoogle() async {
    _isLoading = true;
    notifyListeners();
    try {
      UserCredential credential;
      if (kIsWeb) {
        credential = await _auth.signInWithPopup(GoogleAuthProvider());
      } else {
        final googleUser = await GoogleSignIn().signIn();
        if (googleUser == null) {
          _isLoading = false;
          notifyListeners();
          return '';
        }
        final googleAuth = await googleUser.authentication;
        final oauthCredential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        credential = await _auth.signInWithCredential(oauthCredential);
      }

      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        _isLoading = false;
        notifyListeners();
        return 'Impossible de récupérer le compte Google.';
      }

      await _loadUserFromFirestore(firebaseUser.uid);
      if (_currentUser == null) {
        final now = DateTime.now();
        final newUser = UserModel(
          uid: firebaseUser.uid,
          name: (firebaseUser.displayName?.trim().isNotEmpty ?? false)
              ? firebaseUser.displayName!.trim()
              : (firebaseUser.email?.split('@').first ?? 'Utilisateur'),
          email: firebaseUser.email ?? '',
          monthlyBudget: 30000,
          consentAccepted: true,
          consentAcceptedAt: now,
        );
        await _db.collection('users').doc(firebaseUser.uid).set(newUser.toMap());
        _currentUser = newUser;
      }

      _isLoading = false;
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return _mapFirebaseError(e.code);
    } catch (_) {
      _isLoading = false;
      notifyListeners();
      return 'Erreur de connexion Google. Veuillez réessayer.';
    }
  }

  Future<void> logout() async {
    try {
      if (!kIsWeb) {
        await GoogleSignIn().signOut();
      }
    } catch (_) {}
    await _auth.signOut();
    _currentUser = null;
    notifyListeners();
  }

  Future<void> updateUser(UserModel user) async {
    try {
      await _db.collection('users').doc(user.uid).update(user.toMap());
      _currentUser = user;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[AuthService] Erreur mise à jour user: $e');
      }
    }
  }

  String _mapFirebaseError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Impossible de créer le compte avec cet email';
      case 'invalid-email':
        return 'Email invalide';
      case 'weak-password':
        return 'Mot de passe trop faible (min. 8 caractères avec lettres et chiffres)';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email ou mot de passe incorrect';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez plus tard.';
      case 'network-request-failed':
        return 'Pas de connexion internet';
      default:
        return 'Erreur d\'authentification. Veuillez réessayer.';
    }
  }
}
