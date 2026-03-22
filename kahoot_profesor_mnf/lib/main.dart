import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/teacher_screen.dart';

void main() async {
  // Asegura que el motor de Flutter esté listo antes de llamar a código nativo
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa Firebase usando la configuración del archivo google-services.json
  await Firebase.initializeApp();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mini Kahoot - Profesor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(), // Tema oscuro para que se vea "hacker"
      home: const TeacherScreen(),
    );
  }
}