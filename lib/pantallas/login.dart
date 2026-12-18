import 'package:flutter/material.dart';

import '../api.dart';
import '../estado.dart';
import '../ui.dart';

class LoginPantalla extends StatefulWidget {
  const LoginPantalla({super.key});

  @override
  State<LoginPantalla> createState() => _LoginPantallaState();
}

class _LoginPantallaState extends State<LoginPantalla> {
  final _servidor = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _oculto = true;
  bool _entrando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _servidor.text = EstadoScope.of(context).api.base;
    });
  }

  @override
  void dispose() {
    _servidor.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    setState(() {
      _entrando = true;
      _error = null;
    });
    try {
      await EstadoScope.of(context).entrar(
        servidor: _servidor.text,
        email: _email.text,
        password: _password.text,
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.mensaje);
    } finally {
      if (mounted) setState(() => _entrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Sputnik', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text('ERP', style: TextStyle(color: muted, fontSize: 16)),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _servidor,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    decoration: campo(
                      label: 'Servidor',
                      hint: 'http://192.168.0.10:3000',
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'En el emulador de Android Studio esta dirección llega a esta PC. En un teléfono usá la IP de la computadora.',
                    style: TextStyle(color: muted, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    textInputAction: TextInputAction.next,
                    decoration: campo(label: 'Email'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: _oculto,
                    onSubmitted: (_) => _entrando ? null : _entrar(),
                    decoration: campo(
                      label: 'Contraseña',
                      suffixIcon: IconButton(
                        tooltip: _oculto ? 'Mostrar' : 'Ocultar',
                        onPressed: () => setState(() => _oculto = !_oculto),
                        icon: Icon(_oculto ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(_error!, style: const TextStyle(color: Color(0xFFFF8D8D))),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _entrando ? null : _entrar,
                    child: Text(_entrando ? 'Ingresando…' : 'Ingresar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
