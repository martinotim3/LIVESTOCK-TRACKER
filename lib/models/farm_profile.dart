class FarmProfile {
  final String uid;
  final String farmName;
  final String animalType;
  final DateTime createdAt;

  FarmProfile({
    required this.uid,
    required this.farmName,
    required this.animalType,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'farmName': farmName,
        'animalType': animalType,
        'createdAt': createdAt.toIso8601String(),
      };

  factory FarmProfile.fromMap(String uid, Map<String, dynamic> map) =>
      FarmProfile(
        uid: uid,
        farmName: map['farmName'] as String,
        animalType: map['animalType'] as String,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );
}
