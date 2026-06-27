import 'package:hive_flutter/hive_flutter.dart';
import '../models/rabbit.dart';
import '../models/health_record.dart';
import '../models/feeding_log.dart';
import '../models/weight_record.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  DatabaseHelper._init();

  static String? _uid;
  static String? get currentUid => _uid;

  static const _rabbitsKey = 'rabbits';
  static const _recordsKey = 'health_records';
  static const _feedingKey = 'feeding_logs';
  static const _weightKey = 'weight_records';

  String get _rabbitsBox => '${_rabbitsKey}_$_uid';
  String get _recordsBox => '${_recordsKey}_$_uid';
  String get _feedingBox => '${_feedingKey}_$_uid';
  String get _weightBox => '${_weightKey}_$_uid';

  static Future<void> init() async {
    await Hive.initFlutter();
  }

  static Future<void> initForUser(String uid) async {
    if (_uid == uid && Hive.isBoxOpen('${_rabbitsKey}_$uid')) return;
    _uid = uid;
    await Hive.openBox('${_rabbitsKey}_$uid');
    await Hive.openBox('${_recordsKey}_$uid');
    await Hive.openBox('${_feedingKey}_$uid');
    await Hive.openBox('${_weightKey}_$uid');
  }

  static Future<void> closeUserBoxes() async {
    if (_uid == null) return;
    for (final key in [_rabbitsKey, _recordsKey, _feedingKey, _weightKey]) {
      final name = '${key}_$_uid';
      if (Hive.isBoxOpen(name)) await Hive.box(name).close();
    }
    _uid = null;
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
    for (final k in _boxKeysFor(_records, id)) {
      await _records.delete(k);
    }
    for (final k in _boxKeysFor(_feeding, id)) {
      await _feeding.delete(k);
    }
    for (final k in _boxKeysFor(_weight, id)) {
      await _weight.delete(k);
    }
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
