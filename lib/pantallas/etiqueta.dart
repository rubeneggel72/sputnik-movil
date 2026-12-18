import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../estado.dart';
import '../ui.dart';

class EtiquetaPantalla extends StatefulWidget {
  const EtiquetaPantalla({super.key});

  @override
  State<EtiquetaPantalla> createState() => _EtiquetaPantallaState();
}

class _EtiquetaPantallaState extends State<EtiquetaPantalla> {
  final _picker = ImagePicker();
  List<int>? _bytes;
  bool _leyendo = false;
  String? _error;
  String _estado = '';
  Map<String, dynamic> _leido = {};
  String _lectura = '';
  String _lecturaError = '';
  List<Map<String, dynamic>> _items = [];
  Map<String, dynamic>? _producto;

  Future<void> _foto(ImageSource origen) async {
    final tomada = await _picker.pickImage(
      source: origen,
      preferredCameraDevice: CameraDevice.rear,
      maxWidth: 2400,
      imageQuality: 95,
    );
    if (tomada == null || !mounted) return;
    final bytes = await tomada.readAsBytes();
    if (!mounted) return;
    setState(() {
      _bytes = bytes;
      _error = null;
      _estado = '';
      _producto = null;
      _items = [];
    });
  }

  Future<void> _leer() async {
    final bytes = _bytes;
    if (bytes == null || _leyendo) return;
    setState(() {
      _leyendo = true;
      _error = null;
      _producto = null;
      _items = [];
      _estado = '';
    });
    try {
      final data = await EstadoScope.of(context).api.leerEtiqueta(bytes);
      if (!mounted) return;
      setState(() {
        _leyendo = false;
        _estado = texto(data, 'estado');
        _leido = mapa(data['leido']);
        _lectura = texto(data, 'lectura');
        _lecturaError = texto(data, 'lecturaError');
        _items = lista(data['items']);
        _producto = data['producto'] is Map ? mapa(data['producto']) : null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      await avisar(context, error);
      if (!mounted || error.sesion) return;
      setState(() {
        _leyendo = false;
        _error = error.mensaje;
      });
    }
  }

  Future<void> _abrir(Map<String, dynamic> item) async {
    final id = item['id'];
    if (id == null || _leyendo) return;
    setState(() {
      _leyendo = true;
      _error = null;
    });
    try {
      final data = await EstadoScope.of(context).api.get('/api/productos/$id/ficha');
      if (!mounted) return;
      setState(() {
        _leyendo = false;
        _producto = data;
        _estado = 'unico';
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      await avisar(context, error);
      if (!mounted || error.sesion) return;
      setState(() {
        _leyendo = false;
        _error = error.mensaje;
      });
    }
  }

  void _otra() {
    setState(() {
      _bytes = null;
      _error = null;
      _estado = '';
      _producto = null;
      _items = [];
      _leido = {};
      _lectura = '';
      _lecturaError = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final producto = _producto;
    return Scaffold(
      appBar: AppBar(title: Text(producto == null ? 'Etiquetas' : _titulo(producto))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (producto != null) ...[
            const Text('Solo lectura', style: TextStyle(color: muted)),
            const SizedBox(height: 10),
            FichaProducto(producto),
            const SizedBox(height: 12),
            if (_items.length > 1)
              OutlinedButton(onPressed: _leyendo ? null : () => setState(() => _producto = null), child: const Text('Elegir otro')),
            const SizedBox(height: 8),
            FilledButton(onPressed: _otra, child: const Text('Escanear otra')),
          ] else if (_estado == 'varios') ...[
            const Text('Hay varios productos. Elegí el que corresponde.', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            _leidoVista(),
            const SizedBox(height: 12),
            for (final item in _items) ...[
              Tarjeta(
                onTap: _leyendo ? null : () => _abrir(item),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(texto(item, 'codigo').isEmpty ? 'Sin referencia' : texto(item, 'codigo'), style: const TextStyle(color: muted, fontSize: 13)),
                    const SizedBox(height: 2),
                    Text(texto(item, 'nombre').isEmpty ? '—' : texto(item, 'nombre'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    if (texto(item, 'barcode').isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(texto(item, 'barcode'), style: const TextStyle(color: muted, fontSize: 13)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            TextButton(onPressed: _leyendo ? null : _otra, child: const Text('Escanear otra')),
          ] else ...[
            const Text('Fotografíá la etiqueta completa.', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text(
              'Se lee el código de barras, el QR y el texto impreso. Con el nombre, la referencia o el código se busca el producto.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 14),
            if (_bytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(Uint8List.fromList(_bytes!), fit: BoxFit.contain),
              ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _leyendo ? null : () => _foto(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(_bytes == null ? 'Sacar foto' : 'Sacar otra'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _leyendo ? null : () => _foto(ImageSource.gallery),
              child: const Text('Elegir de la galería'),
            ),
            if (_bytes != null) ...[
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _leyendo ? null : _leer,
                child: Text(_leyendo ? 'Leyendo…' : 'Leer etiqueta'),
              ),
            ],
            if (_estado == 'ninguno') ...[
              const SizedBox(height: 16),
              const Tarjeta(child: Text('No hay un producto con lo que se leyó de la etiqueta.')),
              const SizedBox(height: 10),
              _leidoVista(),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Color(0xFFFF8D8D))),
            ],
          ],
          if (_leyendo && producto == null) ...[
            const SizedBox(height: 18),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }

  String _titulo(Map<String, dynamic> producto) {
    final nombre = texto(producto, 'nombre');
    return nombre.isEmpty ? 'Producto' : nombre;
  }

  Widget _leidoVista() {
    final codigos = _leido['codigos'];
    final codigosTexto = codigos is List ? codigos.map((item) => item.toString()).where((item) => item.isNotEmpty).join(', ') : '';
    final textos = _leido['textos'];
    final textosTexto = textos is List ? textos.map((item) => item.toString()).where((item) => item.isNotEmpty).join(' · ') : '';
    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Se leyó', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (texto(_leido, 'nombre').isNotEmpty) Text('Nombre: ${texto(_leido, 'nombre')}'),
          if (texto(_leido, 'referencia').isNotEmpty) Text('Referencia: ${texto(_leido, 'referencia')}'),
          if (codigosTexto.isNotEmpty) Text('Códigos: $codigosTexto'),
          if (textosTexto.isNotEmpty) Text('Texto: $textosTexto'),
          if (texto(_leido, 'nombre').isEmpty && texto(_leido, 'referencia').isEmpty && codigosTexto.isEmpty && textosTexto.isEmpty)
            const Text('No se pudo leer nada de la etiqueta.', style: TextStyle(color: muted)),
          if (_lectura == 'sin-clave') ...[
            const SizedBox(height: 8),
            const Text('El texto se lee con Grok. Falta configurarlo en API SPmovil.', style: TextStyle(color: muted)),
          ],
          if (_lectura == 'error' && _lecturaError.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(_lecturaError, style: const TextStyle(color: Color(0xFFFF8D8D))),
          ],
        ],
      ),
    );
  }
}

class FichaProducto extends StatelessWidget {
  const FichaProducto(this.producto, {super.key});

  final Map<String, dynamic> producto;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Tarjeta(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Dato('ID', texto(producto, 'id')),
              Dato('Nombre', texto(producto, 'nombre')),
              Dato('Referencia interna', texto(producto, 'codigo')),
              Dato('Código de barras', texto(producto, 'barcode')),
              Dato('Categoría', texto(producto, 'categoria')),
              Dato('Unidad', texto(producto, 'unidad')),
              Dato('Cant. mín. p/ reposición', texto(producto, 'minimoTexto')),
              Dato('Importación', texto(producto, 'importacion')),
              Dato('Precio de venta', texto(producto, 'precioTexto')),
              Dato('Costo', texto(producto, 'costoTexto')),
              Dato('Descripción de ventas', texto(producto, 'descripcion')),
              Dato('Se puede vender', texto(producto, 'venta')),
              Dato('Se puede comprar', texto(producto, 'compra')),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _usos(
          'Ventas',
          lista(producto['ventas']),
          producto['ventasTotal'],
          'Este producto no figura en órdenes de venta.',
          (fila) => [
            _linea('Nº orden de venta', texto(fila, 'numero')),
            _linea('Cliente', texto(fila, 'cliente')),
            _linea('Fecha', texto(fila, 'fecha')),
            _linea('Precio', texto(fila, 'precioTexto')),
          ],
        ),
        _usos(
          'Compras',
          lista(producto['compras']),
          producto['comprasTotal'],
          'Este producto no figura en órdenes de compra.',
          (fila) => [
            _linea('Nº orden de compra', texto(fila, 'numero')),
            _linea('Proveedor', texto(fila, 'proveedor')),
            _linea('Fecha', texto(fila, 'fecha')),
            _linea('Precio', texto(fila, 'precioTexto')),
          ],
        ),
        _usos(
          'Manufactura',
          lista(producto['manufactura']),
          producto['manufacturaTotal'],
          'Este producto no figura en órdenes de manufactura.',
          (fila) => [
            _linea('Nº orden', texto(fila, 'numero')),
            _linea('Cliente', texto(fila, 'cliente')),
            _linea('Fecha', texto(fila, 'fecha')),
            _linea('Cantidad', texto(fila, 'cantidadTexto')),
          ],
        ),
      ],
    );
  }

  Widget _usos(
    String titulo,
    List<Map<String, dynamic>> filas,
    dynamic total,
    String vacio,
    List<Widget> Function(Map<String, dynamic> fila) contenido,
  ) {
    final cantidad = (total as num?)?.toInt() ?? filas.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (filas.isEmpty)
          Tarjeta(child: Text(vacio, style: const TextStyle(color: muted)))
        else
          for (final fila in filas) ...[
            Tarjeta(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: contenido(fila))),
            const SizedBox(height: 8),
          ],
        if (cantidad > filas.length)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('En el celular se muestran las 80 más recientes.', style: TextStyle(color: muted, fontSize: 13)),
          ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _linea(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(TextSpan(children: [
        TextSpan(text: '$etiqueta  ', style: const TextStyle(color: muted, fontSize: 13)),
        TextSpan(text: valor.isEmpty ? '—' : valor),
      ])),
    );
  }
}

class Dato extends StatelessWidget {
  const Dato(this.etiqueta, this.valor, {super.key});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta, style: const TextStyle(color: muted, fontSize: 13)),
          const SizedBox(height: 2),
          Text(valor.isEmpty ? '—' : valor, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}
