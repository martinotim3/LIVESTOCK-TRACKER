class WeightRecord {
  final String id;
  final String rabbitId;
  final double weight;
  final DateTime date;
  final String? notes;

  WeightRecord({
    required this.id,
    required this.rabbitId,
    required this.weight,
    required this.date,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'rabbitId': rabbitId,
        'weight': weight,
        'date': date.toIso8601String(),
        'notes': notes,
      };

  factory WeightRecord.fromMap(Map<String, dynamic> map) => WeightRecord(
        id: map['id'] as String,
        rabbitId: map['rabbitId'] as String,
        weight: (map['weight'] as num).toDouble(),
        date: DateTime.parse(map['date'] as String),
        notes: map['notes'] as String?,
      );
}
