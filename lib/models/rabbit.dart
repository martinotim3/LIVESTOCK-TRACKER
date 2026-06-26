class Rabbit {
  final String id;
  final String name;
  final String breed;
  final String gender;
  final DateTime dob;
  final double? weight;
  final String? color;
  final String? notes;

  Rabbit({
    required this.id,
    required this.name,
    required this.breed,
    required this.gender,
    required this.dob,
    this.weight,
    this.color,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'breed': breed,
        'gender': gender,
        'dob': dob.toIso8601String(),
        'weight': weight,
        'color': color,
        'notes': notes,
      };

  factory Rabbit.fromMap(Map<String, dynamic> map) => Rabbit(
        id: map['id'] as String,
        name: map['name'] as String,
        breed: map['breed'] as String,
        gender: map['gender'] as String,
        dob: DateTime.parse(map['dob'] as String),
        weight: map['weight'] as double?,
        color: map['color'] as String?,
        notes: map['notes'] as String?,
      );

  Rabbit copyWith({
    String? id,
    String? name,
    String? breed,
    String? gender,
    DateTime? dob,
    double? weight,
    String? color,
    String? notes,
  }) =>
      Rabbit(
        id: id ?? this.id,
        name: name ?? this.name,
        breed: breed ?? this.breed,
        gender: gender ?? this.gender,
        dob: dob ?? this.dob,
        weight: weight ?? this.weight,
        color: color ?? this.color,
        notes: notes ?? this.notes,
      );
}
