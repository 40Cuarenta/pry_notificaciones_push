import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../dominio/modelos.dart';
import 'cafeteria_viewmodel.dart';
import 'tema.dart';

void agregarProducto(
  BuildContext context,
  Producto producto, {
  int cantidad = 1,
  OpcionesBebida? opciones,
}) {
  if (context.read<CafeteriaViewModel>().agregar(
    producto,
    unidades: cantidad,
    opciones: opciones,
  )) {
    HapticFeedback.selectionClick();
    mensaje(context, '${producto.nombre} se agregó al pedido.');
  } else {
    mensaje(context, 'El pedido alcanzó el límite de productos o cantidades.');
  }
}

void personalizar(
  BuildContext context,
  Producto producto, {
  OpcionesBebida? inicial,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    routeSettings: RouteSettings(name: '/personalizar', arguments: producto),
    builder: (_) => FractionallySizedBox(
      heightFactor: .85,
      child: _Personalizacion(producto: producto, inicial: inicial),
    ),
  );
}

class SelectorSucursal extends StatelessWidget {
  const SelectorSucursal({super.key});
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CafeteriaViewModel>();
    return PopupMenuButton<Sucursal>(
      enabled: !vm.confirmando,
      tooltip: 'Elegir sucursal',
      onSelected: vm.elegirSucursal,
      itemBuilder: (_) => vm.catalogo.sucursales
          .map(
            (s) => CheckedPopupMenuItem(
              value: s,
              checked: vm.sucursal.id == s.id,
              child: Text(s.nombre),
            ),
          )
          .toList(),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.place_outlined, size: 20, color: Miga.acento),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                'Recoger en ${vm.sucursal.nombre}',
                style: const TextStyle(
                  color: Miga.texto,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: Miga.acento),
          ],
        ),
      ),
    );
  }
}

class CartaView extends StatefulWidget {
  const CartaView({super.key});
  @override
  State<CartaView> createState() => _CartaViewState();
}

class _CartaViewState extends State<CartaView> {
  final _scroll = ScrollController();
  String _categoria = 'Todo', _busqueda = '';

  void _irAlInicio() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productos = context.read<CafeteriaViewModel>().catalogo.productos;
    final categorias = ['Todo', ...productos.map((p) => p.categoria).toSet()];
    final visibles = productos
        .where(
          (p) =>
              (_categoria == 'Todo' || _categoria == p.categoria) &&
              '${p.nombre} ${p.descripcion}'.toLowerCase().contains(_busqueda),
        )
        .toList();
    return Column(
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: SelectorSucursal(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: TextField(
            textInputAction: TextInputAction.search,
            onChanged: (texto) {
              setState(() => _busqueda = texto.trim().toLowerCase());
              _irAlInicio();
            },
            decoration: const InputDecoration(
              labelText: 'Buscar en la carta',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final categoria in categorias)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(categoria),
                    selected: _categoria == categoria,
                    showCheckmark: false,
                    onSelected: (_) {
                      setState(() => _categoria = categoria);
                      _irAlInicio();
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: visibles.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No encontramos productos con esa búsqueda.'),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, medidas) {
                    final grande =
                        MediaQuery.textScalerOf(context).scale(14) > 20;
                    return GridView.builder(
                      controller: _scroll,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: grande || medidas.maxWidth < 320
                            ? 1
                            : medidas.maxWidth >= 620
                            ? 3
                            : 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: grande ? 276 : 218,
                      ),
                      itemCount: visibles.length,
                      itemBuilder: (context, i) =>
                          _ProductoTarjeta(visibles[i]),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _ProductoTarjeta extends StatefulWidget {
  const _ProductoTarjeta(this.producto);
  final Producto producto;

  @override
  State<_ProductoTarjeta> createState() => _ProductoTarjetaState();
}

class _ProductoTarjetaState extends State<_ProductoTarjeta> {
  Offset? _posicionToque;

  Future<void> _abrirMenuContextual(BuildContext context) async {
    final producto = widget.producto;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;
    final punto =
        _posicionToque ??
        (context.findRenderObject() as RenderBox?)?.localToGlobal(
          const Offset(80, 80),
        ) ??
        Offset.zero;
    HapticFeedback.mediumImpact();
    final seleccion = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        punto & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem(
          value: 'detalles',
          child: Text(producto.bebida ? 'Personalizar' : 'Ver detalle'),
        ),
        const PopupMenuItem(
          value: 'agregar',
          child: Text('Agregar al pedido'),
        ),
      ],
    );
    if (!context.mounted || seleccion == null) return;
    if (seleccion == 'agregar') {
      agregarProducto(context, producto);
    } else {
      personalizar(context, producto);
    }
  }

  @override
  Widget build(BuildContext context) {
    final producto = widget.producto;
    return GestureDetector(
      onTapDown: (detalles) => _posicionToque = detalles.globalPosition,
      onLongPress: () => _abrirMenuContextual(context),
      child: Panel(
        radio: 12,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FotoProducto(producto),
                  Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: () => personalizar(context, producto),
                      onLongPress: () => _abrirMenuContextual(context),
                      child: Semantics(
                        label: 'Ver ${producto.nombre}',
                        button: true,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: PopupMenuButton<String>(
                      tooltip: 'Opciones de ${producto.nombre}',
                      onSelected: (valor) => valor == 'agregar'
                          ? agregarProducto(context, producto)
                          : personalizar(context, producto),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'detalles',
                          child: Text(
                            producto.bebida ? 'Personalizar' : 'Ver detalle',
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'agregar',
                          child: Text('Agregar al pedido'),
                        ),
                      ],
                      child: const SizedBox.square(
                        dimension: 48,
                        child: Center(
                          child: CircleAvatar(
                            radius: 15,
                            backgroundColor: Miga.fondo,
                            foregroundColor: Miga.texto,
                            child: Icon(Icons.more_horiz, size: 18),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 6, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => personalizar(context, producto),
                    child: Text(
                      producto.nombre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontSize: 15),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: Precio(producto.precio)),
                      IconButton.filled(
                        tooltip: 'Agregar ${producto.nombre}',
                        onPressed: () => agregarProducto(context, producto),
                        icon: const Icon(Icons.add, size: 20),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Personalizacion extends StatefulWidget {
  const _Personalizacion({required this.producto, this.inicial});
  final Producto producto;
  final OpcionesBebida? inicial;
  @override
  State<_Personalizacion> createState() => _PersonalizacionState();
}

class _PersonalizacionState extends State<_Personalizacion> {
  late String _tamano, _temperatura, _leche;
  late Set<String> _extras;
  int _cantidad = 1;

  @override
  void initState() {
    super.initState();
    _tamano = widget.inicial?.tamano ?? 'Chico';
    _temperatura =
        widget.inicial?.temperatura ??
        (widget.producto.frio ? 'Con hielo' : 'Caliente');
    _leche = widget.inicial?.leche ?? 'Entera';
    _extras = {...?widget.inicial?.extras};
  }

  String _extra(int centavos) => centavos == 0 ? '' : ' +${dinero(centavos)}';

  @override
  Widget build(BuildContext context) {
    final vm = context.read<CafeteriaViewModel>();
    final c = vm.catalogo;
    final p = widget.producto;
    final opciones = p.bebida
        ? OpcionesBebida(
            tamano: _tamano,
            temperatura: _temperatura,
            leche: _leche,
            extras: _extras,
          )
        : null;
    final costo = (p.precio + (opciones?.costo(c) ?? 0)) * _cantidad;
    final estilos = Theme.of(context).textTheme;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(height: 150, child: FotoProducto(p)),
              ),
              const SizedBox(height: 16),
              Text(p.nombre, style: estilos.headlineMedium),
              const SizedBox(height: 6),
              Text(p.descripcion),
              if (p.bebida) ...[
                const SizedBox(height: 22),
                Text('Tamaño', style: estilos.titleMedium),
                Wrap(
                  spacing: 8,
                  children: c.tamanos.entries
                      .map(
                        (t) => ChoiceChip(
                          label: Text(t.key + _extra(t.value)),
                          selected: _tamano == t.key,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() => _tamano = t.key);
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Con hielo'),
                  subtitle: Text(_temperatura),
                  value: _temperatura == 'Con hielo',
                  onChanged: (v) => setState(
                    () => _temperatura = v ? 'Con hielo' : 'Caliente',
                  ),
                ),
                const Divider(),
                Text('Tipo de leche', style: estilos.titleMedium),
                RadioGroup<String>(
                  groupValue: _leche,
                  onChanged: (v) {
                    if (v != null) setState(() => _leche = v);
                  },
                  child: Column(
                    children: c.leches.entries
                        .map(
                          (l) => RadioListTile<String>(
                            contentPadding: EdgeInsets.zero,
                            value: l.key,
                            title: Text(l.key + _extra(l.value)),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const Divider(),
                Text('Extras', style: estilos.titleMedium),
                Wrap(
                  spacing: 8,
                  children: c.extras.entries
                      .map(
                        (e) => FilterChip(
                          label: Text(e.key + _extra(e.value)),
                          selected: _extras.contains(e.key),
                          onSelected: (v) => setState(
                            () =>
                                v ? _extras.add(e.key) : _extras.remove(e.key),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Cantidad(
                  valor: _cantidad,
                  cambiar: (v) => setState(() => _cantidad = v),
                ),
                FilledButton(
                  onPressed: () {
                    if (vm.agregar(
                      p,
                      unidades: _cantidad,
                      opciones: opciones,
                    )) {
                      HapticFeedback.selectionClick();
                      Navigator.pop(context);
                      mensaje(context, '${p.nombre} se agregó al pedido.');
                    } else {
                      mensaje(
                        context,
                        'El pedido alcanzó el límite de productos o cantidades.',
                      );
                    }
                  },
                  child: Text('Agregar · ${dinero(costo)}'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class Cantidad extends StatelessWidget {
  const Cantidad({
    super.key,
    required this.valor,
    required this.cambiar,
    this.minimo = 1,
  });
  final int valor, minimo;
  final ValueChanged<int>? cambiar;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: 'Quitar una unidad',
        onPressed: cambiar == null || valor <= minimo
            ? null
            : () => cambiar!(valor - 1),
        icon: const Icon(Icons.remove),
      ),
      Text('$valor'),
      IconButton(
        tooltip: 'Agregar una unidad',
        onPressed: cambiar == null || valor >= 20
            ? null
            : () {
                HapticFeedback.selectionClick();
                cambiar!(valor + 1);
              },
        icon: const Icon(Icons.add),
      ),
    ],
  );
}
