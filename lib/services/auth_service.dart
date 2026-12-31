import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Handles all Firebase Auth calls and initial user profile creation
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> authStateChanges() => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> signIn(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw 'Enter email and password';
    }
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Creates Auth user and Firestore profile in one flow.
  // Staff pick their organization after sign-in so Firestore rules stay locked.
  Future<void> signUp({
    required String email,
    required String password,
    required String role,
    String orgName = '',
    String branch = '',
    String category = 'Cafés',
  }) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || password.length < 6) {
      throw 'Enter a valid email and 6+ character password';
    }
    if (role == 'admin' && (orgName.trim().isEmpty || branch.trim().isEmpty)) {
      throw 'Enter organization name and branch';
    }

    final cred = await _auth.createUserWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );
    final uid = cred.user!.uid;

    final batch = _db.batch();
    batch.set(_db.doc('users/$uid'), {
      'email': cleanEmail,
      'role': role,
      'orgId': role == 'admin' ? uid : '',
      'status': role == 'staff' ? 'pending' : 'approved',
    });

    if (role == 'admin') {
      batch.set(_db.doc('orgs/$uid'), {
        'name': orgName.trim(),
        'branch': branch.trim(),
        'category': category,
      });
      if (category == 'Cafés') {
        batch.set(_db.doc('orgs/$uid/services/food'), {
          'name': 'Food order',
          'limit': 100,
        });
      }
    }

    try {
      await batch.commit();
    } catch (e) {
      // Remove the auth user if profile setup fails so they are not stuck
      try {
        await cred.user?.delete();
      } catch (_) {}
      rethrow;
    }
  }

  Future<void> signOut() => _auth.signOut();
}
