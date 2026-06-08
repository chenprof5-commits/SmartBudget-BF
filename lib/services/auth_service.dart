import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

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
      debugPrint('[AuthService] Erreur chargement user Firestore: $e');
    }
  }

  Future<String?> register({
    required String name,
    required String email,
    required String password,
    double monthlyBudget = 30000,
    bool consentAccepted = false,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final uid = credential.user!.uid;
      final now = DateTime.now();
      final user = UserModel(
        uid: uid,
        name: name,
        email: email,
        monthlyBudget: monthlyBudget,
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
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Erreur lors de l\'inscription: $e';
    }
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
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
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Erreur de connexion: $e';
    }
  }

  Future<void> logout() async {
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
      debugPrint('[AuthService] Erreur mise à jour user: $e');
    }
  }

  String _mapFirebaseError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Un compte avec cet email existe déjà';
      case 'invalid-email':
        return 'Email invalide';
      case 'weak-password':
        return 'Mot de passe trop faible (min. 6 caractères)';
      case 'user-not-found':
        return 'Email non trouvé';
      case 'wrong-password':
        return 'Mot de passe incorrect';
      case 'invalid-credential':
        return 'Email ou mot de passe incorrect';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez plus tard.';
      case 'network-request-failed':
        return 'Pas de connexion internet';
      default:
        return 'Erreur d\'authentification ($code)';
    }
  }
}
