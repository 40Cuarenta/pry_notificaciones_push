import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dominio/modelos.dart';
import '../rutas.dart';
import 'cafeteria_viewmodel.dart';
import 'carta.dart';
import 'pedidos.dart';
import 'tema.dart';

class AccesoView extends StatefulWidget {
  const AccesoView({super.key});
  @override
  State<AccesoView> createState() => _AccesoViewState();
}

class _AccesoViewState extends State<AccesoView> {
  final _formulario = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  bool registro = false, ocupado = false, oculta = true;
  String? error, aviso;

  Future<void> _recuperarClave() async {
    final ctrl = TextEditingController(text: _correo.text.trim());
    final correo = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Recuperar contraseña'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Escribe tu correo para enviarte un enlace de restablecimiento.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Correo electrónico',
                prefixIcon: Icon(Icons.mail_outline),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Enviar enlace'),
          ),
        ],
      ),
    );
    if (correo == null || correo.isEmpty || !mounted) return;
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(correo)) {
      setState(() {
        error = 'Escribe un correo válido para recuperar tu contraseña.';
        aviso = null;
      });
      return;
    }
    setState(() {
      ocupado = true;
      error = null;
      aviso = null;
    });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: correo);
      if (mounted) {
        setState(() => aviso = 'Enviamos un enlace de recuperación a $correo.');
      }
    } on FirebaseAuthException catch (ex) {
      if (mounted) {
        setState(
          () => error = ex.code == 'network-request-failed'
              ? 'Revisa tu conexión e intenta de nuevo.'
              : 'No se pudo enviar el enlace de recuperación.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'No se pudo enviar el enlace de recuperación.');
      }
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  Future<void> _enviar() async {
    if (ocupado || !_formulario.currentState!.validate()) return;
    setState(() {
      ocupado = true;
      error = null;
    });
    try {
      final auth = FirebaseAuth.instance;
      if (registro) {
        await auth.createUserWithEmailAndPassword(
          email: _correo.text.trim(),
          password: _clave.text,
        );
      } else {
        await auth.signInWithEmailAndPassword(
          email: _correo.text.trim(),
          password: _clave.text,
        );
      }
    } on FirebaseAuthException catch (ex) {
      if (!mounted) return;
      setState(
        () => error = switch (ex.code) {
          'invalid-credential' ||
          'wrong-password' ||
          'user-not-found' => 'El correo o la contraseña no son correctos.',
          'email-already-in-use' => 'Ya hay una cuenta con ese correo.',
          'invalid-email' => 'Revisa el formato del correo.',
          'weak-password' => 'Usa una contraseña de al menos seis caracteres.',
          'operation-not-allowed' =>
            'Activa Correo/Contraseña en Firebase Authentication.',
          'network-request-failed' => 'Revisa tu conexión e intenta de nuevo.',
          'too-many-requests' =>
            'Espera unos minutos antes de volver a intentar.',
          _ => 'No se pudo completar el acceso.',
        },
      );
    } catch (_) {
      if (mounted) setState(() => error = 'No se pudo completar el acceso.');
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  void dispose() {
    _correo.dispose();
    _clave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 288,
          child: _GranosFondo(),
        ),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(24, 36, 24, 32),
                children: [
                  const Icon(
                    Icons.coffee_outlined,
                    size: 30,
                    color: Miga.acento,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Miga Café',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 44),
                  Text(
                    registro ? 'Crear cuenta' : 'Iniciar sesión',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),
                  AutofillGroup(
                    child: Form(
                      key: _formulario,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _correo,
                            enabled: !ocupado,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'Correo electrónico',
                              prefixIcon: Icon(Icons.mail_outline),
                            ),
                            validator: (v) =>
                                RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                    .hasMatch(v?.trim() ?? '')
                                ? null
                                : 'Escribe un correo válido.',
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _clave,
                            enabled: !ocupado,
                            obscureText: oculta,
                            autofillHints: [
                              registro
                                  ? AutofillHints.newPassword
                                  : AutofillHints.password,
                            ],
                            onFieldSubmitted: (_) => _enviar(),
                            decoration: InputDecoration(
                              labelText: 'Contraseña',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                onPressed: () =>
                                    setState(() => oculta = !oculta),
                                tooltip: oculta
                                    ? 'Mostrar contraseña'
                                    : 'Ocultar contraseña',
                                icon: Icon(
                                  oculta
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (v) => (v?.length ?? 0) >= 6
                                ? null
                                : 'Escribe al menos seis caracteres.',
                          ),
                          if (!registro)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: ocupado ? null : _recuperarClave,
                                child: const Text('¿Olvidaste tu contraseña?'),
                              ),
                            ),
                          if (aviso != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                aviso!,
                                style: const TextStyle(color: Miga.acento),
                              ),
                            ),
                          if (error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Semantics(
                                liveRegion: true,
                                child: Text(
                                  error!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: ocupado ? null : _enviar,
                            child: Text(
                              ocupado
                                  ? 'Un momento…'
                                  : registro
                                  ? 'Crear cuenta'
                                  : 'Entrar',
                            ),
                          ),
                          TextButton(
                            onPressed: ocupado
                                ? null
                                : () => setState(() {
                                    registro = !registro;
                                    error = null;
                                  }),
                            child: Text(
                              registro
                                  ? 'Ya tengo una cuenta'
                                  : 'Crear una cuenta',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _GranosFondo extends StatelessWidget {
  const _GranosFondo();

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset(
        'assets/fotos/granos.jpg',
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const ColoredBox(color: Miga.fondo),
      ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x66181411), Color(0xC8181411), Miga.fondo],
            stops: [0, .55, 1],
          ),
        ),
      ),
    ],
  );
}

class CafeteriaView extends StatefulWidget {
  const CafeteriaView({super.key, required this.usuario});
  final User usuario;
  @override
  State<CafeteriaView> createState() => _CafeteriaViewState();
}

class _CafeteriaViewState extends State<CafeteriaView> {
  int _indice = 0;
  bool _saliendo = false;
  StreamSubscription<RemoteMessage>? _suscripcion;
  CafeteriaViewModel? _modelo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_modelo != null) return;
    final modelo = context.read<CafeteriaViewModel>();
    _modelo = modelo;
    modelo.addListener(_abrirDesdePush);
    _suscripcion = modelo.mensajes.listen((aviso) {
      if (!mounted) return;
      mensaje(context, aviso.notification?.title ?? 'Tienes un aviso de Miga.');
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _abrirDesdePush());
  }

  void _abrirDesdePush() {
    final modelo = _modelo;
    final id = modelo?.pedidoAbiertoDesdePush;
    if (!mounted || modelo == null || id == null) return;
    modelo.pedidoAbiertoDesdePush = null;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      Navigator.of(context).popUntil((ruta) => ruta.isFirst);
      setState(() => _indice = 1);
      await modelo.recargar();
      if (!mounted) return;
      final pedido = modelo.pedidos.where((p) => p.id == id).firstOrNull;
      if (pedido != null) {
        Navigator.pushNamed(context, Rutas.seguimiento, arguments: pedido);
      }
    });
  }

  Future<void> _abrirCarrito() async {
    final pedido = await Navigator.pushNamed<Pedido>(context, Rutas.carrito);
    if (!mounted || pedido == null) return;
    setState(() => _indice = 1);
    Navigator.pushNamed(context, Rutas.seguimiento, arguments: pedido);
  }

  Future<void> _salir() async {
    setState(() => _saliendo = true);
    try {
      await context.read<CafeteriaViewModel>().desvincularAlSalir();
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      if (mounted) mensaje(context, e.toString());
    } finally {
      if (mounted) setState(() => _saliendo = false);
    }
  }

  @override
  void dispose() {
    _modelo?.removeListener(_abrirDesdePush);
    _suscripcion?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final modelo = context.watch<CafeteriaViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: Text('Miga Café', style: Theme.of(context).textTheme.titleLarge),
        actions: [
          IconButton(
            icon: Badge.count(
              isLabelVisible: modelo.avisosSinLeer > 0,
              count: modelo.avisosSinLeer,
              backgroundColor: Miga.acento,
              textColor: Miga.fondo,
              child: const Icon(Icons.notifications_outlined),
            ),
            tooltip: 'Avisos del pedido',
            onPressed: () => mostrarAvisos(context),
          ),
          PopupMenuButton<String>(
            tooltip: 'Opciones de cuenta',
            onSelected: (opcion) {
              if (opcion == 'salir') _salir();
            },
            itemBuilder: (_) => [
              PopupMenuItem<String>(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.usuario.email ?? 'Cuenta activa',
                      style: const TextStyle(
                        color: Miga.texto,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      modelo.personal ? 'Personal de cafetería' : 'Cliente',
                      style: const TextStyle(
                        color: Miga.acento,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'salir',
                enabled: !_saliendo && !modelo.confirmando,
                child: const Text('Cerrar sesión'),
              ),
            ],
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: IndexedStack(
            index: _indice,
            children: const [CartaView(), PedidosView()],
          ),
        ),
      ),
      floatingActionButton: modelo.cantidad == 0
          ? null
          : FilledButton.icon(
              onPressed: _abrirCarrito,
              icon: const Icon(Icons.shopping_bag_outlined),
              label: Text(
                'Ver pedido (${modelo.cantidad}) · ${dinero(modelo.total)}',
              ),
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            label: 'Menú',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Pedidos',
          ),
        ],
      ),
    );
  }
}
