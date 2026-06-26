import 'package:flutter/material.dart';
import '../main_screen.dart';
import '../../models/farm_profile.dart';
import '../../services/auth_service.dart';

const _presetAnimals = [
  'Rabbits',
  'Chickens',
  'Goats',
  'Cattle',
  'Pigs',
  'Sheep',
];

class OnboardingScreen extends StatefulWidget {
  final String uid;
  final String farmName;

  const OnboardingScreen({
    super.key,
    required this.uid,
    required this.farmName,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  String? _selected;
  final _customCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final custom = _customCtrl.text.trim();
    final animalType = custom.isNotEmpty ? custom : _selected;

    if (animalType == null || animalType.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select or enter an animal type')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      await AuthService().saveProfile(FarmProfile(
        uid: widget.uid,
        farmName: widget.farmName,
        animalType: animalType,
        createdAt: DateTime.now(),
      ));
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainScreen()),
        (_) => false,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save profile: $e')),
        );
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('What do you track?',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text(
              'Welcome, ${widget.farmName}!',
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose the primary animal you will be tracking:',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presetAnimals
                  .map((animal) => ChoiceChip(
                        label: Text(animal),
                        selected: _selected == animal,
                        selectedColor: Colors.green.shade100,
                        onSelected: (_) => setState(() {
                          _selected = animal;
                          _customCtrl.clear();
                        }),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _customCtrl,
              decoration: const InputDecoration(
                labelText: 'Or type a custom animal',
                border: OutlineInputBorder(),
                hintText: 'e.g. Turkeys, Ducks, Alpacas',
              ),
              onChanged: (_) => setState(() => _selected = null),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                        foregroundColor: Colors.white,
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Continue'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
