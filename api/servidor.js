import { fileURLToPath } from 'node:url';
import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getMessaging } from 'firebase-admin/messaging';
import { Almacen } from './almacen.js';
import { crearApi } from './app.js';

const projectId = process.env.FIREBASE_PROJECT_ID;
if (!projectId) throw new Error('Define FIREBASE_PROJECT_ID antes de iniciar la API.');
initializeApp({ credential: applicationDefault(), projectId });
const almacen = new Almacen(process.env.CAFETERIA_DATOS ||
  fileURLToPath(new URL('./datos/cafeteria.json', import.meta.url)));
const personal = new Set((process.env.CAFETERIA_PERSONAL_UIDS ?? '')
  .split(',').map((uid) => uid.trim()).filter(Boolean));
const app = crearApi({
  almacen,
  personal,
  verificar: (token) => getAuth().verifyIdToken(token),
  enviar: (mensaje) => getMessaging().send(mensaje),
});
const puerto = Number(process.env.PORT ?? 8080);
app.listen(puerto, process.env.HOST ?? '127.0.0.1', () => console.log('API de Miga en el puerto ' + puerto));
