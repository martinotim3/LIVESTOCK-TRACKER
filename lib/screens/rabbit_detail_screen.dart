import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/database_helper.dart';
import '../models/rabbit.dart';
import '../models/health_record.dart';
import 'add_edit_rabbit_screen.dart';
import 'add_health_record_screen.dart';

class RabbitDetailScreen extends StatefulWidget {
  final Rabbit rabbit;

  const RabbitDetailScreen({super.key, required this.rabbit});

  @override
  State<RabbitDetailScreen> createState() => _RabbitDetailScreenState();
}

class _RabbitDetailScreenState extends State<RabbitDetailScreen> {
  late Rabbit _rabbit;
  List<HealthRecord> _records = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _rabbit = widget.rabbit;
    _loadRecords();
  }

  Future<void> _loadRecords() async {
    final records =
        await DatabaseHelper.instance.getHealthRecords(_rabbit.id);
    setState(() {
      _records = records;
      _loading = false;
    });
  }

  String _age(DateTime dob) {
    final now = DateTime.now();
    final months =
        (now.year - dob.year) * 12 + now.month - dob.month;
    if (months < 12) return '$months months';
    return '${months ~/ 12} yr ${months % 12} mo';
  }

  Future<void> _editRabbit() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => AddEditRabbitScreen(rabbit: _rabbit)),
    );
    final updated =
        await DatabaseHelper.instance.getRabbit(_rabbit.id);
    if (updated != null && mounted) {
      setState(() => _rabbit = updated);
    }
  }

  Future<void> _deleteRabbit() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Rabbit'),
        content:
            Text('Delete ${_rabbit.name}? All health records will be removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseHelper.instance.deleteRabbit(_rabbit.id);
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _deleteRecord(String id) async {
    await DatabaseHelper.instance.deleteHealthRecord(id);
    _loadRecords();
  }

  IconData _recordIcon(String type) {
    switch (type) {
      case 'Vaccination':
        return Icons.vaccines;
      case 'Vet Visit':
        return Icons.local_hospital;
      case 'Medication':
        return Icons.medication;
      default:
        return Icons.note_alt;
    }
  }

  Color _recordColor(String type) {
    switch (type) {
      case 'Vaccination':
        return Colors.blue.shade700;
      case 'Vet Visit':
        return Colors.red.shade700;
      case 'Medication':
        return Colors.orange.shade700;
      default:
        return Colors.grey.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_rabbit.name),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.edit), onPressed: _editRabbit),
          IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _deleteRabbit),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: Colors.green.shade50,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.green.shade200,
                      child: Text(
                        _rabbit.gender == 'Male' ? '♂' : '♀',
                        style: TextStyle(
                          fontSize: 28,
                          color: _rabbit.gender == 'Male'
                              ? Colors.blue.shade700
                              : Colors.pink.shade700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_rabbit.name,
                              style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold)),
                          Text(_rabbit.breed,
                              style: TextStyle(
                                  color: Colors.grey.shade700)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    _chip(Icons.cake,
                        DateFormat('MMM dd, yyyy').format(_rabbit.dob)),
                    _chip(Icons.timer, _age(_rabbit.dob)),
                    if (_rabbit.weight != null)
                      _chip(Icons.monitor_weight,
                          '${_rabbit.weight} kg'),
                    if (_rabbit.color != null)
                      _chip(Icons.palette, _rabbit.color!),
                  ],
                ),
                if (_rabbit.notes != null &&
                    _rabbit.notes!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(_rabbit.notes!,
                      style: TextStyle(
                          color: Colors.grey.shade700,
                          fontStyle: FontStyle.italic)),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                const Text('Health Records',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const Spacer(),
                Text('${_records.length} total',
                    style: TextStyle(
                        color: Colors.grey.shade600, fontSize: 12)),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _records.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.medical_services_outlined,
                                size: 52,
                                color: Colors.grey.shade400),
                            const SizedBox(height: 8),
                            Text('No health records',
                                style: TextStyle(
                                    color: Colors.grey.shade500)),
                            const SizedBox(height: 4),
                            Text('Tap + to add one',
                                style: TextStyle(
                                    color: Colors.grey.shade400,
                                    fontSize: 12)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: _records.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 4),
                        itemBuilder: (context, index) {
                          final r = _records[index];
                          return Card(
                            child: ListTile(
                              leading: Icon(_recordIcon(r.type),
                                  color: _recordColor(r.type)),
                              title: Text(r.title),
                              subtitle: Text(
                                '${r.type} • ${DateFormat('MMM dd, yyyy').format(r.date)}'
                                '${r.notes != null ? '\n${r.notes}' : ''}',
                              ),
                              isThreeLine: r.notes != null,
                              trailing: IconButton(
                                icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red),
                                onPressed: () =>
                                    _deleteRecord(r.id),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  AddHealthRecordScreen(rabbitId: _rabbit.id),
            ),
          );
          _loadRecords();
        },
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _chip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.green.shade700),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 13)),
      ],
    );
  }
}
