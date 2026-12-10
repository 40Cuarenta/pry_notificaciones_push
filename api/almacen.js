import { mkdir, readFile, rename, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { setTimeout } from 'node:timers/promises';

// Serializa las operaciones y reemplaza el archivo solo tras escribirlo completo.
export class Almacen {
  constructor(ruta) {
    this.ruta = resolve(ruta);
    this.pendiente = Promise.resolve();
  }

  async #leerArchivo() {
    try {
      return JSON.parse(await readFile(this.ruta, 'utf8'));
    } catch (error) {
      if (error.code === 'ENOENT') return { pedidos: {}, avisos: {}, dispositivos: {} };
      throw error;
    }
  }

  leer() {
    return this.#encolar(() => this.#leerArchivo());
  }

  editar(cambiar) {
    return this.#encolar(async () => {
      const datos = await this.#leerArchivo();
      const resultado = cambiar(datos);
      await mkdir(dirname(this.ruta), { recursive: true });
      const temporal = this.ruta + '.tmp';
      await writeFile(temporal, JSON.stringify(datos), { mode: 0o600 });
      for (let intento = 0; ; intento++) {
        try {
          await rename(temporal, this.ruta);
          break;
        } catch (error) {
          if (intento >= 4 || !['EPERM', 'EBUSY', 'EACCES'].includes(error.code)) throw error;
          await setTimeout(25 * 2 ** intento);
        }
      }
      return resultado;
    });
  }

  #encolar(accion) {
    const tarea = this.pendiente.then(accion);
    this.pendiente = tarea.catch(() => {});
    return tarea;
  }
}
