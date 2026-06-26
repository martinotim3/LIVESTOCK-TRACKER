import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../db/database_helper.dart';
import '../models/weight_record.dart';
import '../models/rabbit.dart';

class AddWeightRecordScreen extends StatefulWidget {
  final String? preselectedRabbitId;

  const AddWeightRecordScreen({super.key, this.preselectedRabbitId});

  @override
  State<AddWeightRecordScreen> createState() =>
      _AddWeightRecordScreenState();
}

class _AddWeightRecordScreenState
    extends State<AddWeightRecordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  final _notesController = TextEditingController();
  final _db = DatabaseHelper.instance;

  DateTime _date = DateTime.now();
  String? _rabbitId;
  List<Rabbit> _rabbits = [];

  @override
  void initState() {
    super.initState();
    _rabbitId = widget.preselectedRabbitId;
    if (_rabbitId == null) {
      _rabbits = _db.getAllRabbits();
      if (_rabbits.isNotEmpty) _rabbitId = _rabbits.first.id;
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_rabbitId == null) return;
    final w = double.tryParse(_weightController.text.trim());
    if (w == null) return;
    await _db.insertWeightRecord(WeightRecord(
      id: const Uuid().v4(),
      rabbitId: _rabbitId!,
      weight: w,
      date: _date,
      notes: _notesController.text.trim().isNotEmpty
          ? _notesController.text.trim()
          : null,
    ));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Weight'),
        backgroundColor: Colors.purple.shade700,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.preselectedRabbitId == null &&
                _rabbits.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _rabbitId,
                decoration: const InputDecoration(
                    labelText: 'Rabbit *',
                    border: OutlineInputBorder()),
                items: _rabbits
                    .map((r) => DropdownMenuItem(
                        value: r.id, child: Text(r.name)))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _rabbitId = v),
                validator: (v) =>
                    v == null ? 'Select a rabbit' : null,
              ),
            if (widget.preselectedRabbitId == null &&
                _rabbits.isNotEmpty)
              const SizedBox(height: 16),
            TextFormField(
              controller: _weightController,
              decoration: const InputDecoration(
                labelText: 'Weight (kg) *',
                border: OutlineInputBorder(),
                suffixText: 'kg',
              ),
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Required';
                }
                if (double.tryParse(v.trim()) == null) {
                  return 'Enter a valid number';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                    labelText: 'Date *',
                    border: OutlineInputBorder()),
                child: Text(
                    DateFormat('MMM dd, yyyy').format(_date)),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                  labelText: 'Notes',
                  border: OutlineInputBorder()),
              maxLines: 2,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple.shade700,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Save',
                  style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
