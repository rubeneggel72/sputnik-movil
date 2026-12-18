import 'package:flutter/material.dart';

import '../api.dart';
import '../estado.dart';
import '../lista.dart';
import '../ui.dart';

class ProductosPantalla extends StatelessWidget {
  const ProductosPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return ListaRemota(
      titulo: 'Productos',
      ruta: '/api/productos',
      pista: 'código+nombre',
      vacio: 'Todavía no hay productos.',
      item: (item) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(texto(item, 'codigo').isEmpty ? 'Sin código' : texto(item, 'codigo'),
              style: const TextStyle(color: muted, fontSize: 13)),
          const SizedBox(height: 2),
          Text(texto(item, 'nombre').isEmpty ? '—' : texto(item, 'nombre'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(
            '${texto(item, 'existenciaTexto')} ${texto(item, 'unidad')}'.trim(),
            style: const TextStyle(color: green, fontWeight: FontWeight.w700),
          ),
          if (texto(item, 'categoria').isNotEmpty)
            Text(texto(item, 'categoria'), style: const TextStyle(color: muted, fontSize: 13)),
        ],
      ),
      alTocar: (context, item) {
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ProductoDetalle(id: (item['id'] as num).toInt()),
        ));
      },
    );
  }
}

class ProductoDetalle extends StatefulWidget {
  const ProductoDetalle({required this.id, super.key});

  final int id;

  @override
  State<ProductoDetalle> createState() => _ProductoDetalleState();
}

class _ProductoDetalleState extends State<ProductoDetalle> {
  Map<String, dynamic>? _producto;
  String? _error;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final data = await EstadoScope.of(context).api.get('/api/productos/${widget.id}');
      if (!mounted) return;
      setState(() {
        _producto = data;
        _cargando = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      await avisar(context, error);
      if (!mounted || error.sesion) return;
      setState(() {
        _cargando = false;
        _error = error.mensaje;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final producto = _producto;
    return Scaffold(
      appBar: AppBar(title: Text(producto == null ? 'Producto' : (texto(producto, 'codigo').isEmpty ? 'Producto' : texto(producto, 'codigo')))),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Tarjeta(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_error!),
                        const SizedBox(height: 12),
                        FilledButton(onPressed: _cargar, child: const Text('Reintentar')),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Tarjeta(
                      child: Column(
                        children: [
                          FilaDato('Código', texto(producto!, 'codigo')),
                          FilaDato('Nombre', texto(producto, 'nombre')),
                          FilaDato('Categoría', texto(producto, 'categoria')),
                          FilaDato('Unidad', texto(producto, 'unidad')),
                          FilaDato('Existencia', texto(producto, 'existenciaTexto')),
                          if (texto(producto, 'minimoTexto').isNotEmpty)
                            FilaDato('Mínimo', texto(producto, 'minimoTexto')),
                          if (texto(producto, 'barcode').isNotEmpty)
                            FilaDato('Código de barras', texto(producto, 'barcode')),
                        ],
                      ),
                    ),
                    if (texto(producto, 'descripcion').isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Tarjeta(child: Text(texto(producto, 'descripcion'))),
                    ],
                    const SizedBox(height: 18),
                    const Text('Por almacén', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    if (lista(producto['bases']).isEmpty)
                      const Tarjeta(child: Text('Sin existencia por almacén.'))
                    else
                      for (final base in lista(producto['bases'])) ...[
                        Tarjeta(
                          child: Row(
                            children: [
                              Expanded(child: Text(texto(base, 'almacen').isEmpty ? '—' : texto(base, 'almacen'))),
                              Text(texto(base, 'cantidadTexto'), style: const TextStyle(fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
    );
  }
}
