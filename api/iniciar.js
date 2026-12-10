import { readFile, mkdir, writeFile } from 'node:fs/promises';
import { homedir } from 'node:os';
import { join } from 'node:path';
import { createInterface } from 'node:readline/promises';

const proyecto = 'appnotificaciones-caca5';
const ruta = process.env.GOOGLE_APPLICATION_CREDENTIALS ||
  join(homedir(), 'Downloads', 'miga-firebase.json');
const carpeta = new URL('./datos/', import.meta.url);
const ajustes = new URL('ejecucion-local.json', carpeta);

async function iniciar() {
  let credencial;
  try {
    credencial = JSON.parse(await readFile(ruta, 'utf8'));
  } catch {
    throw new Error('Guarda la clave de Firebase como miga-firebase.json en Descargas y vuelve a ejecutar npm run iniciar.');
  }
  if (credencial.type !== 'service_account' || credencial.project_id !== proyecto ||
      !credencial.private_key || !credencial.client_email) {
    throw new Error('El JSON debe ser la clave de cuenta de servicio del proyecto ' + proyecto + '.');
  }

  let uid = process.env.CAFETERIA_PERSONAL_UIDS;
  if (uid == null && !process.argv.includes('--configurar')) {
    try {
      uid = JSON.parse(await readFile(ajustes, 'utf8')).uid;
    } catch (error) {
      if (error.code !== 'ENOENT') throw error;
    }
  }
  if (uid == null) {
    const terminal = createInterface({ input: process.stdin, output: process.stdout });
    try {
      uid = (await terminal.question('UID del personal (Enter si solo probarás como cliente): ')).trim();
    } finally {
      terminal.close();
    }
    await mkdir(carpeta, { recursive: true });
    await writeFile(ajustes, JSON.stringify({ uid }), { mode: 0o600 });
  }

  process.env.CAFETERIA_PERSONAL_UIDS = uid;
  process.env.FIREBASE_PROJECT_ID = proyecto;
  process.env.GOOGLE_APPLICATION_CREDENTIALS = ruta;
  await import('./servidor.js');
}

iniciar().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
