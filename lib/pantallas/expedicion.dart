import 'package:flutter/material.dart';

import '../api.dart';
import '../estado.dart';
import '../lista.dart';
import '../ui.dart';

class ExpedicionPantalla extends StatelessWidget {
  const ExpedicionPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return ListaRemota(
      titulo: 'Expedición',
      ruta: '/api/expediciones',
      pista: 'número+cliente+título',
      vacio: 'Todavía no hay expediciones. Se crean al aprobar una orden de venta.',
      item: (item) => Column(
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
          Text(texto(item, 'cliente').isEmpty ? 'Sin cliente' : texto(item, 'cliente')),
          if (texto(item, 'titulo').isNotEmpty)
            Text(texto(item, 'titulo'), style: const TextStyle(color: muted)),
          const SizedBox(height: 6),
          Text(
            'Venta ${texto(item, 'fecha').isEmpty ? '—' : texto(item, 'fecha')} · Entrega ${texto(item, 'entrega').isEmpty ? '—' : texto(item, 'entrega')}',
            style: const TextStyle(color: muted, fontSize: 13),
          ),
          Text('Listo ${texto(item, 'listo').isEmpty ? '—' : texto(item, 'listo')}',
              style: const TextStyle(color: muted, fontSize: 13)),
        ],
      ),
      alTocar: (context, item) {
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ExpedicionDetalle(id: (item['id'] as num).toInt()),
        ));
      },
    );
  }
}

class ExpedicionDetalle extends StatefulWidget {
  const ExpedicionDetalle({required this.id, super.key});

  final int id;

  @override
  State<ExpedicionDetalle> createState() => _ExpedicionDetalleState();
}

class _ExpedicionDetalleState extends State<ExpedicionDetalle> {
  Map<String, dynamic>? _fila;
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
      final data = await EstadoScope.of(context).api.get('/api/expediciones/${widget.id}');
      if (!mounted) return;
      setState(() {
        _fila = data;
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
    final fila = _fila;
    return Scaffold(
      appBar: AppBar(title: Text(fila == null || texto(fila, 'numero').isEmpty ? 'Expedición' : texto(fila, 'numero'))),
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
                          FilaDato('Nº de orden', texto(fila!, 'numero')),
                          FilaDato('Cliente', texto(fila, 'cliente')),
                          FilaDato('Título', texto(fila, 'titulo')),
                          FilaDato('Vendedor', texto(fila, 'vendedor')),
                          FilaDato('Empresa', empresaDe(fila)),
                          FilaDato('Fecha de venta', texto(fila, 'fecha')),
                          FilaDato('Fecha de entrega', texto(fila, 'entrega')),
                          FilaDato('Listo', texto(fila, 'listo')),
                          FilaDato('Estado', texto(fila, 'estadoEtiqueta')),
                          for (final envio in lista(fila['envio']))
                            FilaDato(texto(envio, 'etiqueta'), texto(envio, 'valor')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text('Productos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    if (lista(fila['productos']).isEmpty)
                      const Tarjeta(child: Text('Esta orden no tiene productos.'))
                    else
                      for (final linea in lista(fila['productos'])) ...[
                        Tarjeta(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(texto(linea, 'producto').isEmpty ? '—' : texto(linea, 'producto'),
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                              if (texto(linea, 'detalle').isNotEmpty)
                                Text(texto(linea, 'detalle'), style: const TextStyle(color: muted)),
                              const SizedBox(height: 8),
                              if (linea['generico'] == true)
                                const Text('Genérico', style: TextStyle(color: muted))
                              else
                                Text(
                                  'Pedida ${texto(linea, 'cantidadTexto')} · Entregada ${texto(linea, 'entregadaTexto')} · Pendiente ${texto(linea, 'pendienteTexto')}'
                                  '${texto(linea, 'existenciaTexto').isEmpty ? '' : ' · Stock ${texto(linea, 'existenciaTexto')}'}',
                                ),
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
