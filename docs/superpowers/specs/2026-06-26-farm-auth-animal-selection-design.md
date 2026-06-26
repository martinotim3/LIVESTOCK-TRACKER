# Farm Auth + Animal Selection — Design Spec

**Date:** 2026-06-26  
**Project:** Rabbit Tracker Flutter App (`new doc`)  
**Feature:** Multi-farm login/registration with custom animal type selection

---

## Overview

Add Firebase Auth (email/password) so multiple farms can register and log in. Each farm stores a profile doc in Firestore (`farms/{uid}`) with their farm name and chosen animal type. All existing Hive-based tracking data (animals, feeding logs, health records, weight records) stays local — no migration.

---

## Architecture

```
App start
  └─ Firebase.initializeApp()
       └─ AuthGate (StreamBuilder on FirebaseAuth.authStateChanges())
            ├─ null user  → LoginScreen ↔ RegisterScreen → OnboardingScreen
            └─ logged-in  → load farms/{uid} from Firestore → MainScreen
```

**Auth:** Firebase Authentication, email + password only.  
**Cloud storage:** Firestore, one doc per farm: `farms/{uid}`.  
**Local storage:** Hive — untouched. All existing tracking data stays on-device.

---

## Data Model

### Firestore: `farms/{uid}`
```json
{
  "farmName": "string",
  "animalType": "string",
  "createdAt": "Timestamp"
}
```

### `FarmProfile` Dart model
```dart
class FarmProfile {
  final String uid;
  final String farmName;
  final String animalType;
  final DateTime createdAt;
}
```

---

## Screens & Components

### New files

| File | Purpose |
|---|---|
| `lib/models/farm_profile.dart` | FarmProfile model with toMap/fromMap |
| `lib/services/auth_service.dart` | signIn, register, signOut, loadProfile, saveProfile |
| `lib/widgets/auth_gate.dart` | StreamBuilder wrapping root navigation |
| `lib/screens/auth/login_screen.dart` | Email + password login form |
| `lib/screens/auth/register_screen.dart` | Farm name + email + password registration |
| `lib/screens/auth/onboarding_screen.dart` | Animal type selection (chips + free text) |

### Modified files

| File | Change |
|---|---|
| `pubspec.yaml` | Add `firebase_core`, `firebase_auth`, `cloud_firestore` |
| `lib/main.dart` | Add `Firebase.initializeApp()`, wrap app in `AuthGate` |
| `lib/screens/dashboard_screen.dart` | Show farm name + animal type in header |

---

## User Flows

### Registration
1. Open app → `AuthGate` detects no user → `LoginScreen`
2. Tap "Register" → `RegisterScreen` (farm name, email, password)
3. Submit → `FirebaseAuth.createUserWithEmailAndPassword()`
4. → `OnboardingScreen`: preset chips (Rabbits, Chickens, Goats, Cattle, Pigs, Sheep) + free-text field
5. Confirm → write `farms/{uid}` to Firestore → `MainScreen`

### Login
1. Open app → `AuthGate` detects no user → `LoginScreen`
2. Enter email + password → `FirebaseAuth.signInWithEmailAndPassword()`
3. Load `farms/{uid}` from Firestore → `MainScreen`

### Logout
- Logout button in dashboard → `FirebaseAuth.signOut()` → `AuthGate` redirects to `LoginScreen`

---

## Animal Type Selection (Onboarding)

Preset chips: `Rabbits`, `Chickens`, `Goats`, `Cattle`, `Pigs`, `Sheep`  
Custom option: free-text field below chips — selecting it clears chip selection.  
Validation: animal type must not be empty before proceeding.  
Stored as plain string in Firestore profile.

---

## Dashboard Changes

Show farm context in dashboard header:
- Farm name as title
- Animal type as subtitle
- Logout icon button in AppBar

All existing "Rabbit" / "rabbit" labels in UI are replaced with the farm's `animalType` string dynamically.

---

## Error Handling

- Wrong credentials → show `SnackBar` with Firebase error message
- Firestore write failure on onboarding → show error, allow retry (don't navigate away)
- Profile load failure on login → show error dialog with retry/logout options
- No network on login → Firebase SDK surfaces error; show SnackBar

---

## Out of Scope

- Password reset flow
- Cloud sync of Hive tracking data (future sprint)
- Multiple animal types per farm
- Farm profile editing after onboarding

---

## Dependencies to Add

```yaml
firebase_core: ^3.0.0
firebase_auth: ^5.0.0
cloud_firestore: ^5.0.0
```

> **Note:** Firebase project must exist with Android/iOS/Web app registered and `google-services.json` / `GoogleService-Info.plist` / `firebase_options.dart` in place before implementation. Run `flutterfire configure` to generate `firebase_options.dart`.
