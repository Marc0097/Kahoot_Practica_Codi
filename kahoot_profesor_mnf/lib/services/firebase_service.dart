import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseService {
  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;

  // Login anónimo
  static Future<void> login() async {
    if (_auth.currentUser == null) {
      await _auth.signInAnonymously();
    }
  }

  // Generar código único
  static Future<int> generateUniqueCode() async {
    int code;
    bool exists;
    do {
      code = Random().nextInt(900000) + 100000;
      final query = await _db
          .collection('games')
          .where('code', isEqualTo: code)
          .where('status', isEqualTo: 'waiting')
          .get();
      exists = query.docs.isNotEmpty;
    } while (exists);
    return code;
  }

  // Crear juego
  static Future<String> createGame() async {
    await login();
    final code = await generateUniqueCode();
    final doc = await _db.collection('games').add({
      'code': code,
      'status': 'waiting',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  // Stream de jugadores en tiempo real (ESTA ES LA FUNCIÓN QUE TE FALTABA)
  static Stream<QuerySnapshot> playersStream(String gameId) {
    return _db
        .collection('games')
        .doc(gameId)
        .collection('players')
        .orderBy('joinedAt')
        .snapshots();
  }
}
