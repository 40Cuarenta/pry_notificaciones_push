import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, rm } from 'node:fs/promises';
import { once } from 'node:events';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { setTimeout } from 'node:timers/promises';
import { Almacen } from './almacen.js';
import { crearApi } from './app.js';

test('API registra, protege y notifica los cuatro estados con persistencia local', async (t) => {
  const carpeta = await mkdtemp(join(tmpdir(), 'miga-api-'));
  const ruta = join(carpeta, 'pedidos.json');
  const almacen = new Almacen(ruta);
  const enviados = [];
  const servidor = crearApi({
    almacen,
    personal: new Set(['barista']),
    verificar: async (uid) => {
      if (!['cliente', 'otra', 'barista'].includes(uid)) throw new Error('Inválido');
      return { uid, email: uid + '@miga.ec' };
    },
    enviar: async (aviso) => enviados.push(aviso),
  }).listen(0, '127.0.0.1');
  t.after(async () => {
    await new Promise((fin) => servidor.close(fin));
    await almacen.pendiente;
    await rm(carpeta, { recursive: true, force: true });
  });
  await once(servidor, 'listening');
  const base = 'http://127.0.0.1:' + servidor.address().port + '/api';
  const pedir = (metodo, ruta, uid, datos) => fetch(base + ruta, {
    method: metodo,
    headers: { authorization: 'Bearer ' + uid, 'content-type': 'application/json' },
    body: datos == null ? undefined : JSON.stringify(datos),
  });

  assert.equal((await pedir('GET', '/panel', 'invalido')).status, 401);
  const fid = 'c012345678901234567890';
  assert.equal((await pedir('PUT', '/dispositivo', 'cliente', { fid })).status, 204);
  const entrada = { solicitud: 'ab'.repeat(16), sucursal: 'centro',
    items: [{ producto: 'croissant', cantidad: 2 }] };
  const creado = await pedir('POST', '/pedidos', 'cliente', entrada);
  assert.equal(creado.status, 201);
  const { pedido } = await creado.json();
  assert.equal(pedido.total, 450);
  assert.equal(pedido.clienteCorreo, 'cliente@miga.ec');
  const repetido = await pedir('POST', '/pedidos', 'cliente', entrada);
  assert.equal(repetido.status, 200);
  assert.equal((await repetido.json()).pedido.id, pedido.id);
  const privado = await (await pedir('GET', '/panel', 'otra')).json();
  assert.deepEqual(privado.pedidos, []);
  assert.deepEqual(privado.avisos, []);
  const estado = '/pedidos/' + pedido.id + '/estado';
  assert.equal((await pedir('PATCH', estado, 'cliente', { estado: 'preparando' })).status, 403);
  assert.equal((await pedir('PATCH', estado, 'barista', { estado: 'listo' })).status, 409);
  for (const siguiente of ['preparando', 'listo', 'entregado']) {
    const resultado = await pedir('PATCH', estado, 'barista', { estado: siguiente });
    assert.equal(resultado.status, 200);
    assert.equal((await resultado.json()).pedido.estado, siguiente);
  }
  const reabierto = new Almacen(ruta);
  let persistidos;
  for (let i = 0; i < 50; i++) {
    persistidos = await almacen.leer();
    const avisos = Object.values(persistidos.avisos);
    if (avisos.length === 4 && avisos.every((a) => a.envio === 'enviado')) break;
    await setTimeout(20);
  }
  assert.equal(enviados.length, 4);
  assert.ok(enviados.every((m) => m.token === fid && m.data.pedidoId === pedido.id));

  const gestion = await (await pedir('GET', '/gestion', 'barista')).json();
  assert.equal(gestion.pedidos[0].clienteCorreo, 'cliente@miga.ec');
  assert.equal(gestion.pedidos[0].ultimoAvisoId, pedido.id + '_entregado');
  assert.equal(gestion.pedidos[0].ultimoEnvio, 'enviado');

  const reenvio = await pedir('POST', '/avisos/' + pedido.id + '_entregado/reenviar', 'barista');
  assert.equal(reenvio.status, 200);
  assert.equal((await reenvio.json()).envio, 'enviado');
  assert.equal(enviados.length, 5);

  persistidos = await reabierto.leer();
  assert.equal(persistidos.pedidos[pedido.id].estado, 'entregado');
  assert.ok(Object.values(persistidos.avisos).every((a) => a.envio === 'enviado'));
  assert.deepEqual(new Set(Object.values(persistidos.avisos).map((a) => a.estado)),
    new Set(['registrado', 'preparando', 'listo', 'entregado']));
});

test('API elimina automáticamente tokens FCM vencidos o no registrados', async (t) => {
  const carpeta = await mkdtemp(join(tmpdir(), 'miga-token-'));
  const ruta = join(carpeta, 'pedidos.json');
  const almacen = new Almacen(ruta);
  const servidor = crearApi({
    almacen,
    personal: new Set(['barista']),
    verificar: async (uid) => ({ uid, email: uid + '@miga.ec' }),
    enviar: async () => {
      const err = new Error('No registrado');
      err.code = 'messaging/registration-token-not-registered';
      throw err;
    },
  }).listen(0, '127.0.0.1');
  t.after(async () => {
    await new Promise((fin) => servidor.close(fin));
    await almacen.pendiente;
    await rm(carpeta, { recursive: true, force: true });
  });
  await once(servidor, 'listening');
  const base = 'http://127.0.0.1:' + servidor.address().port + '/api';
  const pedir = (metodo, ruta, uid, datos) => fetch(base + ruta, {
    method: metodo,
    headers: { authorization: 'Bearer ' + uid, 'content-type': 'application/json' },
    body: datos == null ? undefined : JSON.stringify(datos),
  });

  const fid = 'x012345678901234567890';
  assert.equal((await pedir('PUT', '/dispositivo', 'cliente', { fid })).status, 204);
  const creado = await pedir('POST', '/pedidos', 'cliente', {
    solicitud: 'cd'.repeat(16),
    sucursal: 'centro',
    items: [{ producto: 'croissant', cantidad: 1 }],
  });
  assert.equal(creado.status, 201);

  let datos;
  for (let i = 0; i < 40; i++) {
    datos = await almacen.leer();
    if (Object.keys(datos.dispositivos).length === 0) break;
    await setTimeout(20);
  }
  assert.equal(Object.keys(datos.dispositivos).length, 0);
});
