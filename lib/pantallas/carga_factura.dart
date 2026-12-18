import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ui.dart';

class CargaFactura extends StatefulWidget {
  const CargaFactura({required this.cargando, required this.alCerrar, super.key});

  final bool cargando;
  final VoidCallback alCerrar;

  @override
  State<CargaFactura> createState() => _CargaFacturaState();
}

class _CargaFacturaState extends State<CargaFactura> with TickerProviderStateMixin {
  late final AnimationController _giro;
  late final AnimationController _pulso;
  late final AnimationController _exito;
  AnimationController? _asentar;
  bool _lista = false;

  @override
  void initState() {
    super.initState();
    _giro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
    _pulso = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
    _exito = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700));
    _exito.addStatusListener((estado) {
      if (estado == AnimationStatus.completed && mounted) widget.alCerrar();
    });
  }

  @override
  void didUpdateWidget(CargaFactura oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cargando && !widget.cargando && !_lista) _confirmar();
  }

  void _confirmar() {
    _lista = true;
    _pulso.stop();
    final inicio = _giro.value;
    final asentar = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: math.max(220, ((1 - inicio) * 520).round())),
    );
    _asentar = asentar;
    asentar.addListener(() {
      final t = Curves.easeOutCubic.transform(asentar.value);
      _giro.value = inicio + (1 - inicio) * t;
    });
    asentar.forward();
    _exito.forward();
  }

  @override
  void dispose() {
    _giro.dispose();
    _pulso.dispose();
    _exito.dispose();
    _asentar?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_giro, _pulso, _exito]),
      builder: (context, _) {
        final salida = _lista ? const Interval(0.72, 1, curve: Curves.easeIn).transform(_exito.value) : 0.0;
        final avance = _lista ? const Interval(0.12, 0.46).transform(_exito.value) : 0.0;
        final check = Curves.elasticOut.transform(avance);
        final visible = avance.clamp(0.0, 1.0);
        final pulso = _lista ? 1.0 : 0.96 + (_pulso.value * 0.06);
        return Opacity(
          opacity: 1 - salida,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ModalBarrier(color: Colors.transparent, dismissible: false),
              Center(
              child: SizedBox(
                width: 210,
                height: 210,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.scale(
                      scale: check.clamp(0.0, 1.15),
                      child: Opacity(
                        opacity: visible,
                        child: Container(
                          width: 86,
                          height: 86,
                          decoration: BoxDecoration(
                            color: green.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                            border: Border.all(color: green, width: 2),
                          ),
                          child: const Icon(Icons.check_rounded, color: green, size: 46),
                        ),
                      ),
                    ),
                    Opacity(
                      opacity: 1 - visible,
                      child: Transform.scale(
                        scale: pulso,
                        child: Transform.rotate(
                          angle: _giro.value * math.pi * 2,
                          child: Image.asset('assets/logo_ec.png', width: 168),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ),
            ],
          ),
        );
      },
    );
  }
}
