typedef Json = Map<String, dynamic>;

const estados = ['registrado', 'preparando', 'listo', 'entregado'];
const nombresEstado = ['Registrado', 'En preparación', 'Listo', 'Entregado'];
String dinero(int centavos) => '\$${(centavos / 100).toStringAsFixed(2)}';

class Producto {
  Producto(Json json)
    : id = json['id'] as String,
      nombre = json['nombre'] as String,
      descripcion = json['descripcion'] as String,
      categoria = json['categoria'] as String,
      foto = json['foto'] as String,
      precio = json['precio'] as int,
      bebida = json['bebida'] == true,
      frio = json['frio'] == true,
      temporada = json['temporada'] == true;

  final String id, nombre, descripcion, categoria, foto;
  final int precio;
  final bool bebida, frio, temporada;
}

class Sucursal {
  Sucursal(Json json)
    : id = json['id'] as String,
      nombre = json['nombre'] as String,
      minutos = json['minutos'] as int;
  final String id, nombre;
  final int minutos;
}

class Catalogo {
  Catalogo(Json json)
    : productos = List.unmodifiable(
        (json['productos'] as List).map((e) => Producto(e as Json)),
      ),
      sucursales = List.unmodifiable(
        (json['sucursales'] as List).map((e) => Sucursal(e as Json)),
      ),
      tamanos = Map.unmodifiable(
        Map<String, int>.from(json['personalizacion']['tamanos'] as Map),
      ),
      leches = Map.unmodifiable(
        Map<String, int>.from(json['personalizacion']['leches'] as Map),
      ),
      extras = Map.unmodifiable(
        Map<String, int>.from(json['personalizacion']['extras'] as Map),
      );

  final List<Producto> productos;
  final List<Sucursal> sucursales;
  final Map<String, int> tamanos, leches, extras;
  Producto? buscar(String id) => productos.where((p) => p.id == id).firstOrNull;
}

class OpcionesBebida {
  OpcionesBebida({
    this.tamano = 'Chico',
    this.leche = 'Entera',
    this.temperatura = 'Caliente',
    Iterable<String> extras = const [],
  }) : extras = List.unmodifiable(extras.toList()..sort());

  factory OpcionesBebida.desdeJson(Json json) => OpcionesBebida(
    tamano: json['tamano'] as String,
    leche: json['leche'] as String,
    temperatura: json['temperatura'] as String,
    extras: List<String>.from(json['extras'] as List),
  );

  final String tamano, leche, temperatura;
  final List<String> extras;
  String get resumen => [tamano, temperatura, leche, ...extras].join(' · ');
  int costo(Catalogo c) =>
      (c.tamanos[tamano] ?? 0) +
      (c.leches[leche] ?? 0) +
      extras.fold(0, (suma, e) => suma + (c.extras[e] ?? 0));

  Json aJson() => {
    'tamano': tamano,
    'leche': leche,
    'temperatura': temperatura,
    'extras': extras,
  };
}

class LineaPedido {
  const LineaPedido(this.producto, this.cantidad, this.opciones);
  final Producto producto;
  final int cantidad;
  final OpcionesBebida? opciones;
  String get clave => '${producto.id}|${opciones?.resumen ?? ''}';
  int unitario(Catalogo c) => producto.precio + (opciones?.costo(c) ?? 0);
  int subtotal(Catalogo c) => unitario(c) * cantidad;
  LineaPedido conCantidad(int nueva) => LineaPedido(producto, nueva, opciones);
  Json aJson() => {
    'producto': producto.id,
    'cantidad': cantidad,
    if (opciones != null) 'opciones': opciones!.aJson(),
  };
}

class Pedido {
  Pedido(Json json)
    : id = json['id'] as String,
      codigo = json['codigo'] as String,
      nombreSucursal = json['nombreSucursal'] as String,
      estado = json['estado'] as String,
      clienteCorreo = json['clienteCorreo'] as String? ?? '',
      ultimoAvisoId = json['ultimoAvisoId'] as String? ?? '',
      ultimoEnvio = json['ultimoEnvio'] as String? ?? '',
      creado = DateTime.parse(json['creado'] as String).toLocal(),
      total = json['total'] as int,
      items = List<Json>.unmodifiable((json['items'] as List).cast<Json>());

  final String id,
      codigo,
      nombreSucursal,
      estado,
      clienteCorreo,
      ultimoAvisoId,
      ultimoEnvio;
  final DateTime creado;
  final int total;
  final List<Json> items;
  int get paso => estados.indexOf(estado);
  String get estadoVisible => paso < 0 ? estado : nombresEstado[paso];
}

class Aviso {
  Aviso(Json json)
    : pedidoId = json['pedidoId'] as String,
      titulo = json['titulo'] as String,
      cuerpo = json['cuerpo'] as String,
      estado = json['estado'] as String? ?? '',
      creado = DateTime.parse(json['creado'] as String).toLocal();
  final String pedidoId, titulo, cuerpo, estado;
  final DateTime creado;
}
