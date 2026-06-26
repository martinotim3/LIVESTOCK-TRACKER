import 'package:hive_flutter/hive_flutter.dart';
import '../models/rabbit.dart';
import '../models/health_record.dart';
import '../models/feeding_log.dart';
import '../models/weight_record.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  DatabaseHelper._init();

  static const _rabbitsBox = 'rabbits';
  static const _recordsBox = 'health_records';
  static const _feedingBox = 'feeding_logs';
  static const _weightBox = 'weight_records';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(_rabbitsBox);
    await Hive.openBox(_recordsBox);
    await Hive.openBox(_feedingBox);
    await Hive.openBox(_weightBox);
  }

  Box get _rabbits => Hive.box(_rabbitsBox);
  Box get _records => Hive.box(_recordsBox);
  Box get _feeding => Hive.box(_feedingBox);
  Box get _weight => Hive.box(_weightBox);

  // ── Rabbits ──────────────────────────────────────────────
  Future<void> insertRabbit(Rabbit r) async => _rabbits.put(r.id, r.toMap());
  Future<void> updateRabbit(Rabbit r) async => _rabbits.put(r.id, r.toMap());

  Future<void> deleteRabbit(String id) async {
    await _rabbits.delete(id);
    for (final k in _boxKeysFor(_records, id)) await _records.delete(k);
    for (final k in _boxKeysFor(_feeding, id)) await _feeding.delete(k);
    for (final k in _boxKeysFor(_weight, id)) await _weight.delete(k);
  }

  List<Rabbit> getAllRabbits() => _rabbits.values
      .map((v) => Rabbit.fromMap(_m(v)))
      .toList()
    ..sort((a, b) => a.name.compareTo(b.name));

  Rabbit? getRabbit(String id) {
    final v = _rabbits.get(id);
    return v == null ? null : Rabbit.fromMap(_m(v));
  }

  // ── Health Records ────────────────────────────────────────
  Future<void> insertHealthRecord(HealthRecord r) async =>
      _records.put(r.id, r.toMap());

  Future<void> deleteHealthRecord(String id) async => _records.delete(id);

  List<HealthRecord> getHealthRecords(String rabbitId) =>
      _filterBox(_records, rabbitId)
          .map((v) => HealthRecord.fromMap(_m(v)))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  List<HealthRecord> getAllHealthRecords() => _records.values
      .map((v) => HealthRecord.fromMap(_m(v)))
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));

  // ── Feeding Logs ──────────────────────────────────────────
  Future<void> insertFeedingLog(FeedingLog f) async =>
      _feeding.put(f.id, f.toMap());

  Future<void> deleteFeedingLog(String id) async => _feeding.delete(id);

  List<FeedingLog> getFeedingLogs(String rabbitId) =>
      _filterBox(_feeding, rabbitId)
          .map((v) => FeedingLog.fromMap(_m(v)))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  List<FeedingLog> getAllFeedingLogs() => _feeding.values
      .map((v) => FeedingLog.fromMap(_m(v)))
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));

  // ── Weight Records ────────────────────────────────────────
  Future<void> insertWeightRecord(WeightRecord r) async =>
      _weight.put(r.id, r.toMap());

  Future<void> deleteWeightRecord(String id) async => _weight.delete(id);

  List<WeightRecord> getWeightRecords(String rabbitId) =>
      _filterBox(_weight, rabbitId)
          .map((v) => WeightRecord.fromMap(_m(v)))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  // ── Helpers ───────────────────────────────────────────────
  Map<String, dynamic> _m(dynamic v) =>
      Map<String, dynamic>.from(v as Map);

  Iterable<dynamic> _filterBox(Box box, String rabbitId) =>
      box.values.where((v) => (v as Map)['rabbitId'] == rabbitId);

  List<dynamic> _boxKeysFor(Box box, String rabbitId) => box.keys
      .where((k) => (box.get(k) as Map?)?['rabbitId'] == rabbitId)
      .toList();
}
