import { readFileSync } from 'node:fs';

export const catalogo = JSON.parse(readFileSync(new URL('../assets/catalogo.json', import.meta.url)));
export const estados = ['registrado', 'preparando', 'listo', 'entregado'];
export const etiquetas = {
  registrado: 'Pedido registrado',
  preparando: 'Estamos preparando tu pedido',
  listo: 'Tu pedido está listo',
  entregado: 'Pedido entregado',
};

export class ErrorApi extends Error {
  constructor(mensaje, estado = 400) {
    super(mensaje);
    this.estado = estado;
  }
}

export function prepararPedido({ sucursal, items } = {}) {
  const local = catalogo.sucursales.find((s) => s.id === sucursal);
  if (!local) throw new ErrorApi('Selecciona una sucursal válida.');
  if (!Array.isArray(items) || items.length < 1 || items.length > 40) {
    throw new ErrorApi('Agrega entre 1 y 40 líneas al pedido.');
  }
  const lineas = items.map((i) => {
    const p = catalogo.productos.find((producto) => producto.id === i?.producto);
    if (!p || !Number.isInteger(i.cantidad) || i.cantidad < 1 || i.cantidad > 20) {
      throw new ErrorApi('Verifica el producto y su cantidad.');
    }
    const opciones = {};
    let unitario = p.precio;
    if (p.bebida) {
      const { tamano, leche, temperatura, extras } = i.opciones ?? {};
      const lista = catalogo.personalizacion;
      if (!Object.hasOwn(lista.tamanos, tamano) || !Object.hasOwn(lista.leches, leche) ||
          !['Caliente', 'Con hielo'].includes(temperatura) ||
          !Array.isArray(extras) || extras.length > 3 ||
          new Set(extras).size !== extras.length ||
          !extras.every((e) => Object.hasOwn(lista.extras, e))) {
        throw new ErrorApi('Revisa las opciones de la bebida.');
      }
      Object.assign(opciones, { tamano, leche, temperatura, extras: [...extras].sort() });
      unitario += lista.tamanos[tamano] + lista.leches[leche] +
        extras.reduce((total, e) => total + lista.extras[e], 0);
    }
    return { producto: p.id, nombre: p.nombre, cantidad: i.cantidad, unitario, opciones };
  });
  return {
    sucursal: local.id,
    nombreSucursal: local.nombre,
    items: lineas,
    total: lineas.reduce((total, i) => total + i.unitario * i.cantidad, 0),
  };
}

export function comprobarEstado(actual, nuevo) {
  if (!estados.includes(actual) || estados[estados.indexOf(actual) + 1] !== nuevo || !estados.includes(nuevo)) {
    throw new ErrorApi('El pedido solo puede avanzar al siguiente estado.', 409);
  }
}
