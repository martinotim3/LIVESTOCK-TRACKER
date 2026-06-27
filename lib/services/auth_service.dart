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

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<FarmProfile?> loadProfile(String uid) async {
    final doc = await _db.collection('farms').doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return FarmProfile.fromMap(uid, doc.data()!);
  }

  Future<void> saveProfile(FarmProfile profile) =>
      _db.collection('farms').doc(profile.uid).set(profile.toMap());
}
