class FeedingLog {
  static const foodTypes = ['Hay', 'Pellets', 'Vegetables', 'Fruits', 'Water', 'Other'];

  final String id;
  final String rabbitId;
  final String foodType;
  final String? amount;
  final DateTime date;
  final String? notes;

  FeedingLog({
    required this.id,
    required this.rabbitId,
    required this.foodType,
    this.amount,
    required this.date,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'rabbitId': rabbitId,
        'foodType': foodType,
        'amount': amount,
        'date': date.toIso8601String(),
        'notes': notes,
      };

  factory FeedingLog.fromMap(Map<String, dynamic> map) => FeedingLog(
        id: map['id'] as String,
        rabbitId: map['rabbitId'] as String,
        foodType: map['foodType'] as String,
        amount: map['amount'] as String?,
        date: DateTime.parse(map['date'] as String),
        notes: map['notes'] as String?,
      );
}
