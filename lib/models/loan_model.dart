enum LoanType { given, received } // given = vous avez prêté, received = on vous a prêté

class LoanModel {
  final String id;
  final LoanType type;
  final String personName;
  final double amount;
  final DateTime date;
  final bool isRepaid;
  final String? note;

  LoanModel({
    required this.id,
    required this.type,
    required this.personName,
    required this.amount,
    required this.date,
    this.isRepaid = false,
    this.note,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type == LoanType.given ? 'given' : 'received',
        'personName': personName,
        'amount': amount,
        'date': date.toIso8601String(),
        'isRepaid': isRepaid,
        'note': note,
      };

  factory LoanModel.fromMap(Map<String, dynamic> map) => LoanModel(
        id: map['id'] as String,
        type: map['type'] == 'given' ? LoanType.given : LoanType.received,
        personName: map['personName'] as String,
        amount: (map['amount'] as num).toDouble(),
        date: DateTime.parse(map['date'] as String),
        isRepaid: map['isRepaid'] as bool? ?? false,
        note: map['note'] as String?,
      );

  LoanModel copyWith({bool? isRepaid, String? note}) => LoanModel(
        id: id,
        type: type,
        personName: personName,
        amount: amount,
        date: date,
        isRepaid: isRepaid ?? this.isRepaid,
        note: note ?? this.note,
      );
}
