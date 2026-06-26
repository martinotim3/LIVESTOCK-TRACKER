class HealthRecord {
  final String id;
  final String rabbitId;
  final String type;
  final String title;
  final DateTime date;
  final String? notes;

  HealthRecord({
    required this.id,
    required this.rabbitId,
    required this.type,
    required this.title,
    required this.date,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'rabbitId': rabbitId,
        'type': type,
        'title': title,
        'date': date.toIso8601String(),
        'notes': notes,
      };

  factory HealthRecord.fromMap(Map<String, dynamic> map) => HealthRecord(
        id: map['id'] as String,
        rabbitId: map['rabbitId'] as String,
        type: map['type'] as String,
        title: map['title'] as String,
        date: DateTime.parse(map['date'] as String),
        notes: map['notes'] as String?,
      );
}
