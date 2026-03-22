import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firebase_service.dart';

// ─── Lista de preguntas del Kahoot ───────────────────────────────────────────
const List<Map<String, dynamic>> kQuestions = [
  {
    'question': '¿Cuánto es 1 + 1?',
    'options': ['1', '2', '3', '4'],
    'correct': 1, // índice 0-based de la respuesta correcta
  },
  {
    'question': '¿Cuánto es 5 x 5?',
    'options': ['10', '20', '25', '30'],
    'correct': 2,
  },
  {
    'question': '¿Cuánto es 77 + 33?',
    'options': ['100', '104', '110', '120'],
    'correct': 2,
  },
];

// Colors for the 4 answer buttons (Kahoot style)
const List<Color> kAnswerColors = [
  Color(0xFFE21B3C), // rojo
  Color(0xFF1368CE), // azul
  Color(0xFFD89E00), // amarillo
  Color(0xFF26890C), // verde
];

const List<IconData> kAnswerIcons = [
  Icons.change_history, // triángulo
  Icons.diamond,
  Icons.circle,
  Icons.crop_square,
];

class TeacherScreen extends StatefulWidget {
  const TeacherScreen({super.key});

  @override
  State<TeacherScreen> createState() => _TeacherScreenState();
}

class _TeacherScreenState extends State<TeacherScreen> {
  String? gameId;
  int? gameCode;
  // -1 = sala de espera, 0-2 = pregunta activa, 3 = juego terminado
  int currentQuestion = -1;

  // Envía la siguiente pregunta a Firestore para que los alumnos la vean
  Future<void> _sendQuestion(int index) async {
    if (gameId == null) return;
    await FirebaseFirestore.instance.collection('games').doc(gameId).update({
      'status': 'playing',
      'currentQuestion': index,
      'questionStartedAt': FieldValue.serverTimestamp(),
    });
    setState(() => currentQuestion = index);
  }

  // Termina el juego
  Future<void> _endGame() async {
    if (gameId == null) return;
    await FirebaseFirestore.instance.collection('games').doc(gameId).update({
      'status': 'finished',
      'currentQuestion': -1,
    });
    setState(() => currentQuestion = 3);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF46178F), // fondo morado Kahoot
      appBar: AppBar(
        title: const Text('Profesor - Mini Kahoot'),
        backgroundColor: const Color(0xFF46178F),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Botón crear partida ──────────────────────────────────────
            if (gameId == null)
              ElevatedButton.icon(
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Crear Kahoot', style: TextStyle(fontSize: 18)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF46178F),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  final id = await FirebaseService.createGame();
                  final doc = await FirebaseFirestore.instance
                      .collection('games')
                      .doc(id)
                      .get();
                  setState(() {
                    gameId = id;
                    gameCode = doc['code'];
                    currentQuestion = -1;
                  });
                },
              ),

            // ── Panel de juego activo ────────────────────────────────────
            if (gameId != null) ...[
              // Código del juego
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Text('PIN del juego', style: TextStyle(fontSize: 14, color: Colors.grey)),
                    Text(
                      '$gameCode',
                      style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xFF46178F)),
                    ),
                  ],
                ),
              ),

              // ── SALA DE ESPERA ───────────────────────────────────────
              if (currentQuestion == -1) ...[
                const Text(
                  'Alumnos conectados:',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseService.playersStream(gameId!),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.white));
                      final docs = snapshot.data!.docs;
                      if (docs.isEmpty) {
                        return const Center(
                          child: Text('Esperando alumnos...', style: TextStyle(color: Colors.white70, fontSize: 16)),
                        );
                      }
                      return ListView(
                        children: docs.map((doc) {
                          return Card(
                            color: Colors.white10,
                            child: ListTile(
                              leading: const Icon(Icons.person, color: Colors.white),
                              title: Text(doc['name'] ?? 'Sin nombre',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('¡Empezar! (Pregunta 1)', style: TextStyle(fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF26890C),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _sendQuestion(0),
                ),
              ],

              // ── PREGUNTA ACTIVA ──────────────────────────────────────
              if (currentQuestion >= 0 && currentQuestion < kQuestions.length) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Pregunta ${currentQuestion + 1} de ${kQuestions.length}',
                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        kQuestions[currentQuestion]['question'],
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                // Mostrar las 4 opciones (solo visual, sin responder)
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 2.5,
                  children: List.generate(4, (i) {
                    final options = kQuestions[currentQuestion]['options'] as List<String>;
                    final isCorrect = i == kQuestions[currentQuestion]['correct'];
                    return Container(
                      decoration: BoxDecoration(
                        color: kAnswerColors[i],
                        borderRadius: BorderRadius.circular(8),
                        border: isCorrect
                            ? Border.all(color: Colors.yellow, width: 3)
                            : null,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Row(
                        children: [
                          Icon(kAnswerIcons[i], color: Colors.white, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              options[i],
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                          if (isCorrect) const Icon(Icons.check_circle, color: Colors.yellow, size: 18),
                        ],
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                // Botón siguiente/terminar
                ElevatedButton.icon(
                  icon: Icon(currentQuestion < kQuestions.length - 1
                      ? Icons.skip_next
                      : Icons.flag),
                  label: Text(
                    currentQuestion < kQuestions.length - 1
                        ? 'Siguiente pregunta (${currentQuestion + 2})'
                        : 'Terminar juego',
                    style: const TextStyle(fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: currentQuestion < kQuestions.length - 1
                        ? const Color(0xFF1368CE)
                        : const Color(0xFFE21B3C),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    if (currentQuestion < kQuestions.length - 1) {
                      _sendQuestion(currentQuestion + 1);
                    } else {
                      _endGame();
                    }
                  },
                ),
                // Ver respuestas en tiempo real
                const SizedBox(height: 12),
                const Text('Respuestas recibidas:', style: TextStyle(color: Colors.white70)),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: gameId != null
                        ? FirebaseFirestore.instance
                            .collection('games')
                            .doc(gameId)
                            .collection('answers')
                            .where('questionIndex', isEqualTo: currentQuestion)
                            .snapshots()
                        : const Stream.empty(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const SizedBox();
                      final docs = snapshot.data!.docs;
                      return ListView(
                        children: docs.map((doc) {
                          final chosen = doc['chosen'] as int;
                          final isOk = chosen == kQuestions[currentQuestion]['correct'];
                          return ListTile(
                            leading: Icon(isOk ? Icons.check_circle : Icons.cancel,
                                color: isOk ? Colors.greenAccent : Colors.redAccent),
                            title: Text(doc['playerName'] ?? '',
                                style: const TextStyle(color: Colors.white)),
                            trailing: Text(
                              (kQuestions[currentQuestion]['options'] as List<String>)[chosen],
                              style: TextStyle(
                                color: kAnswerColors[chosen],
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
              ],

              // ── JUEGO TERMINADO ──────────────────────────────────────
              if (currentQuestion == 3) ...[
                const Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.emoji_events, size: 80, color: Colors.amber),
                        SizedBox(height: 16),
                        Text(
                          '¡Juego terminado!',
                          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Gracias por jugar',
                          style: TextStyle(fontSize: 16, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}