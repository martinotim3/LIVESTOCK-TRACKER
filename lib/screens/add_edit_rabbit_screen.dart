import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../db/database_helper.dart';
import '../models/rabbit.dart';

class AddEditRabbitScreen extends StatefulWidget {
  final Rabbit? rabbit;

  const AddEditRabbitScreen({super.key, this.rabbit});

  @override
  State<AddEditRabbitScreen> createState() => _AddEditRabbitScreenState();
}

class _AddEditRabbitScreenState extends State<AddEditRabbitScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _breedController;
  late final TextEditingController _weightController;
  late final TextEditingController _colorController;
  late final TextEditingController _notesController;
  String _gender = 'Male';
  DateTime _dob = DateTime.now();

  @override
  void initState() {
    super.initState();
    final r = widget.rabbit;
    _nameController = TextEditingController(text: r?.name);
    _breedController = TextEditingController(text: r?.breed);
    _weightController =
        TextEditingController(text: r?.weight?.toString() ?? '');
    _colorController = TextEditingController(text: r?.color ?? '');
    _notesController = TextEditingController(text: r?.notes ?? '');
    _gender = r?.gender ?? 'Male';
    _dob = r?.dob ?? DateTime.now();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _weightController.dispose();
    _colorController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final rabbit = Rabbit(
      id: widget.rabbit?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      breed: _breedController.text.trim(),
      gender: _gender,
      dob: _dob,
      weight: _weightController.text.trim().isNotEmpty
          ? double.tryParse(_weightController.text.trim())
          : null,
      color: _colorController.text.trim().isNotEmpty
          ? _colorController.text.trim()
          : null,
      notes: _notesController.text.trim().isNotEmpty
          ? _notesController.text.trim()
          : null,
    );
    if (widget.rabbit == null) {
      await DatabaseHelper.instance.insertRabbit(rabbit);
    } else {
      await DatabaseHelper.instance.updateRabbit(rabbit);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.rabbit != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Rabbit' : 'Add Rabbit'),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                  labelText: 'Name *',
                  border: OutlineInputBorder()),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _breedController,
              decoration: const InputDecoration(
                  labelText: 'Breed *',
                  border: OutlineInputBorder()),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              decoration: const InputDecoration(
                  labelText: 'Gender *',
                  border: OutlineInputBorder()),
              items: ['Male', 'Female']
                  .map((g) =>
                      DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) => setState(() => _gender = v!),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                    labelText: 'Date of Birth *',
                    border: OutlineInputBorder()),
                child:
                    Text(DateFormat('MMM dd, yyyy').format(_dob)),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _weightController,
              decoration: const InputDecoration(
                  labelText: 'Weight (kg)',
                  border: OutlineInputBorder()),
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _colorController,
              decoration: const InputDecoration(
                  labelText: 'Color',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                  labelText: 'Notes',
                  border: OutlineInputBorder()),
              maxLines: 3,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(isEdit ? 'Update' : 'Save',
                  style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
