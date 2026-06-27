// ignore_for_file: avoid_print, depend_on_referenced_packages
import 'dart:convert';
import 'dart:io';
import 'package:hive/hive.dart';

/// Reads pulled .hive files from [dumpDir] for [uid] and writes a JSON snapshot.
///
/// Usage: dart scripts/decode_hive.dart `<dump-dir>` `<uid>`
/// Example: dart scripts/decode_hive.dart hive-dump abc123def456
void main(List<String> args) async {
  if (args.length < 2) {
    stderr.writeln('Usage: dart scripts/decode_hive.dart <dump-dir> <uid>');
    exit(1);
  }

  final dumpDir = args[0];
  final uid = args[1];

  if (!Directory(dumpDir).existsSync()) {
    stderr.writeln('ERROR: Directory "$dumpDir" not found.');
    stderr.writeln('Run pull_hive_android.sh first.');
    exit(1);
  }

  Hive.init(dumpDir);

  const boxes = ['rabbits', 'health_records', 'feeding_logs', 'weight_records'];
  final output = <String, dynamic>{};
  var hadError = false;

  for (final name in boxes) {
    final boxName = '${name}_$uid';
    final file = File('$dumpDir/$boxName.hive');
    if (!file.existsSync()) {
      print('[$boxName] not found — skipping');
      continue;
    }
    try {
      final box = await Hive.openBox<dynamic>(boxName);
      final rows = <Map<String, dynamic>>[];
      for (final v in box.values) {
        try {
          rows.add(Map<String, dynamic>.from(v as Map));
        } catch (_) {
          rows.add({'_decodeError': true, 'raw': v.toString()});
        }
      }
      output[name] = rows;
      print('[$boxName] ${rows.length} record(s)');
      await box.close();
    } catch (e) {
      stderr.writeln('[$boxName] ERROR opening box: $e');
      output[name] = {'_error': e.toString()};
      hadError = true;
    }
  }

  final jsonFile = File('$dumpDir/snapshot_$uid.json');
  jsonFile.writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(output),
  );

  print('');
  print('Snapshot written to: ${jsonFile.path}');

  if (hadError) exit(1);
}
