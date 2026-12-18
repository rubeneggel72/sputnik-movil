import 'package:flutter/material.dart';

import 'api.dart';
import 'estado.dart';

const ink = Color(0xFFE8EEF6);
const muted = Color(0xFF9AABC0);
const paper = Color(0xFF0C121C);
const card = Color(0xFF162033);
const line = Color(0xFF2C3E56);
const blue = Color(0xFF3D7EC8);
const green = Color(0xFF3DDC84);

ThemeData temaSputnik() {
  const scheme = ColorScheme.dark(
    primary: blue,
    onPrimary: Colors.white,
    surface: card,
    onSurface: ink,
    error: Color(0xFFFF8D8D),
    secondary: green,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF121A28),
      foregroundColor: ink,
      elevation: 0,
      centerTitle: false,
    ),
    dividerColor: line,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: blue,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

InputDecoration campo({
  String? label,
  String? hint,
  Widget? prefixIcon,
  Widget? suffixIcon,
  bool denso = false,
}) {
  final borde = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: line),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    isDense: denso,
    filled: true,
    fillColor: const Color(0xFF101722),
    labelStyle: const TextStyle(color: muted),
    hintStyle: const TextStyle(color: muted),
    border: borde,
    enabledBorder: borde,
    focusedBorder: borde.copyWith(borderSide: const BorderSide(color: blue, width: 1.4)),
  );
}

String texto(Map<String, dynamic> item, String clave) {
  final valor = item[clave];
  if (valor == null) return '';
  return valor.toString();
}

String empresaDe(Map<String, dynamic> item) {
  final dato = item['empresa'];
  if (dato is Map && dato['etiqueta'] != null) return dato['etiqueta'].toString();
  return '';
}

Map<String, dynamic> mapa(dynamic valor) {
  if (valor is Map) return Map<String, dynamic>.from(valor);
  return {};
}

List<Map<String, dynamic>> lista(dynamic valor) {
  if (valor is! List) return [];
  return valor.map(mapa).toList();
}

class Tarjeta extends StatelessWidget {
  const Tarjeta({required this.child, this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(14), child: child),
      ),
    );
  }
}

class MarcaEmpresa extends StatelessWidget {
  const MarcaEmpresa(this.etiqueta, {super.key});

  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    if (etiqueta.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF24344C),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(etiqueta, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

class ChipEstado extends StatelessWidget {
  const ChipEstado(this.estado, this.etiqueta, {super.key});

  final String estado;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    if (etiqueta.isEmpty) return const SizedBox.shrink();
    final color = switch (estado) {
      'completado' => green,
      'parcial' => const Color(0xFFE6B15C),
      _ => muted,
    };
    return Text(etiqueta, style: TextStyle(color: color, fontWeight: FontWeight.w600));
  }
}

class FilaDato extends StatelessWidget {
  const FilaDato(this.etiqueta, this.valor, {super.key});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 118, child: Text(etiqueta, style: const TextStyle(color: muted))),
          Expanded(child: Text(valor.isEmpty ? '—' : valor)),
        ],
      ),
    );
  }
}

Future<void> avisar(BuildContext context, ApiException error) async {
  if (error.sesion) {
    await EstadoScope.of(context).expirar();
    return;
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.mensaje)));
}
