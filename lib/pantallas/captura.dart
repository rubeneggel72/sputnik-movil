import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../estado.dart';
import '../ui.dart';
import 'carga_factura.dart';
import 'etiqueta.dart';

class CapturaPantalla extends StatefulWidget {
  const CapturaPantalla({super.key});

  @override
  State<CapturaPantalla> createState() => _CapturaPantallaState();
}

class _CapturaPantallaState extends State<CapturaPantalla> {
  static const _tipos = [
    ('remito', 'Remito', 'Se guarda en la carpeta de remitos.'),
    ('factura', 'Factura', 'Se lee razón social, CUIT, número y total.'),
    ('cheque', 'Cheque', 'Se guarda en la carpeta de cheques.'),
    ('etiqueta', 'Etiquetas', 'Lee el código, el QR y el texto, y abre el producto.'),
  ];
  static const _clasesFactura = [
    ('servicios', 'Servicios', 'Facturas de servicios.'),
    ('proveedores', 'Proveedores', 'Facturas de proveedores.'),
    ('gastos', 'Gastos', 'Facturas de gastos.'),
  ];
  static const _clasesRemito = [
    ('proveedor', 'De proveedor', 'Remitos de un proveedor.'),
    ('comun', 'Común', 'Remitos comunes.'),
  ];

  final _picker = ImagePicker();
  String? _tipo;
  String? _clase;
  List<int>? _bytes;
  bool _subiendo = false;
  String _faseFactura = '';
  Map<String, dynamic>? _resultado;
  String? _error;

  Future<void> _foto(ImageSource origen) async {
    final tomada = await _picker.pickImage(
      source: origen,
      preferredCameraDevice: CameraDevice.rear,
      maxWidth: 2200,
      imageQuality: 85,
    );
    if (tomada == null || !mounted) return;
    final bytes = await tomada.readAsBytes();
    if (!mounted) return;
    setState(() {
      _bytes = bytes;
      _resultado = null;
      _error = null;
    });
  }

  Future<void> _guardar() async {
    final tipo = _tipo;
    final bytes = _bytes;
    if (tipo == null || bytes == null || _subiendo) return;
    if (_opciones(tipo).isNotEmpty && _clase == null) return;
    final esFactura = tipo == 'factura';
    setState(() {
      _subiendo = true;
      _error = null;
      if (esFactura) _faseFactura = 'cargando';
    });
    try {
      final data = await EstadoScope.of(context).api.enviarFoto(tipo, bytes, clase: _clase);
      if (!mounted) return;
      final lectura = texto(data, 'lectura');
      final falloLectura = esFactura && (lectura == 'error' || lectura == 'sin-clave');
      setState(() {
        _resultado = data;
        _subiendo = false;
        _faseFactura = esFactura && !falloLectura ? 'lista' : '';
        if (falloLectura) {
          _error = texto(data, 'lecturaError').isEmpty ? 'No se pudieron leer los datos.' : texto(data, 'lecturaError');
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      await avisar(context, error);
      if (!mounted || error.sesion) return;
      setState(() {
        _subiendo = false;
        _faseFactura = '';
        _error = error.mensaje;
      });
    }
  }

  void _otra() {
    setState(() {
      _tipo = null;
      _clase = null;
      _bytes = null;
      _resultado = null;
      _error = null;
      _faseFactura = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _pantalla(),
        if (_faseFactura.isNotEmpty)
          Positioned.fill(
            child: CargaFactura(
              cargando: _faseFactura == 'cargando',
              alCerrar: () {
                if (mounted) setState(() => _faseFactura = '');
              },
            ),
          ),
      ],
    );
  }

  Widget _pantalla() {
    return Scaffold(
      appBar: AppBar(title: const Text('Subir documentos')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_tipo == null) ...[
            const Text('Elegí qué vas a fotografiar.'),
            const SizedBox(height: 12),
            for (final tipo in _tipos) ...[
              Tarjeta(
                onTap: () {
                  if (tipo.$1 == 'etiqueta') {
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EtiquetaPantalla()));
                    return;
                  }
                  setState(() {
                    _tipo = tipo.$1;
                    _clase = null;
                  });
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tipo.$2, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(tipo.$3, style: const TextStyle(color: muted)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ] else if (_opciones(_tipo!).isNotEmpty && _clase == null) ...[
            Text(_titulo(_tipo!, null), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              _tipo == 'factura'
                  ? 'Elegí cómo clasificar la factura antes de sacarle la foto.'
                  : 'Elegí qué remito vas a fotografiar.',
              style: const TextStyle(color: muted),
            ),
            const SizedBox(height: 14),
            for (final clase in _opciones(_tipo!)) ...[
              Tarjeta(
                onTap: () => setState(() => _clase = clase.$1),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(clase.$2, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(clase.$3, style: const TextStyle(color: muted)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            TextButton(onPressed: _otra, child: const Text('Cambiar tipo')),
          ] else ...[
            Text(_titulo(_tipo!, _clase), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text(
              'La foto se guarda en 1240 × 1754 px, JPEG, para que pese poco y se pueda leer.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 14),
            if (_bytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(Uint8List.fromList(_bytes!), fit: BoxFit.contain),
              ),
            const SizedBox(height: 14),
            if (_resultado == null) ...[
              FilledButton.icon(
                onPressed: _subiendo ? null : () => _foto(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(_bytes == null ? 'Sacar foto' : 'Sacar otra'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _subiendo ? null : () => _foto(ImageSource.gallery),
                child: const Text('Elegir de la galería'),
              ),
              if (_bytes != null) ...[
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _subiendo ? null : _guardar,
                  child: Text(_subiendo ? 'Guardando…' : 'Guardar en Sputnik'),
                ),
              ],
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Color(0xFFFF8D8D))),
            ],
            if (_resultado != null) ...[
              const SizedBox(height: 16),
              Tarjeta(child: _resumen(_resultado!)),
              const SizedBox(height: 12),
              FilledButton(onPressed: _otra, child: const Text('Fotografiar otro')),
            ],
            const SizedBox(height: 8),
            TextButton(onPressed: _subiendo ? null : _otra, child: const Text('Cambiar tipo')),
          ],
        ],
      ),
    );
  }

  List<(String, String, String)> _opciones(String tipo) {
    return switch (tipo) {
      'factura' => _clasesFactura,
      'remito' => _clasesRemito,
      _ => const [],
    };
  }

  String _titulo(String tipo, String? clase) {
    final base = switch (tipo) {
      'factura' => 'Factura',
      'cheque' => 'Cheque',
      _ => 'Remito',
    };
    if (clase == null) return base;
    for (final item in _opciones(tipo)) {
      if (item.$1 == clase) return '$base · ${item.$2}';
    }
    return base;
  }

  Widget _resumen(Map<String, dynamic> data) {
    final lectura = texto(data, 'lectura');
    final precio = texto(data, 'precioTexto');
    final moneda = texto(data, 'moneda');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Guardado como ${texto(data, 'tipoEtiqueta')}${texto(data, 'claseEtiqueta').isEmpty ? '' : ' · ${texto(data, 'claseEtiqueta')}'}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text('${texto(data, 'ancho')} × ${texto(data, 'alto')} px · ${_kb(data['peso'])} KB', style: const TextStyle(color: muted)),
        if (texto(data, 'tipo') == 'factura') ...[
          const SizedBox(height: 12),
          FilaDato('Razón social', texto(data, 'razonSocial')),
          FilaDato('CUIT', texto(data, 'cuit')),
          FilaDato('Número', texto(data, 'numero')),
          if (texto(data, 'ordenNumero').isNotEmpty)
            FilaDato('Orden de compra', texto(data, 'ordenNumero')),
          if (data['ordenCargada'] == true)
            const Text('Se cargó en esa orden. Puede tener más facturas.', style: TextStyle(color: muted)),
          if (texto(data, 'ordenCargaError').isNotEmpty)
            Text(texto(data, 'ordenCargaError'), style: const TextStyle(color: Color(0xFFFF8D8D))),
          FilaDato('Total', precio.isEmpty ? '' : '$precio${moneda.isEmpty ? '' : ' $moneda'}'),
          if (lectura == 'sin-clave')
            const Text('La foto quedó en el servidor. Falta configurar Grok para leer los datos.', style: TextStyle(color: muted)),
          if (lectura == 'error')
            Text(texto(data, 'lecturaError').isEmpty ? 'No se pudieron leer los datos.' : texto(data, 'lecturaError'),
                style: const TextStyle(color: Color(0xFFFF8D8D))),
        ],
      ],
    );
  }

  String _kb(dynamic peso) {
    final bytes = (peso as num?)?.toInt() ?? 0;
    final kb = (bytes / 1024).round();
    return kb < 1 ? '1' : '$kb';
  }
}
