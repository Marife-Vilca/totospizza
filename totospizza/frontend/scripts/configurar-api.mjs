// Escribe la URL del backend en environment.prod.ts antes del build de producción.
// Vercel: define la variable API_URL (p. ej. https://totospizza-api.up.railway.app/api/v1).
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const archivo = fileURLToPath(new URL('../src/app/core/config/environment.prod.ts', import.meta.url));
const apiUrl = process.env.API_URL?.trim().replace(/\/+$/, '');

if (!apiUrl) {
  console.warn('[configurar-api] API_URL no está definida: se usa la URL que ya tiene environment.prod.ts');
  process.exit(0);
}
if (!/^https:\/\/.+\/api\/v1$/.test(apiUrl)) {
  console.error(`[configurar-api] API_URL inválida: "${apiUrl}". Debe ser https://<backend>/api/v1`);
  process.exit(1);
}

const contenido = readFileSync(archivo, 'utf8');
const actualizado = contenido.replace(/apiUrl:\s*'[^']*'/, `apiUrl: '${apiUrl}'`);
writeFileSync(archivo, actualizado);
console.log(`[configurar-api] apiUrl = ${apiUrl}`);
