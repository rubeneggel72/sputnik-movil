import 'package:flutter/material.dart';

import 'api.dart';
import 'estado.dart';
import 'ui.dart';

class ListaRemota extends StatefulWidget {
  const ListaRemota({
    required this.titulo,
    required this.ruta,
    required this.pista,
    required this.vacio,
    required this.item,
    this.alTocar,
    super.key,
  });

  final String titulo;
  final String ruta;
  final String pista;
  final String vacio;
  final Widget Function(Map<String, dynamic> item) item;
  final void Function(BuildContext context, Map<String, dynamic> item)? alTocar;

  @override
  State<ListaRemota> createState() => _ListaRemotaState();
}

class _ListaRemotaState extends State<ListaRemota> {
  final _busqueda = TextEditingController();
  final List<Map<String, dynamic>> _items = [];
  String _q = '';
  int _pagina = 0;
  int _paginas = 1;
  int _total = 0;
  bool _cargando = false;
  bool _cargo = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _cargar({bool mas = false}) async {
    if (_cargando) return;
    final destino = mas ? _pagina + 1 : 1;
    if (mas && destino > _paginas) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final data = await EstadoScope.of(context).api.get(widget.ruta, query: {
        if (_q.isNotEmpty) 'q': _q,
        'page': '$destino',
      });
      if (!mounted) return;
      final nuevos = lista(data['items']);
      setState(() {
        _pagina = (data['pagina'] as num?)?.toInt() ?? destino;
        _paginas = (data['paginas'] as num?)?.toInt() ?? 1;
        _total = (data['total'] as num?)?.toInt() ?? nuevos.length;
        if (mas) {
          _items.addAll(nuevos);
        } else {
          _items
            ..clear()
            ..addAll(nuevos);
        }
        _cargando = false;
        _cargo = true;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.sesion) {
        await EstadoScope.of(context).expirar();
        return;
      }
      setState(() {
        _cargando = false;
        _cargo = true;
        _error = error.mensaje;
      });
    }
  }

  Future<void> _buscar() async {
    _q = _busqueda.text.trim();
    await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final vacio = !_cargando && _error == null && _items.isEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(widget.titulo)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _busqueda,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _buscar(),
              decoration: campo(
                hint: widget.pista,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Buscar',
                  onPressed: _buscar,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _cargo && _error == null ? (_total == 1 ? '1 registro' : '$_total registros') : '',
                style: const TextStyle(color: muted, fontSize: 13),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _cargar(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  if (_error != null)
                    Tarjeta(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_error!),
                          const SizedBox(height: 12),
                          FilledButton(onPressed: () => _cargar(), child: const Text('Reintentar')),
                        ],
                      ),
                    ),
                  if (vacio)
                    Tarjeta(child: Text(_q.isEmpty ? widget.vacio : 'Ningún registro coincide con la búsqueda.')),
                  for (final item in _items) ...[
                    Tarjeta(
                      onTap: widget.alTocar == null ? null : () => widget.alTocar!(context, item),
                      child: widget.item(item),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (_cargando)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  if (!_cargando && _pagina < _paginas)
                    FilledButton(
                      onPressed: () => _cargar(mas: true),
                      child: const Text('Cargar más'),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
