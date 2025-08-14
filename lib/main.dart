import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'Pages/Login.dart';

void main () async{
  WidgetsFlutterBinding.ensureInitialized();
  if(kIsWeb){
    // Inicializar Firebase para web con la configuración específica
    await Firebase.initializeApp(
        options: const FirebaseOptions(
        apiKey: "AIzaSyBIIZMVkT2ntgXKb1me7xyiDOII6vAkUoU",
        authDomain: "yamarashi-575d9.firebaseapp.com",
        projectId: "yamarashi-575d9",
        storageBucket: "yamarashi-575d9.appspot.com",
        messagingSenderId: "293742368745",
        appId: "1:293742368745:web:848e6c47b89d4ed0471d78"));
  }else{
    // Inicializar Firebase para otras plataformas (Android, iOS, etc.)
    await Firebase.initializeApp();
  }
  // Después de inicializar Firebase, corre la aplicación
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gastos',
        theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const Login(),
    );
  }
}