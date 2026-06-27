import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/farm_profile.dart';
import '../services/auth_service.dart';
import '../screens/main_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/onboarding_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  User? _user;
  FarmProfile? _profile;
  bool _loading = true;
  late final StreamSubscription<User?> _sub;

  @override
  void initState() {
    super.initState();
    _sub = FirebaseAuth.instance.authStateChanges().listen(_onAuthChanged);
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  Future<void> _onAuthChanged(User? user) async {
    if (user == null) {
      await DatabaseHelper.closeUserBoxes();
      if (mounted) setState(() { _user = null; _profile = null; _loading = false; });
      return;
    }
    if (mounted) setState(() { _loading = true; });
    await DatabaseHelper.initForUser(user.uid);
    final profile = await AuthService().loadProfile(user.uid);
    if (mounted) setState(() { _user = user; _profile = profile; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_user == null) return const LoginScreen();
    if (_profile == null || _profile!.animalType.isEmpty) {
      return OnboardingScreen(
        uid: _user!.uid,
        farmName: _profile?.farmName ?? '',
      );
    }
    return const MainScreen();
  }
}
