import 'package:flutter/material.dart';

import '../api.dart';
import '../estado.dart';
import '../lista.dart';
import '../ui.dart';

class RecepcionPantalla extends StatelessWidget {
  const RecepcionPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return ListaRemota(
      titulo: 'Recepción',
      ruta: '/api/recepciones',
      pista: 'número+proveedor+título',
      vacio: 'Todavía no hay recepciones. Se crean al aprobar una orden de compra.',
      item: _tarjeta,
      alTocar: (context, item) {
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => RecepcionDetalle(id: (item['id'] as num).toInt()),
        ));
      },
    );
  }
}

Widget _tarjeta(Map<String, dynamic> item) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          MarcaEmpresa(empresaDe(item)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texto(item, 'numero').isEmpty ? '—' : texto(item, 'numero'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          ChipEstado(texto(item, 'estado'), texto(item, 'estadoEtiqueta')),
        ],
      ),
      const SizedBox(height: 8),
      Text(texto(item, 'proveedor').isEmpty ? 'Sin proveedor' : texto(item, 'proveedor')),
      if (texto(item, 'titulo').isNotEmpty)
        Text(texto(item, 'titulo'), style: const TextStyle(color: muted)),
      const SizedBox(height: 6),
      Text(
        'Fecha ${texto(item, 'fecha').isEmpty ? '—' : texto(item, 'fecha')} · Llegada ${texto(item, 'llegada').isEmpty ? '—' : texto(item, 'llegada')}',
        style: const TextStyle(color: muted, fontSize: 13),
      ),
    ],
  );
}

class RecepcionDetalle extends StatefulWidget {
  const RecepcionDetalle({required this.id, super.key});

  final int id;

  @override
  State<RecepcionDetalle> createState() => _RecepcionDetalleState();
}

class _RecepcionDetalleState extends State<RecepcionDetalle> {
  final Map<int, TextEditingController> _cantidades = {};
  Map<String, dynamic>? _recepcion;
  String? _error;
  bool _cargando = true;
  int? _recibiendo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  @override
  void dispose() {
    for (final control in _cantidades.values) {
      control.dispose();
    }
    super.dispose();
  }

  TextEditingController _control(int lineaId) {
    return _cantidades.putIfAbsent(lineaId, TextEditingController.new);
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final data = await EstadoScope.of(context).api.get('/api/recepciones/${widget.id}');
      if (!mounted) return;
      setState(() {
        _recepcion = data;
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

  Future<void> _recibir(Map<String, dynamic> linea) async {
    final lineaId = (linea['lineaId'] as num).toInt();
    final control = _control(lineaId);
    setState(() => _recibiendo = lineaId);
    try {
      final data = await EstadoScope.of(context).api.post('/api/recepciones/${widget.id}/recibir', {
        'lineaId': lineaId,
        'productoId': linea['productoId'],
        'cantidad': control.text.trim(),
      });
      if (!mounted) return;
      control.clear();
      setState(() => _recepcion = mapa(data['recepcion']));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Se recibió ${texto(data, 'cantidadTexto')}.')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      await avisar(context, error);
    } finally {
      if (mounted) setState(() => _recibiendo = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final recepcion = _recepcion;
    return Scaffold(
      appBar: AppBar(title: Text(recepcion == null || texto(recepcion, 'numero').isEmpty ? 'Recepción' : texto(recepcion, 'numero'))),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _errorBox()
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Tarjeta(
                      child: Column(
                        children: [
                          FilaDato('Nº de orden', texto(recepcion!, 'numero')),
                          FilaDato('Proveedor', texto(recepcion, 'proveedor')),
                          FilaDato('Título', texto(recepcion, 'titulo')),
                          FilaDato('Comprador', texto(recepcion, 'comprador')),
                          FilaDato('Empresa', empresaDe(recepcion)),
                          FilaDato('Fecha', texto(recepcion, 'fecha')),
                          FilaDato('Llegada', texto(recepcion, 'llegada')),
                          FilaDato('Estado', texto(recepcion, 'estadoEtiqueta')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text('Productos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    if (lista(recepcion['productos']).isEmpty)
                      const Tarjeta(child: Text('Esta orden no tiene productos.'))
                    else
                      for (final linea in lista(recepcion['productos'])) ...[
                        _linea(linea),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
    );
  }

  Widget _errorBox() {
    return Padding(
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
    );
  }

  Widget _linea(Map<String, dynamic> linea) {
    final lineaId = (linea['lineaId'] as num?)?.toInt();
    final pendiente = (linea['pendiente'] as num?)?.toDouble() ?? 0;
    final recibiendo = lineaId != null && _recibiendo == lineaId;
    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(texto(linea, 'producto').isEmpty ? '—' : texto(linea, 'producto'),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          if (texto(linea, 'detalle').isNotEmpty)
            Text(texto(linea, 'detalle'), style: const TextStyle(color: muted)),
          const SizedBox(height: 8),
          Text('Pedida ${texto(linea, 'cantidadTexto')} · Recibida ${texto(linea, 'recibidaTexto')} · Pendiente ${texto(linea, 'pendienteTexto')}'),
          if (pendiente > 0.0001 && lineaId != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _control(lineaId),
                    enabled: !recibiendo,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: campo(label: 'Recibir', denso: true),
                    onSubmitted: (_) => recibiendo ? null : _recibir(linea),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: recibiendo ? null : () => _recibir(linea),
                  child: Text(recibiendo ? '…' : 'Recibir'),
                ),
              ],
            ),
          ] else if ((linea['recibida'] as num?) != null && ((linea['recibida'] as num?) ?? 0) > 0)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Completo', style: TextStyle(color: green, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}
