// ============================================================
// main.dart
// ------------------------------------------------------------
// Punto de entrada de la aplicación.
// Aquí se inicializa Supabase (necesario para poder usar
// Supabase Storage, que es el servicio en la nube que usamos
// para subir y descargar imágenes) y luego se arranca la app
// mostrando la pantalla principal (HomePage).
//
// Se eligió Supabase en vez de Firebase porque su plan gratuito
// NO requiere tarjeta de crédito (a diferencia de Firebase Storage,
// que desde 2024/2026 exige el plan de pago Blaze).
// ============================================================

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/splash_screen.dart';

Future<void> main() async {
  // WidgetsFlutterBinding.ensureInitialized() es obligatorio cuando
  // se necesita ejecutar código asíncrono (como Supabase.initialize)
  // ANTES de correr runApp().
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa Supabase para esta app.
  // NOTA IMPORTANTE PARA EL EQUIPO:
  // "url" y "anonKey" se obtienen desde el panel de tu proyecto en
  // https://supabase.com -> Project Settings -> API.
  // Ver el archivo SETUP.md para el paso a paso completo.
  // NOTA: Supabase Storage aún tiene problemas con las nuevas
  // "Publishable keys" (sb_publishable_...) -> da error "Invalid
  // Compact JWS" al subir archivos. Por eso aquí usamos la clave
  // "anon" clásica (formato JWT, empieza con "eyJ..."), que sí
  // funciona correctamente con Storage. Se obtiene en:
  // Project Settings > API Keys > pestaña "Legacy anon, service_role API keys".
  await Supabase.initialize(
    url: 'https://udmhrxfekozwleioqmpr.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVkbWhyeGZla296d2xlaW9xbXByIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODQyOTQ3NjcsImV4cCI6MjA5OTg3MDc2N30.Z5sM-pEIhZDpXWURDmaZKI0tgc8Amaw1fdpDfzqS2NE', // <-- pega aquí tu clave "anon" (empieza con eyJ...)
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cámara y Gestión de Imágenes en la Nube',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
      ),
      // HomePage es la pantalla principal de la app (ver home_page.dart)
      home: const SplashScreen(),
    );
  }
}