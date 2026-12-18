import 'package:flutter/material.dart';

import '../api.dart';
import '../estado.dart';
import '../lista.dart';
import '../ui.dart';

class EntregasPantalla extends StatelessWidget {
  const EntregasPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return ListaRemota(
      titulo: 'Entregas',
      ruta: '/api/entregas',
      pista: 'remito+orden+cliente',
      vacio: 'Todavía no hay entregas. Se crean al entregar productos en Expedición.',
      item: (item) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MarcaEmpresa(empresaDe(item)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  texto(item, 'numero').isEmpty ? '—' : 'Remito ${texto(item, 'numero')}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(texto(item, 'cliente').isEmpty ? 'Sin cliente' : texto(item, 'cliente')),
          if (texto(item, 'orden').isNotEmpty)
            Text(texto(item, 'orden'), style: const TextStyle(color: muted)),
          const SizedBox(height: 6),
          Text(
            texto(item, 'fecha').isEmpty ? '—' : texto(item, 'fecha'),
            style: const TextStyle(color: muted, fontSize: 13),
          ),
        ],
      ),
      alTocar: (context, item) {
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => EntregaDetalle(id: texto(item, 'id')),
        ));
      },
    );
  }
}

class EntregaDetalle extends StatefulWidget {
  const EntregaDetalle({required this.id, super.key});

  final String id;

  @override
  State<EntregaDetalle> createState() => _EntregaDetalleState();
}

class _EntregaDetalleState extends State<EntregaDetalle> {
  Map<String, dynamic>? _remito;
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
      final data = await EstadoScope.of(context).api.get('/api/entregas/${widget.id}');
      if (!mounted) return;
      setState(() {
        _remito = data;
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
    final remito = _remito;
    final titulo = remito == null || texto(remito, 'numero').isEmpty ? 'Entrega' : 'Remito ${texto(remito, 'numero')}';
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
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
                          FilaDato('Remito', texto(remito!, 'numero')),
                          FilaDato('Empresa', empresaDe(remito)),
                          FilaDato('Nº de orden', texto(remito, 'orden')),
                          FilaDato('Cliente', texto(remito, 'cliente')),
                          FilaDato('Título', texto(remito, 'titulo')),
                          FilaDato('Fecha', texto(remito, 'fecha')),
                          for (final envio in lista(remito['envio']))
                            FilaDato(texto(envio, 'etiqueta'), texto(envio, 'valor')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text('Productos entregados', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    if (lista(remito['productos']).isEmpty)
                      const Tarjeta(child: Text('Esta entrega no tiene productos.'))
                    else
                      for (final linea in lista(remito['productos'])) ...[
                        Tarjeta(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(texto(linea, 'producto').isEmpty ? '—' : texto(linea, 'producto'),
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                              if (texto(linea, 'detalle').isNotEmpty)
                                Text(texto(linea, 'detalle'), style: const TextStyle(color: muted)),
                              const SizedBox(height: 8),
                              Text(texto(linea, 'cantidadTexto'), style: const TextStyle(fontWeight: FontWeight.w700)),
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
