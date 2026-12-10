import { test } from 'node:test';
import assert from 'node:assert/strict';
import { comprobarEstado, prepararPedido } from './pedidos.js';

test('Calcula el precio en el servidor y suma extras y cantidad', () => {
  const pedido = prepararPedido({ sucursal: 'centro', items: [
    { producto: 'latte', cantidad: 2, unitario: 1,
      opciones: { tamano: 'Mediano', leche: 'Avena', temperatura: 'Caliente', extras: ['Shot extra'] } },
  ] });
  assert.equal(pedido.total, 1000);
});

test('Rechaza cantidades inválidas y extras repetidos', () => {
  assert.throws(() => prepararPedido({ sucursal: 'centro', items: [{ producto: 'croissant', cantidad: 0 }] }));
  assert.throws(() => prepararPedido({ sucursal: 'centro', items: [
    { producto: 'latte', cantidad: 1,
      opciones: { tamano: 'Chico', leche: 'Entera', temperatura: 'Caliente', extras: ['Vainilla', 'Vainilla'] } },
  ] }));
});

test('El estado solo avanza en el orden previsto', () => {
  comprobarEstado('registrado', 'preparando');
  comprobarEstado('preparando', 'listo');
  comprobarEstado('listo', 'entregado');
  assert.throws(() => comprobarEstado('registrado', 'listo'));
  assert.throws(() => comprobarEstado('entregado', 'preparando'));
});
