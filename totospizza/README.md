# 🍕 Toto's Pizza · Sistema web de pedidos

Sistema transaccional de una pizzería de Ica: catálogo con alérgenos, personalización de pizzas, carrito,
pago online, seguimiento del pedido y paneles para **Administrador, Pizzero, Despachador y Motorizado**.
Incluye *Stock Web Exclusivo* (masas reservadas para la venta online) y liquidación automática a motorizados.

> Proyecto Final · Herramientas de Prototipado — del prototipo en Figma (APF3) a la web oficial.

---

## 📑 Contenido

- [Tecnologías](#-tecnologías)
- [Estructura del proyecto](#-estructura-del-proyecto)
- [Ejecutar en local](#-ejecutar-en-local)
- [Usuario inicial y datos](#-usuario-inicial-y-datos)
- [Subir a la nube](#-subir-a-la-nube)
- [Variables de entorno](#-variables-de-entorno)
- [API](#-api)

---

## 🛠 Tecnologías

| Capa | Detalle |
|---|---|
| Frontend | Angular 21 · SCSS con tokens del Design System · Atomic Design |
| Backend | Java 21 · Spring Boot 4 · Spring Security (JWT) · Spring Data JPA · MapStruct · Lombok |
| Base de datos | PostgreSQL · Flyway (migraciones y datos de prueba) |
| Imágenes | Cloudinary (nube) o carpeta local (desarrollo) |
| Nube | Railway (backend con Docker + PostgreSQL) · Vercel (frontend) |

---

## 📂 Estructura del proyecto

```
totospizza/
├── backend/                     API REST con Spring Boot (3 capas)
│   ├── src/main/java/com/totospizza/
│   │   ├── controller/          Presentación: auth, publico, cliente, cocina, despacho, reparto, admin
│   │   ├── dto/ · mapper/       Datos de entrada/salida y conversión entidad ⇆ DTO
│   │   ├── service/ · impl/     Negocio (interfaces e implementaciones)
│   │   ├── rules/               Calculadoras, generadores y políticas de negocio
│   │   ├── repository/ · model/ Datos: JPA y entidades
│   │   └── config/ · security/  Transversal: CORS, JWT, archivos, Cloudinary
│   ├── src/main/resources/
│   │   └── db/migration/        Tablas, configuración base y admin (Flyway)
│   ├── sql/                     pgAdmin, ejemplos de INSERT y guía de datos → sql/README.md
│   ├── Dockerfile               Imagen para Railway
│   └── .env.example             Plantilla de variables (copiar a .env)
├── frontend/                    Aplicación Angular
│   ├── src/app/                 core/ · shared/ · layout/ · features/ · styles/tokens/
│   ├── public/images/           Imágenes fijas del catálogo y sedes
│   ├── scripts/configurar-api.mjs  Pone la URL del backend en el build de la nube
│   └── vercel.json              Configuración de Vercel
├── database/diagramas/          Modelo entidad-relación
├── docs/                        Entregables del Proyecto Final, Figma, ADR, API
└── infra/                       Docker y Nginx (opcional)
```

| Pantallas de Figma | Frontend (`features/`) | Backend (`controller/`) |
|---|---|---|
| Login, Registro, Olvidé mi contraseña | `auth` | `auth` |
| Home, Menú, Detalle, Locales, Nosotros | `home`, `catalogo`, `locales`, `nosotros` | `publico` |
| Personalización (5 pasos), Carrito, Checkout | `personalizacion`, `carrito`, `checkout` | `cliente`, `publico` |
| Confirmación, Seguimiento, Perfil | `pedido`, `perfil` | `cliente` |
| Panel de cocina · Mostrador · Mis entregas | `cocina` · `despacho` · `reparto` | `cocina` · `despacho` · `reparto` |
| Resumen, Pedidos, Empleados, Finanzas, Configuración | `admin/*` | `admin` |

---

## 💻 Ejecutar en local

**Requisitos:** Java 21, Node 22+, PostgreSQL 16 (pgAdmin).

```bash
# 1. Base de datos (solo la primera vez): ver backend/sql/README.md

# 2. Backend
cd backend
cp .env.example .env          # en Windows: copy .env.example .env   → llena tus claves
./mvnw spring-boot:run        # en Windows: mvnw.cmd spring-boot:run
# → http://localhost:8080/api/v1/publico/home

# 3. Frontend
cd frontend
npm install
npm start
# → http://localhost:4200
```

En VS Code también puedes usar **Run and Debug → "Backend Toto's Pizza (dev)"** (lee `backend/.env`).

Pruebas del backend: `./mvnw test` · Pruebas del frontend: `npm test`

---

## 👤 Usuario inicial y datos

La base arranca **vacía**: solo tablas, configuración base y un administrador.

| Correo | Clave temporal |
|---|---|
| `admin@totospizza.pe` | `Toto1234` → cámbiala en "Mi cuenta" al primer ingreso |

Con ese usuario registras desde el panel tus sedes, productos, promociones y empleados.
Si prefieres SQL, el orden de carga y ejemplos están en [`backend/sql/README.md`](backend/sql/README.md).

---

## ☁️ Subir a la nube

| Parte | Servicio | Por qué |
|---|---|---|
| Backend + PostgreSQL | **Railway** | Los dos en el mismo proyecto, conectados por red privada |
| Frontend | **Vercel** | Sitio estático en CDN: la página carga al instante, nunca se "duerme" |

**Plan de Railway:** la prueba da 5 USD durante 30 días. Después, el plan Free (1 USD/mes) duerme el
backend tras 5–10 min sin uso: la página carga igual (está en Vercel), pero los datos tardan unos segundos
la primera vez mientras despierta. Para que el backend nunca duerma: plan **Hobby** (5 USD/mes).

### 1. Railway: base de datos

1. Sube el proyecto a GitHub (el `.gitignore` ya excluye `.env`, `node_modules`, `target` y `_respaldo`).
2. [railway.com](https://railway.com) → **New Project → Deploy PostgreSQL**. Se crea el servicio `Postgres`.

### 2. Railway: backend

1. En el mismo proyecto: **+ Create → GitHub Repo** → elige tu repositorio.
2. Servicio nuevo → **Settings**:
   - **Root Directory:** `backend` (si tu repositorio empieza una carpeta arriba: `totospizza/backend`). Railway detecta el `Dockerfile`.
   - **Networking → Generate Domain** → puerto `8080`. Esa es la URL del backend.
3. **Variables** → *Raw Editor* → pega y completa:

   ```env
   DB_URL=jdbc:postgresql://${{Postgres.PGHOST}}:${{Postgres.PGPORT}}/${{Postgres.PGDATABASE}}
   DB_USERNAME=${{Postgres.PGUSER}}
   DB_PASSWORD=${{Postgres.PGPASSWORD}}
   JWT_SECRET=<48+ caracteres aleatorios: openssl rand -base64 48>
   CLOUDINARY_URL=cloudinary://<api_key>:<api_secret>@<cloud_name>
   CORS_ORIGENES=https://<tu-proyecto>.vercel.app
   APP_FRONTEND_URL=https://<tu-proyecto>.vercel.app
   ```

   `${{Postgres.X}}` se escribe tal cual: Railway lo reemplaza por los datos de tu base.
4. **Deploy**. En los logs debe salir `Successfully applied 6 migrations` e `Imágenes: Cloudinary`.
   Prueba `https://<tu-backend>.up.railway.app/api/v1/publico/home`.

### 3. Vercel: frontend

1. [vercel.com](https://vercel.com) → **Add New → Project** → importa el repositorio.
2. **Root Directory:** `frontend` (o `totospizza/frontend`). El resto lo toma de `vercel.json`.
3. **Environment Variables:** `API_URL` = `https://<tu-backend>.up.railway.app/api/v1`
4. **Deploy** → copia la URL de Vercel y ponla en `CORS_ORIGENES` y `APP_FRONTEND_URL` de Railway.

### Checklist final

- [ ] La landing de Vercel carga al instante
- [ ] Login como admin y cambio de clave
- [ ] Registrar una sede, un producto con imagen (URL `https://res.cloudinary.com/...`) y un empleado de cada rol
- [ ] Pedido de cliente → cocina → mostrador → motorizado → entregado

---

## 🔐 Variables de entorno

Todas están explicadas en [`backend/.env.example`](backend/.env.example). En local van en `backend/.env`;
en la nube, en *Variables* de Railway. **Nunca subas `.env` a GitHub.**

| Variable | Obligatoria | Uso |
|---|---|---|
| `DB_URL` (nube) o `DB_HOST`/`DB_PORT`/`DB_NAME` (local) | Sí | Conexión a PostgreSQL |
| `DB_USERNAME`, `DB_PASSWORD` | Sí | Usuario de la aplicación |
| `DB_MIGRATION_USERNAME`, `DB_MIGRATION_PASSWORD` | Solo local | Rol con permisos de Flyway |
| `JWT_SECRET` | Sí en la nube | Firma de los tokens (≥ 32 caracteres) |
| `CORS_ORIGENES` | Sí en la nube | URL(s) del frontend |
| `CLOUDINARY_URL` | Sí en la nube | Sin ella las imágenes se guardan en disco (en la nube se borran al redesplegar) |
| `MAIL_*`, `APP_FRONTEND_URL` | No | Correo de recuperación de contraseña |
| `API_URL` (Vercel) | Sí | URL del backend para el build del frontend |

---

## 🔌 API

Base: `http://localhost:8080/api/v1` (local) · `https://<tu-backend>.up.railway.app/api/v1` (nube).
Autenticación con `Authorization: Bearer <token>` obtenido en `/auth/login`.

| Grupo | Ruta base | Acceso | Incluye |
|---|---|---|---|
| Autenticación | `/auth` | Público | Login, registro, refresh, recuperar contraseña |
| Público | `/publico` | Público | Home, menú y filtros, detalle, promociones, sedes, reseñas, personalización, configuración |
| Cliente | `/cliente` | CLIENTE | Perfil y direcciones, carrito, pedidos y pago, pizzas personalizadas, reseñas |
| Cocina | `/cocina` | PIZZERO | Cola de pedidos y cambio de estado (preparación, horno, listo) |
| Despacho | `/despacho` | DESPACHADOR | Mostrador, recojos, asignación de motorizado |
| Reparto | `/reparto` | MOTORIZADO | Mis entregas, salida, confirmación con PIN, entrega fallida |
| Notificaciones | `/notificaciones` | Autenticado | Listar y marcar como leídas |
| Administración | `/admin/*` | ADMINISTRADOR | Productos, categorías, etiquetas, ingredientes, tamaños, masas, promociones, sedes, inventario, pedidos, empleados, finanzas, reseñas, configuración, imágenes |

---

## Convenciones

- Nombres técnicos en inglés (`controller`, `service`, `product-card`); dominio en español (`pedido`, `catalogo`, `cocina`).
- Una migración nueva = un archivo nuevo `V106__descripcion.sql` o mayor; nunca se edita una que ya corrió.
- Los ADR van en `docs/adr/`.
