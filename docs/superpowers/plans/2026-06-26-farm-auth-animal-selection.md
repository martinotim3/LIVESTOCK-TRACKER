# Farm Auth + Animal Selection — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Firebase Auth (email/password) so multiple farms can register/login, each storing a profile (farm name + custom animal type) in Firestore, while all existing Hive tracking data stays local.

**Architecture:** `AuthGate` wraps the app root — if no Firebase user, shows `LoginScreen`; if logged in, shows `MainScreen`. Registration goes: `RegisterScreen` (farm name + credentials) → `OnboardingScreen` (pick animal type) → `MainScreen`. `DashboardScreen` loads the farm profile on mount and displays dynamic farm name and animal type labels.

**Tech Stack:** Flutter, Firebase Auth, Cloud Firestore, Hive (untouched), firebase_auth_mocks + fake_cloud_firestore (dev/test)

## Global Constraints

- Dart SDK `^3.12.0`
- Flutter Material 3 (`useMaterial3: true`) — follow existing widget style
- No state management library — use `StatefulWidget` + `setState` + `StreamBuilder`/`FutureBuilder`
- Hive data untouched — do NOT migrate or delete any Hive boxes
- All new screens follow existing scaffold pattern: `Scaffold` + `AppBar` + `Padding(padding: EdgeInsets.all(16))`
- Firebase packages: `firebase_core: ^3.0.0`, `firebase_auth: ^5.0.0`, `cloud_firestore: ^5.0.0`
- Test mocks: `firebase_auth_mocks: ^0.14.0`, `fake_cloud_firestore: ^3.0.0`

---

## File Map

| Action | Path | Responsibility |
|---|---|---|
| Modify | `pubspec.yaml` | Add Firebase + mock dev deps |
| Create | `lib/models/farm_profile.dart` | Firestore doc model with toMap/fromMap |
| Create | `lib/services/auth_service.dart` | signIn, register, signOut, loadProfile, saveProfile |
| Create | `lib/screens/main_screen.dart` | `MainScreen` extracted here to avoid circular imports |
| Create | `lib/widgets/auth_gate.dart` | StreamBuilder root: no user→LoginScreen, user→MainScreen |
| Create | `lib/screens/auth/login_screen.dart` | Email + password form, link to RegisterScreen |
| Create | `lib/screens/auth/register_screen.dart` | Farm name + email + password form |
| Create | `lib/screens/auth/onboarding_screen.dart` | Animal chip selector + free text, saves profile |
| Modify | `lib/main.dart` | Firebase.initializeApp(), home: AuthGate() |
| Modify | `lib/screens/dashboard_screen.dart` | Load + display farm profile, logout button, dynamic animal label |
| Create | `test/models/farm_profile_test.dart` | Pure unit tests — no Firebase needed |
| Create | `test/services/auth_service_test.dart` | Auth service tests with mocks |

---

### Task 1: Firebase dependencies + project setup

**Files:**
- Modify: `pubspec.yaml`

**Interfaces:**
- Produces: `firebase_core`, `firebase_auth`, `cloud_firestore` available; `firebase_auth_mocks`, `fake_cloud_firestore` available in tests

- [ ] **Step 1: Add dependencies to pubspec.yaml**

Replace the `dependencies:` and `dev_dependencies:` sections in `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter

  cupertino_icons: ^1.0.8
  hive_flutter: ^1.1.0
  path: ^1.9.0
  intl: ^0.19.0
  uuid: ^4.4.0
  file_picker: ^11.0.2
  firebase_core: ^3.0.0
  firebase_auth: ^5.0.0
  cloud_firestore: ^5.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
  firebase_auth_mocks: ^0.14.0
  fake_cloud_firestore: ^3.0.0
```

- [ ] **Step 2: Install dependencies**

Run:
```
flutter pub get
```
Expected: `Resolving dependencies...` then `Got dependencies!` with no errors.

- [ ] **Step 3: Configure Firebase project (manual — one-time)**

You must have a Firebase project. If not, create one at console.firebase.google.com.

Then run in the project root (`C:\Users\Bahati\PROJECTS\new doc`):
```
flutterfire configure
```
Select your Firebase project. Enable **Authentication** (email/password) and **Firestore** in the Firebase console.

This generates `lib/firebase_options.dart`. Do not edit it.

Expected: `lib/firebase_options.dart` created with `DefaultFirebaseOptions` class.

- [ ] **Step 4: Commit**

```bash
git add pubspec.yaml pubspec.lock lib/firebase_options.dart
git commit -m "chore: add firebase_core, firebase_auth, cloud_firestore dependencies"
```

---

### Task 2: FarmProfile model (TDD)

**Files:**
- Create: `lib/models/farm_profile.dart`
- Test: `test/models/farm_profile_test.dart`

**Interfaces:**
- Produces: `FarmProfile(uid, farmName, animalType, createdAt)`, `toMap() → Map<String,dynamic>`, `FarmProfile.fromMap(uid, map)`

- [ ] **Step 1: Write failing tests**

Create `test/models/farm_profile_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/models/farm_profile.dart';

void main() {
  group('FarmProfile', () {
    final createdAt = DateTime(2026, 6, 26, 10, 0, 0);

    final profile = FarmProfile(
      uid: 'uid-123',
      farmName: 'Green Acres',
      animalType: 'Goats',
      createdAt: createdAt,
    );

    test('toMap includes all fields', () {
      final map = profile.toMap();
      expect(map['farmName'], 'Green Acres');
      expect(map['animalType'], 'Goats');
      expect(map['createdAt'], createdAt.toIso8601String());
    });

    test('fromMap roundtrip preserves all fields', () {
      final map = profile.toMap();
      final restored = FarmProfile.fromMap('uid-123', map);
      expect(restored.uid, 'uid-123');
      expect(restored.farmName, 'Green Acres');
      expect(restored.animalType, 'Goats');
      expect(restored.createdAt, createdAt);
    });

    test('uid not included in toMap (stored as doc ID)', () {
      final map = profile.toMap();
      expect(map.containsKey('uid'), isFalse);
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

```
flutter test test/models/farm_profile_test.dart
```
Expected: FAIL — `FarmProfile` class not found.

- [ ] **Step 3: Implement FarmProfile**

Create `lib/models/farm_profile.dart`:

```dart
class FarmProfile {
  final String uid;
  final String farmName;
  final String animalType;
  final DateTime createdAt;

  FarmProfile({
    required this.uid,
    required this.farmName,
    required this.animalType,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'farmName': farmName,
        'animalType': animalType,
        'createdAt': createdAt.toIso8601String(),
      };

  factory FarmProfile.fromMap(String uid, Map<String, dynamic> map) =>
      FarmProfile(
        uid: uid,
        farmName: map['farmName'] as String,
        animalType: map['animalType'] as String,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );
}
```

- [ ] **Step 4: Run test to verify it passes**

```
flutter test test/models/farm_profile_test.dart
```
Expected: All 3 tests PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/models/farm_profile.dart test/models/farm_profile_test.dart
git commit -m "feat: add FarmProfile model with toMap/fromMap"
```

---

### Task 3: AuthService

**Files:**
- Create: `lib/services/auth_service.dart`
- Test: `test/services/auth_service_test.dart`

**Interfaces:**
- Consumes: `FarmProfile` from `lib/models/farm_profile.dart`
- Produces:
  - `AuthService({FirebaseAuth? auth, FirebaseFirestore? db})`
  - `Future<UserCredential> signIn(String email, String password)`
  - `Future<UserCredential> register(String email, String password)`
  - `Future<void> signOut()`
  - `Future<FarmProfile?> loadProfile(String uid)`
  - `Future<void> saveProfile(FarmProfile profile)`

- [ ] **Step 1: Write failing tests**

Create `test/services/auth_service_test.dart`:

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/models/farm_profile.dart';
import 'package:my_app/services/auth_service.dart';

void main() {
  late MockFirebaseAuth mockAuth;
  late FakeFirebaseFirestore fakeFirestore;
  late AuthService service;

  setUp(() {
    mockAuth = MockFirebaseAuth();
    fakeFirestore = FakeFirebaseFirestore();
    service = AuthService(auth: mockAuth, db: fakeFirestore);
  });

  group('AuthService.saveProfile + loadProfile', () {
    test('saves profile to farms/{uid} and loads it back', () async {
      final profile = FarmProfile(
        uid: 'uid-abc',
        farmName: 'Sunny Farm',
        animalType: 'Chickens',
        createdAt: DateTime(2026, 6, 26),
      );

      await service.saveProfile(profile);
      final loaded = await service.loadProfile('uid-abc');

      expect(loaded, isNotNull);
      expect(loaded!.farmName, 'Sunny Farm');
      expect(loaded.animalType, 'Chickens');
    });

    test('loadProfile returns null when doc does not exist', () async {
      final result = await service.loadProfile('nonexistent');
      expect(result, isNull);
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

```
flutter test test/services/auth_service_test.dart
```
Expected: FAIL — `AuthService` class not found.

- [ ] **Step 3: Implement AuthService**

Create `lib/services/auth_service.dart`:

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/farm_profile.dart';

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Future<UserCredential> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  Future<UserCredential> register(String email, String password) =>
      _auth.createUserWithEmailAndPassword(email: email, password: password);

  Future<void> signOut() => _auth.signOut();

  Future<FarmProfile?> loadProfile(String uid) async {
    final doc = await _db.collection('farms').doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return FarmProfile.fromMap(uid, doc.data()!);
  }

  Future<void> saveProfile(FarmProfile profile) =>
      _db.collection('farms').doc(profile.uid).set(profile.toMap());
}
```

- [ ] **Step 4: Run tests to verify they pass**

```
flutter test test/services/auth_service_test.dart
```
Expected: All 2 tests PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/services/auth_service.dart test/services/auth_service_test.dart
git commit -m "feat: add AuthService with Firebase Auth + Firestore profile storage"
```

---

### Task 4: Extract MainScreen + AuthGate widget

**Files:**
- Create: `lib/screens/main_screen.dart`
- Create: `lib/widgets/auth_gate.dart`

**Interfaces:**
- Consumes: `FirebaseAuth.instance.authStateChanges()`, `MainScreen` from `lib/screens/main_screen.dart`, `LoginScreen` from `lib/screens/auth/login_screen.dart`
- Produces: `MainScreen` widget (extracted from main.dart), `AuthGate` widget — renders `MainScreen` if user logged in, `LoginScreen` if not

> **Why extract MainScreen?** `main.dart` imports `auth_gate.dart`; `auth_gate.dart` needs `MainScreen` — circular if both in `main.dart`. Extracting `MainScreen` to its own file breaks the cycle.

- [ ] **Step 1: Create main_screen.dart**

Create `lib/screens/main_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import 'rabbit_list_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          DashboardScreen(),
          RabbitListScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets),
            label: 'Animals',
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Create AuthGate**

Create `lib/widgets/auth_gate.dart`:

```dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../screens/main_screen.dart';
import '../screens/auth/login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData) {
          return const MainScreen();
        }
        return const LoginScreen();
      },
    );
  }
}
```

- [ ] **Step 3: Verify no analysis errors**

```
flutter analyze lib/widgets/auth_gate.dart lib/screens/main_screen.dart
```
Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/screens/main_screen.dart lib/widgets/auth_gate.dart
git commit -m "feat: extract MainScreen, add AuthGate StreamBuilder"
```

---

### Task 5: LoginScreen

**Files:**
- Create: `lib/screens/auth/login_screen.dart`

**Interfaces:**
- Consumes: `AuthService` from `lib/services/auth_service.dart`, `RegisterScreen` from `lib/screens/auth/register_screen.dart`
- Produces: `LoginScreen` widget — calls `AuthService().signIn()`, navigates to `RegisterScreen` on tap

- [ ] **Step 1: Create LoginScreen**

Create `lib/screens/auth/login_screen.dart`:

```dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_emailCtrl.text.trim().isEmpty || _passwordCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email and password required')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await AuthService().signIn(_emailCtrl.text.trim(), _passwordCtrl.text);
      // AuthGate handles navigation on auth state change
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Login failed')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Farm Login',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            TextField(
              controller: _emailCtrl,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordCtrl,
              decoration: const InputDecoration(
                labelText: 'Password',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _signIn(),
            ),
            const SizedBox(height: 24),
            _loading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _signIn,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Login'),
                  ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RegisterScreen()),
              ),
              child: const Text('New farm? Register here'),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verify no analysis errors**

```
flutter analyze lib/screens/auth/login_screen.dart
```
Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/auth/login_screen.dart
git commit -m "feat: add LoginScreen with email/password form"
```

---

### Task 6: RegisterScreen

**Files:**
- Create: `lib/screens/auth/register_screen.dart`

**Interfaces:**
- Consumes: `AuthService` from `lib/services/auth_service.dart`, `OnboardingScreen` from `lib/screens/auth/onboarding_screen.dart`
- Produces: `RegisterScreen` widget — collects farm name + email + password, calls `AuthService().register()`, navigates to `OnboardingScreen(uid, farmName)`

- [ ] **Step 1: Create RegisterScreen**

Create `lib/screens/auth/register_screen.dart`:

```dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import 'onboarding_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _farmNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _farmNameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final farmName = _farmNameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (farmName.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All fields are required')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final cred = await AuthService().register(email, password);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OnboardingScreen(
            uid: cred.user!.uid,
            farmName: farmName,
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Registration failed')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Register Farm',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            TextField(
              controller: _farmNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Farm Name',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailCtrl,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordCtrl,
              decoration: const InputDecoration(
                labelText: 'Password (min 6 characters)',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _register(),
            ),
            const SizedBox(height: 24),
            _loading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _register,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Create Farm Account'),
                  ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verify no analysis errors**

```
flutter analyze lib/screens/auth/register_screen.dart
```
Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/auth/register_screen.dart
git commit -m "feat: add RegisterScreen with farm name + Firebase Auth registration"
```

---

### Task 7: OnboardingScreen

**Files:**
- Create: `lib/screens/auth/onboarding_screen.dart`

**Interfaces:**
- Consumes: `AuthService.saveProfile()`, `FarmProfile`, `MainScreen` from `lib/main.dart`
- Produces: `OnboardingScreen({required String uid, required String farmName})` — saves profile to Firestore, navigates to MainScreen on success

- [ ] **Step 1: Create OnboardingScreen**

Create `lib/screens/auth/onboarding_screen.dart`:

```dart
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
```

- [ ] **Step 2: Verify no analysis errors**

```
flutter analyze lib/screens/auth/onboarding_screen.dart
```
Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/auth/onboarding_screen.dart
git commit -m "feat: add OnboardingScreen with animal type chip selection and Firestore save"
```

---

### Task 8: Wire main.dart

**Files:**
- Modify: `lib/main.dart`

**Interfaces:**
- Consumes: `Firebase.initializeApp()`, `DefaultFirebaseOptions`, `AuthGate` from `lib/widgets/auth_gate.dart`
- Produces: App initialises Firebase before runApp; `home` is `AuthGate`

- [ ] **Step 1: Update main.dart**

Replace the full content of `lib/main.dart` with:

```dart
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'db/database_helper.dart';
import 'firebase_options.dart';
import 'widgets/auth_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.init();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Livestock Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}
```

- [ ] **Step 2: Verify no analysis errors**

```
flutter analyze lib/main.dart
```
Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/main.dart
git commit -m "feat: initialise Firebase in main, wire AuthGate as app root"
```

---

### Task 9: Update DashboardScreen

**Files:**
- Modify: `lib/screens/dashboard_screen.dart`

**Interfaces:**
- Consumes: `AuthService.loadProfile()`, `FirebaseAuth.instance.currentUser`, `AuthService.signOut()`
- Produces: Dashboard shows farm name in AppBar title, animal type as subtitle, logout button; stat card label uses `animalType` instead of hardcoded `'Rabbits'`

- [ ] **Step 1: Add imports + _profile state to DashboardScreen**

At the top of `lib/screens/dashboard_screen.dart`, add these imports after the existing ones:

```dart
import 'package:firebase_auth/firebase_auth.dart';
import '../models/farm_profile.dart';
import '../services/auth_service.dart';
```

In `_DashboardScreenState`, add the `_profile` field and `initState` after the existing `final _db = DatabaseHelper.instance;` line:

```dart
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
    // AuthGate handles navigation
  }
```

- [ ] **Step 2: Update AppBar in DashboardScreen.build()**

Replace the existing `appBar:` in the `build()` method (lines 214–220) with:

```dart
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
```

- [ ] **Step 3: Update hardcoded "Rabbits" stat card label**

Replace the `_StatCard` for rabbits count (lines ~241–245) with:

```dart
                  _StatCard(
                      value: '${rabbits.length}',
                      label: _profile?.animalType ?? 'Animals',
                      icon: Icons.pets,
                      color: Colors.green.shade700),
```

- [ ] **Step 4: Update empty state text**

Replace the `'No rabbits yet'` text and `'Add First Rabbit'` button label (lines ~419–433) with:

```dart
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
```

- [ ] **Step 5: Verify no analysis errors**

```
flutter analyze lib/screens/dashboard_screen.dart
```
Expected: `No issues found!`

- [ ] **Step 6: Run all tests**

```
flutter test
```
Expected: All tests PASS. If any fail, fix before committing.

- [ ] **Step 7: Commit**

```bash
git add lib/screens/dashboard_screen.dart
git commit -m "feat: dashboard shows farm name, animal type, logout button"
```

---

### Task 10: Push to GitHub

- [ ] **Step 1: Final analysis check**

```
flutter analyze
```
Expected: `No issues found!`

- [ ] **Step 2: Push all commits**

```bash
git push origin main
```
Expected: All 8 feature commits pushed to `https://github.com/martinotim3/LIVESTOCK-TRACKER.git`

- [ ] **Step 3: Manual smoke test**

Run `flutter run` (or `flutter run -d chrome` for web). Verify:
1. App shows login screen on cold start
2. "Register" navigates to RegisterScreen
3. Fill farm name + email + password → submit → OnboardingScreen appears
4. Select an animal chip (e.g. "Goats") → Continue → Dashboard shows farm name + "Goats" in AppBar
5. Logout → returns to LoginScreen
6. Login with same credentials → Dashboard loads with correct farm name + animal type
