class UserModel {
  final String uid;
  final String name;
  final String email;
  final double monthlyBudget;
  final double alertThreshold; // percentage (0-100)
  final DateTime createdAt;
  final bool consentAccepted;
  final DateTime? consentAcceptedAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.monthlyBudget = 30000,
    this.alertThreshold = 80,
    DateTime? createdAt,
    this.consentAccepted = false,
    this.consentAcceptedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'monthlyBudget': monthlyBudget,
      'alertThreshold': alertThreshold,
      'createdAt': createdAt.toIso8601String(),
      'consentAccepted': consentAccepted,
      'consentAcceptedAt': consentAcceptedAt?.toIso8601String(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] as String,
      name: map['name'] as String,
      email: map['email'] as String,
      monthlyBudget: ((map['monthlyBudget'] ?? 30000) as num).toDouble(),
      alertThreshold: ((map['alertThreshold'] ?? 80) as num).toDouble(),
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
      consentAccepted: map['consentAccepted'] as bool? ?? false,
      consentAcceptedAt: map['consentAcceptedAt'] != null
          ? DateTime.parse(map['consentAcceptedAt'] as String)
          : null,
    );
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    double? monthlyBudget,
    double? alertThreshold,
    DateTime? createdAt,
    bool? consentAccepted,
    DateTime? consentAcceptedAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      alertThreshold: alertThreshold ?? this.alertThreshold,
      createdAt: createdAt ?? this.createdAt,
      consentAccepted: consentAccepted ?? this.consentAccepted,
      consentAcceptedAt: consentAcceptedAt ?? this.consentAcceptedAt,
    );
  }
}
