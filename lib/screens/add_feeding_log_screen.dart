import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../db/database_helper.dart';
import '../models/feeding_log.dart';
import '../models/rabbit.dart';

class AddFeedingLogScreen extends StatefulWidget {
  final String? preselectedRabbitId;

  const AddFeedingLogScreen({super.key, this.preselectedRabbitId});

  @override
  State<AddFeedingLogScreen> createState() =>
      _AddFeedingLogScreenState();
}

class _AddFeedingLogScreenState extends State<AddFeedingLogScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  final _db = DatabaseHelper.instance;

  String _foodType = FeedingLog.foodTypes.first;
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
    _amountController.dispose();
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
    await _db.insertFeedingLog(FeedingLog(
      id: const Uuid().v4(),
      rabbitId: _rabbitId!,
      foodType: _foodType,
      amount: _amountController.text.trim().isNotEmpty
          ? _amountController.text.trim()
          : null,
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
        title: const Text('Log Feeding'),
        backgroundColor: Colors.orange.shade700,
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
            if (_rabbits.isEmpty &&
                widget.preselectedRabbitId == null)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                      'No rabbits found. Add a rabbit first.'),
                ),
              ),
            DropdownButtonFormField<String>(
              initialValue: _foodType,
              decoration: const InputDecoration(
                  labelText: 'Food Type *',
                  border: OutlineInputBorder()),
              items: FeedingLog.foodTypes
                  .map((t) =>
                      DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) =>
                  setState(() => _foodType = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountController,
              decoration: const InputDecoration(
                  labelText: 'Amount (e.g. 100g, 1 cup)',
                  border: OutlineInputBorder()),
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
              onPressed: (_rabbits.isEmpty &&
                      widget.preselectedRabbitId == null)
                  ? null
                  : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange.shade700,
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
