import 'package:flutter/material.dart';

import '../dominio/modelos.dart';

abstract final class Miga {
  static const fondo = Color(0xFF181411);
  static const superficie = Color(0xFF221C18);
  static const relieve = Color(0xFF302620);
  static const acento = Color(0xFFE1B982);
  static const texto = Color(0xFFF6EDE4);
  static const secundario = Color(0xFFC3B0A1);
  static const borde = Color(0xFF624E42);
}

final temaMiga = ThemeData(
  useMaterial3: true,
  fontFamily: 'Inter',
  scaffoldBackgroundColor: Miga.fondo,
  colorScheme: ColorScheme.fromSeed(
    brightness: Brightness.dark,
    seedColor: Miga.acento,
    primary: Miga.acento,
    onPrimary: Miga.fondo,
    surface: Miga.fondo,
    surfaceContainer: Miga.superficie,
    surfaceContainerHigh: Miga.relieve,
    onSurface: Miga.texto,
    onSurfaceVariant: Miga.secundario,
    secondaryContainer: Miga.relieve,
    onSecondaryContainer: Miga.texto,
    outline: Miga.borde,
    outlineVariant: Miga.borde,
  ),
  textTheme: const TextTheme(
    headlineLarge: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 36,
      height: 1.08,
      fontWeight: FontWeight.w600,
    ),
    headlineMedium: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 27,
      height: 1.15,
      fontWeight: FontWeight.w600,
    ),
    titleLarge: TextStyle(
      fontFamily: 'Fraunces',
      fontSize: 22,
      height: 1.15,
      fontWeight: FontWeight.w600,
    ),
    titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    bodyMedium: TextStyle(fontSize: 14, height: 1.42),
    bodySmall: TextStyle(fontSize: 12, height: 1.4, color: Miga.secundario),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Miga.fondo,
    scrolledUnderElevation: 0,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Miga.superficie,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Miga.borde),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Miga.borde),
    ),
  ),
  navigationBarTheme: const NavigationBarThemeData(
    backgroundColor: Miga.superficie,
    indicatorColor: Miga.relieve,
    elevation: 0,
    height: 64,
  ),
  bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Miga.fondo),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    ),
  ),
  dividerTheme: const DividerThemeData(color: Miga.borde),
);

class FotoProducto extends StatelessWidget {
  const FotoProducto(this.producto, {super.key});
  final Producto producto;
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/fotos/${producto.foto}',
    fit: BoxFit.cover,
    width: double.infinity,
    height: double.infinity,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => ColoredBox(
      color: Miga.relieve,
      child: Icon(
        producto.bebida ? Icons.coffee_outlined : Icons.bakery_dining_outlined,
        color: Miga.acento,
        size: 36,
      ),
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.color = Miga.superficie,
    this.radio = 14,
  });
  final Widget child;
  final Color color;
  final double radio;
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radio),
      side: const BorderSide(color: Miga.borde),
    ),
    child: child,
  );
}

class Precio extends StatelessWidget {
  const Precio(this.centavos, {super.key});
  final int centavos;
  @override
  Widget build(BuildContext context) => Text(
    dinero(centavos),
    style: const TextStyle(
      fontWeight: FontWeight.w700,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
  );
}

void mensaje(BuildContext context, String texto) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));
}
