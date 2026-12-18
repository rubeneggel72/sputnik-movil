import 'package:flutter/material.dart';

import '../estado.dart';
import '../ui.dart';
import 'captura.dart';
import 'entregas.dart';
import 'expedicion.dart';
import 'productos.dart';
import 'recepcion.dart';

class InicioPantalla extends StatelessWidget {
  const InicioPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = EstadoScope.of(context).sesion ?? {};
    final usuario = mapa(sesion['usuario']);
    final nombre = texto(usuario, 'nombre').isEmpty ? texto(usuario, 'email') : texto(usuario, 'nombre');
    final modulos = lista(sesion['modulos']);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sputnik'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () => EstadoScope.of(context).salir(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Text('Bienvenido', style: const TextStyle(color: muted)),
          const SizedBox(height: 2),
          Text(nombre, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(texto(usuario, 'nivelEtiqueta'), style: const TextStyle(color: muted)),
          const SizedBox(height: 22),
          if (modulos.isEmpty)
            const Tarjeta(
              child: Text('Tu usuario no tiene logística habilitada en el celular.'),
            ),
          for (final modulo in modulos) ...[
            Tarjeta(
              onTap: () => _abrir(context, texto(modulo, 'id')),
              child: Row(
                children: [
                  Icon(_icono(texto(modulo, 'id')), color: blue),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(texto(modulo, 'titulo'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                        Text(texto(modulo, 'grupo'), style: const TextStyle(color: muted, fontSize: 13)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: muted),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  IconData _icono(String id) {
    return switch (id) {
      'captura' => Icons.photo_camera_outlined,
      'productos' => Icons.inventory_2_outlined,
      'recepcion' => Icons.move_to_inbox_outlined,
      'expedicion' => Icons.local_shipping_outlined,
      'entregas' => Icons.receipt_long_outlined,
      _ => Icons.folder_outlined,
    };
  }

  void _abrir(BuildContext context, String id) {
    final pagina = switch (id) {
      'captura' => const CapturaPantalla(),
      'productos' => const ProductosPantalla(),
      'recepcion' => const RecepcionPantalla(),
      'expedicion' => const ExpedicionPantalla(),
      'entregas' => const EntregasPantalla(),
      _ => null,
    };
    if (pagina == null) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => pagina));
  }
}
