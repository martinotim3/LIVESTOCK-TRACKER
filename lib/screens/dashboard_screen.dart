import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../db/database_helper.dart';
import '../models/rabbit.dart';
import '../models/health_record.dart';
import '../models/farm_profile.dart';
import '../services/auth_service.dart';
import 'auth/login_screen.dart';
import 'add_edit_rabbit_screen.dart';
import 'add_health_record_screen.dart';
import 'add_feeding_log_screen.dart';
import 'add_weight_record_screen.dart';
import 'rabbit_detail_screen.dart';

class _Activity {
  final DateTime date;
  final String rabbitName;
  final String description;
  final IconData icon;
  final Color color;

  _Activity({
    required this.date,
    required this.rabbitName,
    required this.description,
    required this.icon,
    required this.color,
  });
}

class _Alert {
  final String rabbitName;
  final String message;
  final Color color;
  final IconData icon;

  _Alert({
    required this.rabbitName,
    required this.message,
    required this.color,
    required this.icon,
  });
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _db = DatabaseHelper.instance;
  FarmProfile? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final profile = await AuthService().loadProfile(user.uid);
    if (mounted) setState(() => _profile = profile);
  }

  Future<void> _logout() async {
    await AuthService().signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  void _refresh() => setState(() {});

  List<_Alert> _getAlerts(List<Rabbit> rabbits, List<HealthRecord> health) {
    final now = DateTime.now();
    final alerts = <_Alert>[];

    for (final rabbit in rabbits) {
      final vaccs = health
          .where((r) => r.rabbitId == rabbit.id && r.type == 'Vaccination')
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      if (vaccs.isEmpty) {
        alerts.add(_Alert(
          rabbitName: rabbit.name,
          message: 'No vaccinations recorded',
          color: Colors.red.shade700,
          icon: Icons.vaccines,
        ));
      } else {
        final months = (now.year - vaccs.first.date.year) * 12 +
            now.month -
            vaccs.first.date.month;
        if (months >= 10) {
          alerts.add(_Alert(
            rabbitName: rabbit.name,
            message: 'Vaccination due (${months}mo since last)',
            color: months >= 12
                ? Colors.red.shade700
                : Colors.orange.shade700,
            icon: Icons.vaccines,
          ));
        }
      }

      final weights = _db.getWeightRecords(rabbit.id);
      if (weights.isEmpty) {
        alerts.add(_Alert(
          rabbitName: rabbit.name,
          message: 'Weight never recorded',
          color: Colors.blue.shade700,
          icon: Icons.monitor_weight,
        ));
      } else {
        final daysSince =
            now.difference(weights.first.date).inDays;
        if (daysSince >= 30) {
          alerts.add(_Alert(
            rabbitName: rabbit.name,
            message: 'Weight not logged in ${daysSince}d',
            color: Colors.blue.shade700,
            icon: Icons.monitor_weight,
          ));
        }
      }
    }

    return alerts;
  }

  List<_Activity> _getActivity(
      Map<String, String> names, int limit) {
    final items = <_Activity>[];

    for (final r in _db.getAllHealthRecords()) {
      items.add(_Activity(
        date: r.date,
        rabbitName: names[r.rabbitId] ?? '?',
        description: '${r.type}: ${r.title}',
        icon: _healthIcon(r.type),
        color: _healthColor(r.type),
      ));
    }

    for (final f in _db.getAllFeedingLogs()) {
      items.add(_Activity(
        date: f.date,
        rabbitName: names[f.rabbitId] ?? '?',
        description:
            'Fed ${f.foodType}${f.amount != null ? ' (${f.amount})' : ''}',
        icon: Icons.restaurant,
        color: Colors.orange.shade700,
      ));
    }

    final allRabbits = _db.getAllRabbits();
    for (final rabbit in allRabbits) {
      for (final w in _db.getWeightRecords(rabbit.id)) {
        items.add(_Activity(
          date: w.date,
          rabbitName: rabbit.name,
          description: 'Weight: ${w.weight} kg',
          icon: Icons.monitor_weight,
          color: Colors.purple.shade700,
        ));
      }
    }

    items.sort((a, b) => b.date.compareTo(a.date));
    return items.take(limit).toList();
  }

  IconData _healthIcon(String type) {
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

  Color _healthColor(String type) {
    switch (type) {
      case 'Vaccination':
        return Colors.blue.shade700;
      case 'Vet Visit':
        return Colors.red.shade700;
      case 'Medication':
        return Colors.teal.shade700;
      default:
        return Colors.grey.shade700;
    }
  }

  Future<void> _goAdd(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final rabbits = _db.getAllRabbits();
    final health = _db.getAllHealthRecords();
    final feeding = _db.getAllFeedingLogs();

    final today = DateTime.now();
    final fedToday = feeding
        .where((f) =>
            f.date.year == today.year &&
            f.date.month == today.month &&
            f.date.day == today.day)
        .length;

    final thisMonth = health
        .where((r) =>
            r.date.year == today.year &&
            r.date.month == today.month)
        .length;

    final names = {for (final r in rabbits) r.id: r.name};
    final alerts = rabbits.isEmpty ? <_Alert>[] : _getAlerts(rabbits, health);
    final activity = _getActivity(names, 15);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _profile?.farmName ?? 'Livestock Tracker',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            if (_profile != null)
              Text(
                _profile!.animalType,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
              ),
          ],
        ),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _refresh(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date header
              Text(
                DateFormat('EEEE, MMM d').format(today),
                style: TextStyle(
                    color: Colors.grey.shade600, fontSize: 13),
              ),
              const SizedBox(height: 12),

              // Stats row
              Row(
                children: [
                  _StatCard(
                      value: '${rabbits.length}',
                      label: _profile?.animalType ?? 'Animals',
                      icon: Icons.pets,
                      color: Colors.green.shade700),
                  const SizedBox(width: 8),
                  _StatCard(
                      value: '$thisMonth',
                      label: 'Health\nThis Month',
                      icon: Icons.medical_services,
                      color: Colors.blue.shade700),
                  const SizedBox(width: 8),
                  _StatCard(
                      value: '$fedToday',
                      label: 'Fed\nToday',
                      icon: Icons.restaurant,
                      color: Colors.orange.shade700),
                ],
              ),
              const SizedBox(height: 20),

              // Quick actions
              const Text('Quick Actions',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.4,
                children: [
                  _ActionTile(
                    icon: Icons.add_circle_outline,
                    label: 'Add Rabbit',
                    color: Colors.green.shade700,
                    onTap: () => _goAdd(const AddEditRabbitScreen()),
                  ),
                  _ActionTile(
                    icon: Icons.vaccines,
                    label: 'Log Health',
                    color: Colors.blue.shade700,
                    onTap: () => _goAdd(
                        const AddHealthRecordScreen()),
                  ),
                  _ActionTile(
                    icon: Icons.restaurant,
                    label: 'Log Feeding',
                    color: Colors.orange.shade700,
                    onTap: () =>
                        _goAdd(const AddFeedingLogScreen()),
                  ),
                  _ActionTile(
                    icon: Icons.monitor_weight,
                    label: 'Log Weight',
                    color: Colors.purple.shade700,
                    onTap: () =>
                        _goAdd(const AddWeightRecordScreen()),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Alerts / upcoming care
              if (alerts.isNotEmpty) ...[
                Row(
                  children: [
                    const Text('Needs Attention',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius:
                              BorderRadius.circular(10)),
                      child: Text('${alerts.length}',
                          style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 12,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...alerts.map((a) => Card(
                      margin: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        dense: true,
                        leading: Icon(a.icon, color: a.color),
                        title: Text(a.rabbitName,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        subtitle: Text(a.message,
                            style:
                                const TextStyle(fontSize: 12)),
                        trailing: Icon(Icons.chevron_right,
                            color: Colors.grey.shade400),
                        onTap: () {
                          final rabbit = rabbits.firstWhere(
                              (r) => r.name == a.rabbitName,
                              orElse: () => rabbits.first);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  RabbitDetailScreen(rabbit: rabbit),
                            ),
                          ).then((_) => _refresh());
                        },
                      ),
                    )),
                const SizedBox(height: 16),
              ],

              // Recent activity
              if (activity.isNotEmpty) ...[
                const Text('Recent Activity',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15)),
                const SizedBox(height: 8),
                ...activity.map((a) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: a.color.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(a.icon,
                                size: 14, color: a.color),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                    '${a.rabbitName} — ${a.description}',
                                    style: const TextStyle(
                                        fontSize: 13)),
                                Text(
                                  DateFormat('MMM d, h:mm a')
                                      .format(a.date),
                                  style: TextStyle(
                                      fontSize: 11,
                                      color:
                                          Colors.grey.shade500),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )),
              ],

              if (rabbits.isEmpty)
                Center(
                  child: Column(
                    children: [
                      const SizedBox(height: 40),
                      Icon(Icons.pets,
                          size: 72,
                          color: Colors.grey.shade300),
                      const SizedBox(height: 12),
                      Text('No ${_profile?.animalType.toLowerCase() ?? 'animals'} yet',
                          style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 16)),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: () => _goAdd(
                            const AddEditRabbitScreen()),
                        icon: const Icon(Icons.add),
                        label: Text('Add First ${_profile?.animalType.split(' ').first ?? 'Animal'}'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              Colors.green.shade700,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        elevation: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              vertical: 12, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 4),
              Text(value,
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: color)),
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey.shade600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 10),
              Text(label,
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}
