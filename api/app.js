import express from 'express';
import { createHash, randomInt } from 'node:crypto';
import { comprobarEstado, ErrorApi, etiquetas, estados, prepararPedido } from './pedidos.js';

const CODIGOS_TOKEN_INVALIDO = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

export function crearApi({ almacen, personal, verificar, enviar }) {
  const app = express();
  app.disable('x-powered-by');
  app.use(express.json({ limit: '32kb' }));

  const ahora = () => new Date().toISOString();
  const hash = (valor) => createHash('sha256').update(valor).digest('hex');
  const recientes = (registros, filtro, maximo) =>
    Object.values(registros).filter(filtro)
      .sort((a, b) => b.creado.localeCompare(a.creado)).slice(0, maximo);

  app.get('/salud', (_, res) => res.json({ estado: 'ok' }));
  app.use('/api', async (req, res, next) => {
    const token = req.get('authorization')?.match(/^Bearer (\S+)$/i)?.[1];
    if (!token) return res.status(401).json({ error: 'Inicia sesión.' });
    try {
      req.usuario = await verificar(token);
    } catch {
      return res.status(401).json({ error: 'La sesión no es válida o expiró.' });
    }
    next();
  });

  function exigirPersonal(req, _res, next) {
    if (!personal.has(req.usuario.uid)) throw new ErrorApi('Acción exclusiva del personal.', 403);
    next();
  }

  function claveDispositivo(fid) {
    if (typeof fid !== 'string' || !/^[A-Za-z0-9_-]{22}$/.test(fid)) {
      throw new ErrorApi('El identificador de instalación no es válido.');
    }
    return hash(fid);
  }

  app.put('/api/dispositivo', async (req, res) => {
    const fid = req.body?.fid;
    const clave = claveDispositivo(fid);
    await almacen.editar((datos) => {
      datos.dispositivos[clave] = { fid, uid: req.usuario.uid };
    });
    res.sendStatus(204);
  });

  app.delete('/api/dispositivo', async (req, res) => {
    const clave = claveDispositivo(req.body?.fid);
    await almacen.editar((datos) => {
      if (datos.dispositivos[clave]?.uid === req.usuario.uid) delete datos.dispositivos[clave];
    });
    res.sendStatus(204);
  });

  app.get('/api/panel', async (req, res) => {
    const datos = await almacen.leer();
    const { uid } = req.usuario;
    const propio = (registro) => registro.uid === uid;
    res.json({
      pedidos: recientes(datos.pedidos, propio, 60),
      avisos: recientes(datos.avisos, propio, 60),
      personal: personal.has(uid),
    });
  });

  app.get('/api/gestion', exigirPersonal, async (_req, res) => {
    const datos = await almacen.leer();
    const lista = recientes(datos.pedidos, () => true, 100).map((pedido) => {
      const avisoId = pedido.id + '_' + pedido.estado;
      const ultimoAviso = datos.avisos[avisoId];
      return {
        ...pedido,
        ultimoAvisoId: ultimoAviso ? avisoId : '',
        ultimoEnvio: ultimoAviso?.envio ?? '',
      };
    });
    res.json({ pedidos: lista });
  });

  function guardarAviso(datos, pedido) {
    const id = pedido.id + '_' + pedido.estado;
    datos.avisos[id] = {
      id,
      uid: pedido.uid,
      pedidoId: pedido.id,
      estado: pedido.estado,
      titulo: etiquetas[pedido.estado],
      cuerpo: 'Pedido #' + pedido.codigo + ' · ' + pedido.nombreSucursal,
      creado: ahora(),
      envio: 'pendiente',
    };
  }

  // La bandeja conserva el aviso con independencia del resultado del envío.
  async function intentarEnvio(id, { forzar = false } = {}) {
    try {
      const intento = await almacen.editar((datos) => {
        const aviso = datos.avisos[id];
        if (!aviso) return null;
        if (!forzar && (aviso.envio === 'enviado' ||
            (aviso.envio === 'enviando' && aviso.ultimoIntento > Date.now() - 60_000))) {
          return null;
        }
        aviso.envio = 'enviando';
        aviso.ultimoIntento = Date.now();
        const destinos = Object.entries(datos.dispositivos)
          .filter(([, d]) => d.uid === aviso.uid)
          .map(([clave, d]) => ({ clave, fid: d.fid }));
        return { aviso, destinos };
      });
      if (!intento) return;
      const { aviso, destinos } = intento;
      const resultados = await Promise.allSettled(destinos.map(({ fid }) => Promise.resolve().then(() => enviar({
        // La versión instalada del SDK acepta FIDs a través del campo token.
        token: fid,
        notification: { title: aviso.titulo, body: aviso.cuerpo },
        data: { pedidoId: aviso.pedidoId, avisoId: id, uid: aviso.uid },
      }))));
      const envio = !destinos.length ? 'sin_dispositivo' :
        resultados.some((r) => r.status === 'fulfilled') ? 'enviado' : 'error';
      const invalidos = [];
      resultados.forEach((r, indice) => {
        if (r.status === 'rejected') {
          const codigo = r.reason?.code ?? 'error';
          console.error('FCM:', codigo);
          if (CODIGOS_TOKEN_INVALIDO.has(codigo)) {
            invalidos.push(destinos[indice].clave);
          }
        }
      });
      await almacen.editar((datos) => {
        if (datos.avisos[id]) datos.avisos[id].envio = envio;
        for (const clave of invalidos) {
          if (datos.dispositivos[clave]?.uid === aviso.uid) {
            delete datos.dispositivos[clave];
          }
        }
      });
    } catch (error) {
      console.error('Error al procesar aviso:', error?.code ?? 'error');
    }
  }

  app.post('/api/pedidos', async (req, res) => {
    const { solicitud } = req.body ?? {};
    if (typeof solicitud !== 'string' || !/^[a-f0-9]{32}$/.test(solicitud)) {
      throw new ErrorApi('La solicitud del pedido no es válida.');
    }
    const { uid, email } = req.usuario;
    const id = hash(uid + ':' + solicitud);
    const { pedido, nuevo } = await almacen.editar((datos) => {
      if (datos.pedidos[id]) return { pedido: datos.pedidos[id], nuevo: false };
      const pedido = {
        ...prepararPedido(req.body),
        id,
        uid,
        clienteCorreo: typeof email === 'string' ? email : '',
        creado: ahora(),
        estado: 'registrado',
        codigo: String(randomInt(1000, 10000)),
        pago: 'al_retirar',
      };
      datos.pedidos[id] = pedido;
      guardarAviso(datos, pedido);
      return { pedido, nuevo: true };
    });
    res.status(nuevo ? 201 : 200).json({ pedido });
    void intentarEnvio(id + '_registrado');
  });

  app.patch('/api/pedidos/:id/estado', exigirPersonal, async (req, res) => {
    const { id } = req.params;
    const estado = req.body?.estado;
    if (!/^[a-f0-9]{64}$/.test(id)) throw new ErrorApi('Pedido inválido.', 404);
    if (!estados.includes(estado)) throw new ErrorApi('Estado inválido.');
    const pedido = await almacen.editar((datos) => {
      const pedido = datos.pedidos[id];
      if (!pedido) throw new ErrorApi('Pedido no encontrado.', 404);
      if (pedido.estado !== estado) {
        comprobarEstado(pedido.estado, estado);
        pedido.estado = estado;
        guardarAviso(datos, pedido);
      }
      return pedido;
    });
    res.json({ pedido });
    void intentarEnvio(id + '_' + estado);
  });

  app.post('/api/avisos/:id/reenviar', exigirPersonal, async (req, res) => {
    const { id } = req.params;
    if (!/^[a-f0-9]{64}_(registrado|preparando|listo|entregado)$/.test(id) ||
        !(await almacen.leer()).avisos[id]) throw new ErrorApi('Aviso no encontrado.', 404);
    await intentarEnvio(id, { forzar: true });
    res.json({ envio: (await almacen.leer()).avisos[id].envio });
  });

  app.use((_req, res) => res.status(404).json({ error: 'Ruta no encontrada.' }));
  app.use((error, _req, res, _next) => {
    if (error instanceof ErrorApi) return res.status(error.estado).json({ error: error.message });
    if (error.type === 'entity.parse.failed') return res.status(400).json({ error: 'JSON inválido.' });
    if (error.status === 413) return res.status(413).json({ error: 'La solicitud es demasiado grande.' });
    console.error(error?.code ?? error?.name ?? 'error');
    res.status(500).json({ error: 'El servidor no pudo completar la operación.' });
  });

  return app;
}
