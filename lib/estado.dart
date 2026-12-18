import 'package:flutter/material.dart';

import 'api.dart';

class Estado extends ChangeNotifier {
  Estado(this.api);

  final Api api;
  final nav = GlobalKey<NavigatorState>();
  Map<String, dynamic>? sesion;
  bool listo = false;

  Future<void> iniciar() async {
    try {
      await api.cargar();
      if (api.cookie != null) {
        try {
          sesion = await api.get('/api/sesion');
        } on ApiException catch (error) {
          sesion = null;
          if (error.sesion) await api.guardar();
        }
      }
    } catch (_) {
      sesion = null;
    }
    listo = true;
    notifyListeners();
  }

  Future<void> entrar({
    required String servidor,
    required String email,
    required String password,
  }) async {
    api.fijarServidor(servidor);
    await api.guardar();
    sesion = await api.post('/api/login', {
      'email': email.trim(),
      'password': password,
    });
    await api.guardar();
    notifyListeners();
  }

  Future<void> salir() async {
    try {
      await api.post('/api/logout', {});
    } on ApiException {
      // La sesión local se cierra igual si el servidor no responde.
    }
    await _cerrar();
  }

  Future<void> expirar() async {
    await _cerrar();
  }

  Future<void> _cerrar() async {
    api.cookie = null;
    sesion = null;
    await api.guardar();
    nav.currentState?.popUntil((route) => route.isFirst);
    notifyListeners();
  }
}

class EstadoScope extends InheritedNotifier<Estado> {
  const EstadoScope({required Estado estado, required super.child, super.key})
      : super(notifier: estado);

  static Estado of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<EstadoScope>();
    assert(scope != null, 'EstadoScope no está en el árbol');
    return scope!.notifier!;
  }
}
