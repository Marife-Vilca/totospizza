# SQL de Toto's Pizza

## Qué hace Flyway (y qué no)

Al encender el backend, Flyway ejecuta **una sola vez** los scripts de `src/main/resources/db/migration/`
y anota cuáles ya corrió en la tabla `flyway_schema_history`. Solo crea la estructura, **no tus registros**:

| Script | Qué crea |
|---|---|
| `V1__esquema_inicial.sql` | Todas las tablas e índices |
| `V2__datos_base.sql` | Configuración que el sistema necesita: parámetros (delivery, tiempos), métodos de pago, categorías Pizzas/Bebidas/Salsas, etiquetas de alérgenos e ingrediente "Masa de pizza" |
| `V102`–`V104` | Secuencia del número de pedido y columnas nuevas |
| `V105__usuario_administrador.sql` | El único usuario: `admin@totospizza.pe` / `Toto1234` (cámbiala al entrar) |

Todo lo demás (sedes, productos, empleados, clientes, pedidos) lo registras tú desde cero.

> La próxima migración de estructura debe llamarse **`V106__descripcion.sql`** o mayor.
> Nunca edites un script que ya corrió: Flyway detecta el cambio y el backend no arranca.

## Cómo cargar tus datos reales

**Opción 1 — Panel de administrador (recomendado):** entra con el admin y registra sedes (con horario,
zonas de reparto y stock web de masas), tamaños, tipos de masa, ingredientes, productos, promociones y empleados.
Así los datos pasan por las mismas validaciones que la web.

**Opción 2 — SQL:** ejecuta tus `INSERT` en pgAdmin (local) o en Railway (*Postgres → Data* o conectando
pgAdmin con la URL pública de *Postgres → Connect*). Orden recomendado por las llaves foráneas:

1. `sucursales` → `horarios_sucursal`, `zonas_reparto`
2. `tamanos_pizza`, `tipos_masa`, `ingredientes`, `categorias`, `etiquetas`
3. `productos` → `producto_tamanos`, `producto_etiquetas`, `producto_ingredientes`
4. `promociones` → `promocion_items`
5. `usuarios` → `empleados` (pizzero, despachador, motorizado), `direcciones_cliente`
6. `inventario_ingredientes` (incluye la masa con canal `ONLINE` = Stock Web Exclusivo)

Las contraseñas van cifradas con BCrypt (`contrasena_hash`). Lo más simple: crea los usuarios desde la web
(registro de clientes y "Empleados" en el panel admin).

## Carga completa (carta artesanal + historial de ventas)

`carga-completa/totospizza_carga_completa.sql` deja el sistema listo para usar todas las funciones:
3 sedes de Ica, 11 pizzas artesanales × 3 tamaños, antojitos, bebidas, 19 promociones, personal por sede,
13 clientes, ~460 pedidos de los últimos 90 días (pagos, entregas, reseñas, finanzas), turnos,
pagos a motorizados y pedidos en curso de hoy para cocina, mostrador y reparto.

- Se ejecuta **una sola vez**, después de que el backend creó las tablas y el admin.
- Si la base ya tiene productos o sedes, se detiene sin cambiar nada.
- En Railway también se puede cargar sin pgAdmin: la misma carga está en `src/main/resources/db/carga/V106__carga_completa.sql`
  y corre sola si el backend tiene la variable `SPRING_FLYWAY_LOCATIONS=classpath:db/migration,classpath:db/carga`.
  **Después de cargar, no borres esa variable** (Flyway la necesita para validar) y la próxima migración será `V107`.
- Clave de los usuarios nuevos: `Toto1234` (`pizzero@`, `despachador@`, `motorizado@`, `cliente@totospizza.pe`).

## Carpetas

| Carpeta | Uso |
|---|---|
| `local/` | Crear roles y base en pgAdmin (solo la primera vez, ver abajo) |
| `carga-completa/` | Script único para cargar todo en Railway o local |
| `ejemplos-datos-prueba/` | Datos ficticios de ejemplo. **No se ejecutan solos**; sirven de modelo de `INSERT` o para una demo rápida (correr `01`, `02`, `03` en ese orden) |

## Base local con pgAdmin (solo la primera vez)

1. Abre `local/01_roles.sql`, cambia las 3 claves y ejecútalo conectado a `postgres`.
2. Ejecuta `local/02_base.sql` (crea la base `totospizza`).
3. Conéctate a la base `totospizza` y ejecuta `local/03_permisos.sql`.
4. Pon esas mismas claves en `backend/.env` (`DB_PASSWORD` y `DB_MIGRATION_PASSWORD`).

## Empezar de cero

**Local:** en pgAdmin borra la base `totospizza`, repite los pasos 2 y 3, y enciende el backend.

**Railway:** *Postgres → Data* → consola SQL:

```sql
drop schema public cascade;
create schema public;
```

Luego en el servicio del backend: *Deployments → ⋮ → Restart*. Flyway vuelve a crear tablas y admin.
