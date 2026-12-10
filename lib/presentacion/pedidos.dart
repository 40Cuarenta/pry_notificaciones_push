import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../dominio/modelos.dart';
import '../rutas.dart';
import 'cafeteria_viewmodel.dart';
import 'carta.dart';
import 'tema.dart';

class CarritoView extends StatelessWidget {
  const CarritoView({super.key});

  Future<void> _confirmar(BuildContext context) async {
    final vm = context.read<CafeteriaViewModel>();
    try {
      final pedido = await vm.confirmar();
      if (context.mounted && pedido != null) Navigator.pop(context, pedido);
    } catch (e) {
      if (context.mounted) mensaje(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CafeteriaViewModel>();
    return PopScope(
      canPop: !vm.confirmando,
      child: Scaffold(
        appBar: AppBar(title: const Text('Tu pedido')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SelectorSucursal(),
                if (vm.errorCarrito != null) Text(vm.errorCarrito!),
                const SizedBox(height: 8),
                if (vm.carrito.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Tu pedido está vacío.'),
                  ),
                for (final linea in vm.carrito)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Panel(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 58,
                                  height: 58,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: FotoProducto(linea.producto),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        linea.producto.nombre,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      if (linea.opciones != null)
                                        Text(linea.opciones!.resumen),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Cantidad(
                                  valor: linea.cantidad,
                                  minimo: 0,
                                  cambiar: vm.confirmando
                                      ? null
                                      : (v) => vm.cambiarCantidad(linea, v),
                                ),
                                Flexible(
                                  child: Precio(linea.subtotal(vm.catalogo)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Total'),
                  trailing: Precio(vm.total),
                  subtitle: const Text('Paga al retirar en barra'),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton(
              onPressed: vm.carrito.isEmpty || vm.confirmando
                  ? null
                  : () => _confirmar(context),
              child: Text(
                vm.confirmando
                    ? 'Confirmando…'
                    : 'Confirmar pedido · ${dinero(vm.total)}',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PedidosView extends StatelessWidget {
  const PedidosView({super.key});

  void _abrir(BuildContext context, Pedido p) =>
      Navigator.pushNamed(context, Rutas.seguimiento, arguments: p);

  Future<void> _ejecutarOpcionPedido(
    BuildContext context,
    CafeteriaViewModel vm,
    Pedido p,
    String opcion,
  ) async {
    if (opcion == 'ver') {
      _abrir(context, p);
      return;
    }
    final agregadas = vm.repetir(p);
    if (agregadas == 0) {
      mensaje(context, 'No se pudieron agregar productos de este pedido.');
      return;
    }
    if (agregadas < p.items.length) {
      mensaje(context, 'Se agregaron las líneas que caben en tu pedido.');
    }
    await Navigator.pushNamed<Pedido>(context, Rutas.carrito).then((nuevo) {
      if (nuevo != null && context.mounted) {
        _abrir(context, nuevo);
      }
    });
  }

  Future<void> _menuContextualPedido(
    BuildContext context,
    CafeteriaViewModel vm,
    Pedido p,
    Offset posicion,
  ) async {
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;
    HapticFeedback.mediumImpact();
    final opcion = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        posicion & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: const [
        PopupMenuItem(value: 'ver', child: Text('Ver seguimiento')),
        PopupMenuItem(value: 'repetir', child: Text('Repetir pedido')),
      ],
    );
    if (opcion != null && context.mounted) {
      await _ejecutarOpcionPedido(context, vm, p, opcion);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CafeteriaViewModel>();
    final estilos = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: vm.recargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text('Tus pedidos', style: estilos.headlineLarge),
              if (vm.personal)
                TextButton(
                  onPressed: () => mostrarGestion(context),
                  child: const Text('Gestionar pedidos'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (vm.cargando) const LinearProgressIndicator(),
          if (vm.error != null) ...[
            Text(
              vm.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: vm.recargar,
                child: const Text('Reintentar'),
              ),
            ),
          ],
          if (!vm.cargando && vm.error == null && vm.pedidos.isEmpty)
            const Text('Tus pedidos aparecerán aquí después de confirmarlos.'),
          for (final p in vm.pedidos)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _TarjetaPedidoCliente(
                pedido: p,
                alTocar: () => _abrir(context, p),
                alMantener: (pos) => _menuContextualPedido(context, vm, p, pos),
                alElegir: (op) => _ejecutarOpcionPedido(context, vm, p, op),
              ),
            ),
        ],
      ),
    );
  }
}

class _TarjetaPedidoCliente extends StatefulWidget {
  const _TarjetaPedidoCliente({
    required this.pedido,
    required this.alTocar,
    required this.alMantener,
    required this.alElegir,
  });

  final Pedido pedido;
  final VoidCallback alTocar;
  final ValueChanged<Offset> alMantener;
  final ValueChanged<String> alElegir;

  @override
  State<_TarjetaPedidoCliente> createState() => _TarjetaPedidoClienteState();
}

class _TarjetaPedidoClienteState extends State<_TarjetaPedidoCliente> {
  Offset? _posicion;

  @override
  Widget build(BuildContext context) {
    final p = widget.pedido;
    return GestureDetector(
      onTapDown: (d) => _posicion = d.globalPosition,
      child: Panel(
        child: ListTile(
          title: Text('#${p.codigo} · ${p.estadoVisible}'),
          subtitle: Text('${p.nombreSucursal} · ${dinero(p.total)}'),
          onTap: widget.alTocar,
          onLongPress: () => widget.alMantener(
            _posicion ??
                (context.findRenderObject() as RenderBox?)?.localToGlobal(
                  const Offset(120, 40),
                ) ??
                Offset.zero,
          ),
          trailing: PopupMenuButton<String>(
            tooltip: 'Opciones del pedido ${p.codigo}',
            onSelected: widget.alElegir,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'ver', child: Text('Ver seguimiento')),
              PopupMenuItem(value: 'repetir', child: Text('Repetir pedido')),
            ],
          ),
        ),
      ),
    );
  }
}

class SeguimientoView extends StatelessWidget {
  const SeguimientoView({super.key, required this.inicial});
  final Pedido inicial;
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CafeteriaViewModel>();
    final pedido =
        vm.pedidos.where((p) => p.id == inicial.id).firstOrNull ?? inicial;
    final paso = pedido.paso.clamp(0, 3);
    final estilos = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Seguimiento'),
        actions: [
          IconButton(
            tooltip: 'Actualizar pedido',
            onPressed: vm.cargando ? null : vm.recargar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Panel(
                color: Miga.relieve,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pedido.estadoVisible, style: estilos.headlineMedium),
                      const SizedBox(height: 8),
                      Text(pedido.nombreSucursal),
                      const SizedBox(height: 20),
                      Text('Código para retirar', style: estilos.bodySmall),
                      Text(
                        pedido.codigo,
                        style: estilos.headlineLarge?.copyWith(
                          letterSpacing: 5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (vm.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(vm.error!),
                ),
              const SizedBox(height: 22),
              Text('Estado del pedido', style: estilos.titleLarge),
              const SizedBox(height: 10),
              TweenAnimationBuilder<double>(
                tween: Tween(end: (paso + 1) / estados.length),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 350),
                builder: (_, valor, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: valor,
                    minHeight: 7,
                    semanticsLabel: 'Seguimiento del pedido',
                  ),
                ),
              ),
              for (var i = 0; i < estados.length; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(nombresEstado[i]),
                  leading: Icon(
                    i < paso
                        ? Icons.check_circle
                        : i == paso
                        ? Icons.radio_button_checked
                        : Icons.circle_outlined,
                    color: i <= paso ? Miga.acento : Miga.secundario,
                  ),
                  trailing: i == paso ? const Text('Actual') : null,
                ),
              const Divider(),
              for (final linea in pedido.items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${linea['cantidad']} × ${linea['nombre']}'),
                  trailing: Precio(
                    (linea['cantidad'] as int) * (linea['unitario'] as int),
                  ),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Total'),
                trailing: Precio(pedido.total),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void mostrarAvisos(BuildContext context) {
  context.read<CafeteriaViewModel>().marcarAvisosVistos();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) =>
        const FractionallySizedBox(heightFactor: .78, child: _Avisos()),
  );
}

class _Avisos extends StatelessWidget {
  const _Avisos();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CafeteriaViewModel>();
    final pedidos = {for (final pedido in vm.pedidos) pedido.id: pedido};
    final porPedido = <String, List<Aviso>>{};
    final recientes = [...vm.avisos]
      ..sort((a, b) => b.creado.compareTo(a.creado));
    for (final aviso in recientes) {
      (porPedido[aviso.pedidoId] ??= []).add(aviso);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Text('Avisos', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 12),
        if (vm.errorPush != null) Text(vm.errorPush!),
        if (vm.error != null) Text(vm.error!),
        if (porPedido.isEmpty && vm.error == null)
          const Text('Todavía no tienes avisos.'),
        for (final (indice, grupo) in porPedido.entries.indexed)
          Padding(
            key: ValueKey(grupo.key),
            padding: const EdgeInsets.only(top: 12),
            child: _AvisosPedido(
              avisos: grupo.value,
              pedido: pedidos[grupo.key],
              abierto: indice == 0,
            ),
          ),
      ],
    );
  }
}

class _AvisosPedido extends StatelessWidget {
  const _AvisosPedido({
    required this.avisos,
    required this.pedido,
    required this.abierto,
  });

  final List<Aviso> avisos;
  final Pedido? pedido;
  final bool abierto;

  @override
  Widget build(BuildContext context) {
    final ultimo = avisos.first;
    final tituloServidor = ultimo.cuerpo.split(' · ').first;
    final titulo = pedido != null
        ? 'Pedido #${pedido!.codigo}'
        : tituloServidor.startsWith('Pedido #')
        ? tituloServidor
        : 'Pedido';
    final cronologia = [...avisos]
      ..sort((a, b) {
        final porFecha = a.creado.compareTo(b.creado);
        return porFecha != 0
            ? porFecha
            : estados.indexOf(a.estado).compareTo(estados.indexOf(b.estado));
      });
    final formato = MaterialLocalizations.of(context);
    final estilos = Theme.of(context).textTheme;

    return Panel(
      child: ExpansionTile(
        key: PageStorageKey('avisos-${ultimo.pedidoId}'),
        initiallyExpanded: abierto,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        title: Text(titulo, style: estilos.titleMedium),
        subtitle: pedido == null ? null : Text(pedido!.nombreSucursal),
        children: [
          const Divider(height: 1),
          for (final aviso in cronologia)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const Icon(
                Icons.circle_outlined,
                size: 14,
                color: Miga.acento,
              ),
              title: Text(aviso.titulo),
              subtitle: Text(
                '${formato.formatShortDate(aviso.creado)} · ${formato.formatTimeOfDay(TimeOfDay.fromDateTime(aviso.creado), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}',
              ),
            ),
          if (pedido != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  final navegador = Navigator.of(context);
                  navegador.pop();
                  navegador.pushNamed(Rutas.seguimiento, arguments: pedido);
                },
                child: const Text('Ver seguimiento'),
              ),
            ),
        ],
      ),
    );
  }
}

void mostrarGestion(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) =>
        const FractionallySizedBox(heightFactor: .86, child: _Gestion()),
  );
}

class _Gestion extends StatefulWidget {
  const _Gestion();
  @override
  State<_Gestion> createState() => _GestionState();
}

class _GestionState extends State<_Gestion> {
  bool _ocupado = false;
  String? _error;
  String _filtro = 'pendientes';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _hacer(context.read<CafeteriaViewModel>().cargarGestion);
    });
  }

  Future<void> _hacer(Future<void> Function() accion) async {
    if (_ocupado) return;
    setState(() {
      _ocupado = true;
      _error = null;
    });
    try {
      await accion();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  String _etiquetaEnvio(String envio) => switch (envio) {
    'enviado' => 'Push enviado',
    'error' => 'Push con error',
    'sin_dispositivo' => 'Sin dispositivo vinculado',
    'pendiente' || 'enviando' => 'Envío pendiente',
    _ => '',
  };

  Future<void> _ejecutarAccion(
    BuildContext context,
    CafeteriaViewModel vm,
    Pedido pedido,
    String accion,
  ) async {
    if (accion == 'avanzar') {
      await _hacer(() => vm.avanzar(pedido));
      return;
    }
    if (accion == 'reenviar') {
      await _hacer(() async {
        final estado = await vm.reenviarAviso(pedido);
        if (context.mounted) {
          mensaje(
            context,
            'Pedido #${pedido.codigo}: ${_etiquetaEnvio(estado).toLowerCase()}.',
          );
        }
      });
    }
  }

  List<PopupMenuEntry<String>> _itemsGestion(Pedido pedido) => [
    if (pedido.paso >= 0 && pedido.paso < estados.length - 1)
      PopupMenuItem(
        value: 'avanzar',
        child: Text(
          'Marcar como ${nombresEstado[pedido.paso + 1].toLowerCase()}',
        ),
      ),
    const PopupMenuItem(
      value: 'reenviar',
      child: Text('Reenviar notificación push'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CafeteriaViewModel>();
    final pendientes = vm.gestion
        .where((p) => p.estado != 'entregado')
        .toList();
    final entregados = vm.gestion
        .where((p) => p.estado == 'entregado')
        .toList();
    final visibles = switch (_filtro) {
      'pendientes' => pendientes,
      'entregados' => entregados,
      _ => vm.gestion,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Pedidos de la cafetería',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            IconButton(
              tooltip: 'Actualizar',
              onPressed: _ocupado ? null : () => _hacer(vm.cargarGestion),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final opcion in [
                ('pendientes', 'Pendientes (${pendientes.length})'),
                ('entregados', 'Entregados (${entregados.length})'),
                ('todos', 'Todos (${vm.gestion.length})'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(opcion.$2),
                    selected: _filtro == opcion.$1,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _filtro = opcion.$1),
                  ),
                ),
            ],
          ),
        ),
        if (_ocupado) const LinearProgressIndicator(),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (!_ocupado && _error == null && visibles.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('No hay pedidos en esta vista.'),
          ),
        for (final pedido in visibles)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _TarjetaGestionPedido(
              pedido: pedido,
              etiquetaEnvio: _etiquetaEnvio(pedido.ultimoEnvio),
              ocupado: _ocupado,
              items: _itemsGestion(pedido),
              alSeleccionar: (accion) =>
                  _ejecutarAccion(context, vm, pedido, accion),
            ),
          ),
      ],
    );
  }
}

class _TarjetaGestionPedido extends StatefulWidget {
  const _TarjetaGestionPedido({
    required this.pedido,
    required this.etiquetaEnvio,
    required this.ocupado,
    required this.items,
    required this.alSeleccionar,
  });

  final Pedido pedido;
  final String etiquetaEnvio;
  final bool ocupado;
  final List<PopupMenuEntry<String>> items;
  final ValueChanged<String> alSeleccionar;

  @override
  State<_TarjetaGestionPedido> createState() => _TarjetaGestionPedidoState();
}

class _TarjetaGestionPedidoState extends State<_TarjetaGestionPedido> {
  Offset? _posicion;

  Future<void> _abrirConPulsacionLarga(BuildContext context) async {
    if (widget.ocupado) return;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;
    final punto =
        _posicion ??
        (context.findRenderObject() as RenderBox?)?.localToGlobal(
          const Offset(120, 40),
        ) ??
        Offset.zero;
    HapticFeedback.mediumImpact();
    final seleccion = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        punto & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: widget.items,
    );
    if (seleccion != null) widget.alSeleccionar(seleccion);
  }

  @override
  Widget build(BuildContext context) {
    final pedido = widget.pedido;
    final resumenItems = pedido.items
        .map((i) => "${i['cantidad']} × ${i['nombre']}")
        .join(', ');
    final detalles = [
      pedido.nombreSucursal,
      if (pedido.clienteCorreo.isNotEmpty) pedido.clienteCorreo,
      resumenItems,
      if (widget.etiquetaEnvio.isNotEmpty) widget.etiquetaEnvio,
    ].join(' · ');

    return GestureDetector(
      onTapDown: (d) => _posicion = d.globalPosition,
      child: Panel(
        child: ListTile(
          title: Text('#${pedido.codigo} · ${pedido.estadoVisible}'),
          subtitle: Text(detalles),
          onLongPress: () => _abrirConPulsacionLarga(context),
          trailing: PopupMenuButton<String>(
            enabled: !widget.ocupado,
            tooltip: 'Opciones de gestión del pedido ${pedido.codigo}',
            onSelected: widget.alSeleccionar,
            itemBuilder: (_) => widget.items,
          ),
        ),
      ),
    );
  }
}
