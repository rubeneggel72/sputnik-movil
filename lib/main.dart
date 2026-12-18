import 'package:flutter/material.dart';

import 'estado.dart';
import 'pantallas/inicio.dart';
import 'pantallas/login.dart';
import 'ui.dart';
import 'api.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final estado = Estado(Api());
  runApp(SputnikApp(estado: estado));
  estado.iniciar();
}

class SputnikApp extends StatelessWidget {
  const SputnikApp({required this.estado, super.key});

  final Estado estado;

  @override
  Widget build(BuildContext context) {
    return EstadoScope(
      estado: estado,
      child: MaterialApp(
        title: 'Sputnik',
        debugShowCheckedModeBanner: false,
        theme: temaSputnik(),
        navigatorKey: estado.nav,
        home: const Raiz(),
      ),
    );
  }
}

class Raiz extends StatelessWidget {
  const Raiz({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    if (!estado.listo) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (estado.sesion == null) return const LoginPantalla();
    return const InicioPantalla();
  }
}
