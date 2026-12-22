import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/user_model.dart';
import '../models/transaction_model.dart';
import '../models/loan_model.dart';
import '../models/category_model.dart';
import '../models/goal_model.dart';
import 'security_service.dart';

class DatabaseService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();

  List<TransactionModel> _transactions = [];
  List<LoanModel> _loans = [];
  List<CategoryModel> _customCategories = [];
  List<GoalModel> _goals = [];
  UserModel? _currentUser;
  bool _budgetAlertTriggered = false;
  bool _isLoading = false;

  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  List<LoanModel> get loans => List.unmodifiable(_loans);
  List<CategoryModel> get customCategories => List.unmodifiable(_customCategories);
  List<GoalModel> get goals => List.unmodifiable(_goals);
  UserModel? get currentUser => _currentUser;
  bool get budgetAlertTriggered => _budgetAlertTriggered;
  bool get isLoading => _isLoading;

  /// Toutes les catégories (défaut + personnalisées)
  List<CategoryModel> get allCategories =>
      [...CategoryModel.defaultCategories, ..._customCategories];

  /// Catégories racines seulement (sans parent)
  List<CategoryModel> get rootCategories =>
      CategoryModel.getRootCategories(allCategories);

  /// Sous-catégories d'un parent donné
  List<CategoryModel> getSubcategoriesOf(String parentId) =>
      CategoryModel.getSubcategories(parentId, allCategories);

  /// Vérifie si une catégorie a des sous-catégories
  bool categoryHasChildren(String id) =>
      CategoryModel.hasSubcategories(id, allCategories);

  // ──── Référence Firestore ────

  CollectionReference _col(String uid, String sub) =>
      _firestore.collection('users').doc(uid).collection(sub);

  // ──── User ────

  Future<void> loadUser(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        _currentUser = UserModel.fromMap(doc.data()!);
      }
      notifyListeners();
    } catch (e) {
      debugPrint('[DB] loadUser error: $e');
    }
  }

  void setUser(UserModel user) {
    _currentUser = user;
    notifyListeners();
  }

  Future<void> saveUser(UserModel user) async {
    try {
      await _firestore.collection('users').doc(user.uid).set(user.toMap());
      _currentUser = user;
      notifyListeners();
    } catch (e) {
      debugPrint('[DB] saveUser error: $e');
    }
  }

  Future<void> updateBudget(double newBudget) async {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(monthlyBudget: newBudget);
      await saveUser(_currentUser!);
    }
  }

  Future<void> updateAlertThreshold(double threshold) async {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(alertThreshold: threshold);
      await saveUser(_currentUser!);
    }
  }

  // ──── Transactions ────

  Future<void> loadTransactions(String uid) async {
    try {
      final snap = await _col(uid, 'transactions')
          .orderBy('date', descending: true)
          .get();
      _transactions = snap.docs
          .map((d) => TransactionModel.fromMap(d.data() as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('[DB] loadTransactions error: $e');
      _transactions = [];
      notifyListeners();
    }
  }

  Future<void> addTransaction(TransactionModel transaction) async {
    if (!SecurityService.isValidAmount(transaction.amount)) return;
    _budgetAlertTriggered = false;
    final id = _uuid.v4();
    final cleanTitle = SecurityService.sanitizeText(transaction.title, maxLength: 100);
    final cleanNote = transaction.note != null
        ? SecurityService.sanitizeText(transaction.note!, maxLength: 250)
        : null;
    final t = TransactionModel(
      id: id,
      title: cleanTitle.isEmpty ? 'Transaction' : cleanTitle,
      amount: transaction.amount,
      categoryId: SecurityService.sanitizeText(transaction.categoryId, maxLength: 50),
      type: transaction.type,
      date: transaction.date,
      note: cleanNote,
    );
    _transactions.insert(0, t);
    _transactions.sort((a, b) => b.date.compareTo(a.date));

    if (_currentUser != null) {
      try {
        final payload = t.toMap();
        payload['integrityHash'] = SecurityService.transactionIntegrityHash(
          id: t.id,
          title: t.title,
          amount: t.amount,
          categoryId: t.categoryId,
          type: t.type.name,
          date: t.date,
        );
        await _col(_currentUser!.uid, 'transactions').doc(id).set(payload);
      } catch (e) {
        debugPrint('[DB] addTransaction error: $e');
      }
    }

    if (transaction.type == TransactionType.expense && isOverBudgetThreshold()) {
      _budgetAlertTriggered = true;
    }
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    _transactions.removeWhere((t) => t.id == id);
    if (_currentUser != null) {
      try {
        await _col(_currentUser!.uid, 'transactions').doc(id).delete();
      } catch (e) {
        debugPrint('[DB] deleteTransaction error: $e');
      }
    }
    notifyListeners();
  }

  Future<void> updateTransaction(TransactionModel updated) async {
    final index = _transactions.indexWhere((t) => t.id == updated.id);
    if (index != -1) {
      _transactions[index] = updated;
      _transactions.sort((a, b) => b.date.compareTo(a.date));
      if (_currentUser != null) {
        try {
          await _col(_currentUser!.uid, 'transactions')
              .doc(updated.id)
              .set(updated.toMap());
        } catch (e) {
          debugPrint('[DB] updateTransaction error: $e');
        }
      }
      notifyListeners();
    }
  }

  // ──── Loans ────

  Future<void> loadLoans(String uid) async {
    try {
      final snap = await _col(uid, 'loans')
          .orderBy('date', descending: true)
          .get();
      _loans = snap.docs
          .map((d) => LoanModel.fromMap(d.data() as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('[DB] loadLoans error: $e');
      _loans = [];
      notifyListeners();
    }
  }

  Future<void> addLoan(LoanModel loan) async {
    final id = _uuid.v4();
    final l = LoanModel(
      id: id,
      type: loan.type,
      personName: loan.personName,
      amount: loan.amount,
      date: loan.date,
      isRepaid: false,
      note: loan.note,
    );
    _loans.insert(0, l);
    if (_currentUser != null) {
      try {
        await _col(_currentUser!.uid, 'loans').doc(id).set(l.toMap());
      } catch (e) {
        debugPrint('[DB] addLoan error: $e');
      }
    }
    notifyListeners();
  }

  Future<void> deleteLoan(String id) async {
    _loans.removeWhere((l) => l.id == id);
    if (_currentUser != null) {
      try {
        await _col(_currentUser!.uid, 'loans').doc(id).delete();
      } catch (e) {
        debugPrint('[DB] deleteLoan error: $e');
      }
    }
    notifyListeners();
  }

  Future<void> markLoanRepaid(String id) async {
    final index = _loans.indexWhere((l) => l.id == id);
    if (index != -1) {
      _loans[index] = _loans[index].copyWith(isRepaid: true);
      if (_currentUser != null) {
        try {
          await _col(_currentUser!.uid, 'loans')
              .doc(id)
              .update({'isRepaid': true});
        } catch (e) {
          debugPrint('[DB] markLoanRepaid error: $e');
        }
      }
      notifyListeners();
    }
  }

  // ──── Custom Categories ────

  Future<void> loadCategories(String uid) async {
    try {
      final snap = await _col(uid, 'categories').get();
      _customCategories = snap.docs
          .map((d) => CategoryModel.fromMap(d.data() as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('[DB] loadCategories error: $e');
      _customCategories = [];
      notifyListeners();
    }
  }

  Future<void> addCategory(CategoryModel category) async {
    // Utiliser l'ID fourni si non vide, sinon générer un UUID
    final id = category.id.isNotEmpty ? category.id : _uuid.v4();
    final newCat = CategoryModel(
      id: id,
      name: category.name,
      icon: category.icon,
      color: category.color,
      isCustom: true,
    );
    // Éviter les doublons
    if (_customCategories.any((c) => c.id == id)) return;
    _customCategories.add(newCat);
    if (_currentUser != null) {
      try {
        await _col(_currentUser!.uid, 'categories').doc(id).set(newCat.toMap());
      } catch (e) {
        debugPrint('[DB] addCategory error: $e');
      }
    }
    notifyListeners();
  }

  Future<void> deleteCategory(String id) async {
    _customCategories.removeWhere((c) => c.id == id);
    // Supprimer aussi les transactions liées à cette catégorie
    final txsToDelete = _transactions.where((t) => t.categoryId == id).toList();
    _transactions.removeWhere((t) => t.categoryId == id);
    if (_currentUser != null) {
      try {
        await _col(_currentUser!.uid, 'categories').doc(id).delete();
        // Supprimer les transactions liées dans Firestore
        for (final tx in txsToDelete) {
          await _col(_currentUser!.uid, 'transactions').doc(tx.id).delete();
        }
      } catch (e) {
        debugPrint('[DB] deleteCategory error: $e');
      }
    }
    notifyListeners();
  }

  // ──── Goals ────

  Future<void> loadGoals(String uid) async {
    try {
      final snap = await _col(uid, 'goals')
          .orderBy('deadline')
          .get();
      _goals = snap.docs
          .map((d) => GoalModel.fromMap(d.data() as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('[DB] loadGoals error: $e');
      _goals = [];
      notifyListeners();
    }
  }

  Future<void> addGoal(GoalModel goal) async {
    final id = _uuid.v4();
    final newGoal = GoalModel(
      id: id,
      title: goal.title,
      targetAmount: goal.targetAmount,
      currentAmount: goal.currentAmount,
      deadline: goal.deadline,
    );
    _goals.add(newGoal);
    if (_currentUser != null) {
      try {
        await _col(_currentUser!.uid, 'goals').doc(id).set(newGoal.toMap());
      } catch (e) {
        debugPrint('[DB] addGoal error: $e');
      }
    }
    notifyListeners();
  }

  Future<void> addAmountToGoal(String goalId, double amount) async {
    if (!SecurityService.isValidAmount(amount)) return;
    final index = _goals.indexWhere((g) => g.id == goalId);
    if (index == -1) return;
    final goal = _goals[index];
    final updated = goal.copyWith(
      currentAmount: goal.currentAmount + amount,
      isCompleted: (goal.currentAmount + amount) >= goal.targetAmount,
    );
    _goals[index] = updated;

    // Créer une transaction d'épargne liée
    final savingsTx = TransactionModel(
      id: '',
      title: 'Épargne: ${goal.title}',
      amount: amount,
      date: DateTime.now(),
      categoryId: 'epargne',
      type: TransactionType.expense,
    );
    await addTransaction(savingsTx);

    if (_currentUser != null) {
      try {
        await _col(_currentUser!.uid, 'goals').doc(goalId).update({
          'currentAmount': updated.currentAmount,
          'isCompleted': updated.isCompleted,
        });
      } catch (e) {
        debugPrint('[DB] addAmountToGoal error: $e');
      }
    }
    notifyListeners();
  }

  Future<void> deleteGoal(String id) async {
    _goals.removeWhere((g) => g.id == id);
    if (_currentUser != null) {
      try {
        await _col(_currentUser!.uid, 'goals').doc(id).delete();
      } catch (e) {
        debugPrint('[DB] deleteGoal error: $e');
      }
    }
    notifyListeners();
  }

  // ──── Queries ────

  List<TransactionModel> getTransactionsForMonth(int year, int month) {
    return _transactions
        .where((t) => t.date.year == year && t.date.month == month)
        .toList();
  }

  double getTotalExpensesForMonth(int year, int month) {
    return getTransactionsForMonth(year, month)
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double getTotalIncomeForMonth(int year, int month) {
    return getTransactionsForMonth(year, month)
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double getBalanceForMonth(int year, int month) {
    return getTotalIncomeForMonth(year, month) -
        getTotalExpensesForMonth(year, month);
  }

  double getBudgetRemaining() {
    final now = DateTime.now();
    final expenses = getTotalExpensesForMonth(now.year, now.month);
    return (_currentUser?.monthlyBudget ?? 0) - expenses;
  }

  Map<String, double> getExpensesByCategory(int year, int month) {
    final map = <String, double>{};
    for (final t in getTransactionsForMonth(year, month)) {
      if (t.type == TransactionType.expense) {
        map[t.categoryId] = (map[t.categoryId] ?? 0) + t.amount;
      }
    }
    return map;
  }

  List<double> getMonthlyExpensesHistory(int count) {
    final now = DateTime.now();
    final result = <double>[];
    for (int i = count - 1; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i);
      result.add(getTotalExpensesForMonth(date.year, date.month));
    }
    return result;
  }

  double getBudgetUsagePercent() {
    if (_currentUser == null || _currentUser!.monthlyBudget <= 0) return 0;
    final now = DateTime.now();
    final expenses = getTotalExpensesForMonth(now.year, now.month);
    return (expenses / _currentUser!.monthlyBudget * 100).clamp(0, 200);
  }

  bool isOverBudgetThreshold() {
    if (_currentUser == null) return false;
    return getBudgetUsagePercent() >= _currentUser!.alertThreshold;
  }

  double getTotalLentOut() {
    return _loans
        .where((l) => l.type == LoanType.given && !l.isRepaid)
        .fold(0.0, (sum, l) => sum + l.amount);
  }

  double getTotalBorrowed() {
    return _loans
        .where((l) => l.type == LoanType.received && !l.isRepaid)
        .fold(0.0, (sum, l) => sum + l.amount);
  }

  List<LoanModel> getActiveLoans() {
    return _loans.where((l) => !l.isRepaid).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  List<GoalModel> getActiveGoals() =>
      _goals.where((g) => !g.isCompleted).toList();

  /// Total de l'épargne mise de côté dans les objectifs
  double getTotalGoalSavings() {
    return _goals.fold(0.0, (sum, g) => sum + g.currentAmount);
  }

  /// Retourne les dépenses totales par semaine pour un mois donné.
  /// La liste a toujours 4 éléments (semaines 1 à 4).
  /// La semaine 1 = jours 1-7, semaine 2 = 8-14, semaine 3 = 15-21, semaine 4 = 22-fin.
  List<double> getWeeklyExpensesForMonth(int year, int month) {
    final txs = getTransactionsForMonth(year, month)
        .where((t) => t.type == TransactionType.expense)
        .toList();

    final weeks = [0.0, 0.0, 0.0, 0.0];
    for (final t in txs) {
      final day = t.date.day;
      if (day <= 7) {
        weeks[0] += t.amount;
      } else if (day <= 14) {
        weeks[1] += t.amount;
      } else if (day <= 21) {
        weeks[2] += t.amount;
      } else {
        weeks[3] += t.amount;
      }
    }
    return weeks;
  }

  void clear() {
    _transactions = [];
    _loans = [];
    _customCategories = [];
    _goals = [];
    _currentUser = null;
    _budgetAlertTriggered = false;
    notifyListeners();
  }
}
