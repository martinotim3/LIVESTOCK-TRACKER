import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/rabbit.dart';
import 'add_edit_rabbit_screen.dart';
import 'rabbit_detail_screen.dart';

class RabbitListScreen extends StatefulWidget {
  const RabbitListScreen({super.key});

  @override
  State<RabbitListScreen> createState() => _RabbitListScreenState();
}

class _RabbitListScreenState extends State<RabbitListScreen> {
  List<Rabbit> _rabbits = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadRabbits();
  }

  Future<void> _loadRabbits() async {
    final rabbits = await DatabaseHelper.instance.getAllRabbits();
    setState(() {
      _rabbits = rabbits;
      _loading = false;
    });
  }

  String _age(DateTime dob) {
    final now = DateTime.now();
    final months = (now.year - dob.year) * 12 + now.month - dob.month;
    if (months < 12) return '$months mo';
    return '${months ~/ 12} yr ${months % 12} mo';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Rabbits'),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rabbits.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.pets, size: 72, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No rabbits yet',
                          style: TextStyle(
                              fontSize: 18, color: Colors.grey)),
                      SizedBox(height: 8),
                      Text('Tap + to add your first rabbit',
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadRabbits,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: _rabbits.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final rabbit = _rabbits[index];
                      return Card(
                        elevation: 2,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.green.shade100,
                            child: Text(
                              rabbit.gender == 'Male' ? '♂' : '♀',
                              style: TextStyle(
                                fontSize: 20,
                                color: rabbit.gender == 'Male'
                                    ? Colors.blue.shade700
                                    : Colors.pink.shade700,
                              ),
                            ),
                          ),
                          title: Text(rabbit.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            '${rabbit.breed} • ${_age(rabbit.dob)}'
                            '${rabbit.color != null ? ' • ${rabbit.color}' : ''}',
                          ),
                          trailing:
                              const Icon(Icons.chevron_right),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RabbitDetailScreen(
                                    rabbit: rabbit),
                              ),
                            );
                            _loadRabbits();
                          },
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const AddEditRabbitScreen()),
          );
          _loadRabbits();
        },
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}
