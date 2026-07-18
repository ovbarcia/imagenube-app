// ============================================================
// splash_screen.dart
// ------------------------------------------------------------
// Pantalla de bienvenida/inicio (splash screen).
// Se muestra brevemente al abrir la app, antes de ir directo a la
// pantalla principal (HomePage). Sirve para dar una transición más
// suave y evitar que la app se sienta "abrupta" al abrir.
//
// Cómo funciona:
//   1. Se muestra un ícono, el nombre de la app y un indicador de
//      carga durante un par de segundos (Future.delayed).
//   2. Al terminar el tiempo, se navega a HomePage reemplazando esta
//      pantalla (pushReplacement), para que el usuario no pueda
//      "volver" al splash con el botón de atrás.
// ============================================================

import 'package:flutter/material.dart';

import 'home_page.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // Controlador de una animación simple de aparición (fade-in), para
  // que el ícono y el texto no aparezcan de golpe.
  late final AnimationController _controlador;
  late final Animation<double> _opacidad;

  @override
  void initState() {
    super.initState();

    _controlador = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();

    _opacidad = CurvedAnimation(
      parent: _controlador,
      curve: Curves.easeIn,
    );

    _irAHomeDespuesDeUnTiempo();
  }

  /// Espera un par de segundos (tiempo del splash) y luego navega a
  /// HomePage, reemplazando esta pantalla en la pila de navegación.
  Future<void> _irAHomeDespuesDeUnTiempo() async {
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomePage()),
    );
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 149, 84, 223),
      body: Center(
        child: FadeTransition(
          opacity: _opacidad,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Ícono representativo de la app (cámara + nube).
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add_a_photo_outlined,
                  size: 64,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Imágenes: Local y Nube',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Cámara, galería y almacenamiento en la nube',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 32),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}