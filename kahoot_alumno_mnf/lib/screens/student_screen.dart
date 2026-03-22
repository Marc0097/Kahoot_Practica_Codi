import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ─── Mismas preguntas que en el proyecto del profesor ────────────────────────
const List<Map<String, dynamic>> kQuestions = [
  {
    'question': '¿Cuánto es 1 + 1?',
    'options': ['1', '2', '3', '4'],
    'correct': 1,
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

// Colores estilo Kahoot para cada opción
const List<Color> kAnswerColors = [
  Color(0xFFE21B3C),
  Color(0xFF1368CE),
  Color(0xFFD89E00),
  Color(0xFF26890C),
];

const List<IconData> kAnswerIcons = [
  Icons.change_history,
  Icons.diamond,
  Icons.circle,
  Icons.crop_square,
];

class StudentScreen extends StatefulWidget {
  const StudentScreen({super.key});

  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  bool isLoading = false;

  // Estado tras unirse
  String? gameId;
  String? playerName;
  String? playerId;

  // ─── Cuando el alumno pulsa ENTRAR ─────────────────────────────────────────
  Future<void> joinGame() async {
    FocusScope.of(context).unfocus();
    final name = _nameController.text.trim();
    final codeString = _codeController.text.trim();

    if (name.isEmpty || codeString.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, rellena nombre y código')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final int code = int.parse(codeString);
      final query = await FirebaseFirestore.instance
          .collection('games')
          .where('code', isEqualTo: code)
          .where('status', isEqualTo: 'waiting')
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        throw 'No existe ninguna partida con ese código o ya ha empezado.';
      }

      final gId = query.docs.first.id;

      // Añadir jugador
      final playerDoc = await FirebaseFirestore.instance
          .collection('games')
          .doc(gId)
          .collection('players')
          .add({
        'name': name,
        'score': 0,
        'joinedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      setState(() {
        gameId = gId;
        playerName = name;
        playerId = playerDoc.id;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // ─── El alumno responde una opción ─────────────────────────────────────────
  Future<void> _answer(int questionIndex, int chosenIndex, DocumentSnapshot gameSnap) async {
    if (gameId == null) return;

    // 1. Guardar respuesta en Firestore
    await FirebaseFirestore.instance
        .collection('games')
        .doc(gameId)
        .collection('answers')
        .add({
      'playerName': playerName,
      'playerId': playerId,
      'questionIndex': questionIndex,
      'chosen': chosenIndex,
      'answeredAt': FieldValue.serverTimestamp(),
    });

    // 2. Si es correcta, sumar 1000 puntos
    final correct = kQuestions[questionIndex]['correct'] as int;
    if (chosenIndex == correct) {
      await FirebaseFirestore.instance
          .collection('games')
          .doc(gameId)
          .collection('players')
          .doc(playerId)
          .update({'score': FieldValue.increment(1000)});
    }
  }

  // ─── BUILD PRINCIPAL ────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    // Si aún no se ha unido → pantalla de login
    if (gameId == null) {
      return _buildJoinScreen();
    }

    // Una vez unido, escucha el estado del juego
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('games').doc(gameId).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor: const Color(0xFF46178F),
            body: const Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        }

        final game = snapshot.data!;
        final status = game['status'] as String;
        final currentQ = game.data().toString().contains('currentQuestion')
            ? game['currentQuestion'] as int
            : -1;

        if (status == 'waiting') {
          return _buildWaitingScreen();
        } else if (status == 'playing' && currentQ >= 0 && currentQ < kQuestions.length) {
          return _buildQuestionScreen(currentQ, game);
        } else if (status == 'finished') {
          return _buildFinishedScreen();
        }

        return _buildWaitingScreen();
      },
    );
  }

  // ─── Pantalla de login ──────────────────────────────────────────────────────
  Widget _buildJoinScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFF46178F),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.school, size: 80, color: Colors.white),
              const SizedBox(height: 16),
              const Text(
                'Únete al Kahoot',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 40),
              TextField(
                controller: _nameController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Tu Nombre',
                  labelStyle: const TextStyle(color: Colors.white70),
                  prefixIcon: const Icon(Icons.person, color: Colors.white70),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.white54),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'PIN del Juego',
                  labelStyle: const TextStyle(color: Colors.white70),
                  prefixIcon: const Icon(Icons.lock, color: Colors.white70),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.white54),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              isLoading
                  ? const Center(child: CircularProgressIndicator(color: Colors.white))
                  : ElevatedButton(
                      onPressed: joinGame,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF46178F),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      child: const Text('ENTRAR A LA PARTIDA'),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Sala de espera ─────────────────────────────────────────────────────────
  Widget _buildWaitingScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFF46178F),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Colors.white),
            const SizedBox(height: 24),
            Text(
              '¡Hola, $playerName!',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 8),
            const Text(
              'Esperando a que el profesor empiece...',
              style: TextStyle(fontSize: 16, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Pantalla de pregunta ───────────────────────────────────────────────────
  Widget _buildQuestionScreen(int qIndex, DocumentSnapshot gameSnap) {
    final q = kQuestions[qIndex];
    final options = q['options'] as List<String>;

    // Comprobar si ya respondió esta pregunta
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('games')
          .doc(gameId)
          .collection('answers')
          .where('playerId', isEqualTo: playerId)
          .where('questionIndex', isEqualTo: qIndex)
          .snapshots(),
      builder: (context, answerSnap) {
        final alreadyAnswered =
            answerSnap.hasData && answerSnap.data!.docs.isNotEmpty;

        int? myAnswer;
        bool myAnswerCorrect = false;
        if (alreadyAnswered) {
          myAnswer = answerSnap.data!.docs.first['chosen'] as int;
          myAnswerCorrect = myAnswer == q['correct'];
        }

        return Scaffold(
          backgroundColor: const Color(0xFF46178F),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Cabecera
                  Text(
                    'Pregunta ${qIndex + 1} / ${kQuestions.length}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  // Texto de la pregunta
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      q['question'],
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 24),

                  if (alreadyAnswered) ...[
                    // Feedback tras responder
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              myAnswerCorrect ? Icons.check_circle : Icons.cancel,
                              size: 80,
                              color: myAnswerCorrect ? Colors.greenAccent : Colors.redAccent,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              myAnswerCorrect ? '¡Correcto! +1000 pts' : '¡Incorrecto!',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tu respuesta: ${options[myAnswer!]}',
                              style: TextStyle(color: kAnswerColors[myAnswer], fontSize: 16),
                            ),
                            if (!myAnswerCorrect) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Correcta: ${options[q['correct']]}',
                                style: const TextStyle(color: Colors.greenAccent, fontSize: 16),
                              ),
                            ],
                            const SizedBox(height: 24),
                            const Text(
                              'Esperando al profesor...',
                              style: TextStyle(color: Colors.white54, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    // Botones de respuesta (2x2)
                    Expanded(
                      child: GridView.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        children: List.generate(4, (i) {
                          return GestureDetector(
                            onTap: () => _answer(qIndex, i, gameSnap),
                            child: Container(
                              decoration: BoxDecoration(
                                color: kAnswerColors[i],
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: kAnswerColors[i].withAlpha(128),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(kAnswerIcons[i], color: Colors.white, size: 30),
                                  const SizedBox(height: 8),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    child: Text(
                                      options[i],
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ─── Pantalla de fin de juego ───────────────────────────────────────────────
  Widget _buildFinishedScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFF46178F),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.emoji_events, size: 100, color: Colors.amber),
            const SizedBox(height: 24),
            const Text(
              '¡Juego terminado!',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              'Gracias por jugar, $playerName',
              style: const TextStyle(fontSize: 18, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}