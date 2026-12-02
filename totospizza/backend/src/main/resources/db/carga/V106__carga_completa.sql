-- =====================================================================================
-- TOTO'S PIZZA · CARGA COMPLETA DE DATOS (Railway o local)
--
-- Lo ejecuta Flyway (una sola vez) cuando en Railway existe la variable:
--   SPRING_FLYWAY_LOCATIONS=classpath:db/migration,classpath:db/carga
-- Copia de backend/sql/carga-completa/totospizza_carga_completa.sql (sin begin/commit: Flyway ya usa transacción).
-- Carga: 3 sedes de Ica, carta artesanal (11 pizzas x 3 tamaños, antojitos, bebidas, salsas),
-- 19 promociones, personal por sede, 13 clientes, ~460 pedidos de los últimos 90 días con pagos,
-- entregas, reseñas y finanzas, turnos, pagos a motorizados y pedidos en curso para hoy.
--
-- Clave de todos los usuarios nuevos: Toto1234
-- =====================================================================================


do $$
begin
    if not exists (select 1 from usuarios where rol = 'ADMINISTRADOR') then
        raise exception 'Primero arranca el backend: debe crear las tablas y el administrador.';
    end if;
    if exists (select 1 from productos) or exists (select 1 from sucursales) then
        raise exception 'La base ya tiene productos o sedes: esta carga solo se ejecuta una vez sobre una base nueva.';
    end if;
end $$;

-- ═════════════ 1. Personal base, sede principal y carta ═════════════

insert into usuarios (nombres, apellidos, tipo_documento, numero_documento, fecha_nacimiento, telefono, correo, contrasena_hash, rol, activo) values
    ('Carla',   'Mendoza Ríos',     'DNI', '45871236', '1993-04-12', '956110021', 'pizzero@totospizza.pe',     '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'PIZZERO',     true),
    ('Diego',   'Ramírez Cáceres',  'DNI', '46985213', '1996-08-03', '956110022', 'despachador@totospizza.pe', '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'DESPACHADOR', true),
    ('Mario',   'Huamaní Torres',   'DNI', '47125896', '1998-01-27', '956110023', 'motorizado@totospizza.pe',  '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'MOTORIZADO',  true),
    ('Andrea',  'Quispe Salazar',   'DNI', '72589641', '2000-06-18', '987650010', 'cliente@totospizza.pe',     '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'CLIENTE',     true);

insert into sucursales (nombre, direccion, referencia, distrito, latitud, longitud, telefono, activa, radio_cobertura_km)
values ('Toto''s Pizza Ica Centro', 'Av. Grau 123', 'Frente a la Plaza de Armas', 'Ica', -14.067800, -75.728600, '056123456', true, 3.5);

insert into horarios_sucursal (sucursal_id, dia_semana, hora_inicio, hora_fin, cerrado)
select s.id, d, '12:00', '23:00', false
from sucursales s, unnest(array['MONDAY','TUESDAY','WEDNESDAY','THURSDAY','FRIDAY','SATURDAY','SUNDAY']) as d;

insert into zonas_reparto (sucursal_id, nombre, distancia_desde_km, distancia_hasta_km, costo_envio, activa)
select s.id, z.nombre, z.desde, z.hasta, z.costo, true
from sucursales s,
     (values ('Zona 1', 0.0, 1.5, 3.00), ('Zona 2', 1.5, 3.5, 5.00)) as z(nombre, desde, hasta, costo);

insert into empleados (usuario_id, sucursal_id, estado, hora_inicio, hora_fin, fecha_ingreso, pago_base_turno, bono_por_entrega)
select u.id, s.id,
       case u.rol when 'MOTORIZADO' then 'DISPONIBLE' else 'ACTIVO' end,
       '12:00', '23:00', current_date,
       case u.rol when 'MOTORIZADO' then 0 else 40 end,
       case u.rol when 'MOTORIZADO' then 3 else 0 end
from usuarios u, sucursales s
where u.rol in ('PIZZERO', 'DESPACHADOR', 'MOTORIZADO');

-- Stock Web Exclusivo: 30 masas diarias de la sucursal destinadas solo a compras online.
insert into inventario_ingredientes (ingrediente_id, sucursal_id, canal, stock_actual, stock_minimo, unidad)
select i.id, s.id, 'ONLINE', 30, 5, 'UNIDAD'
from ingredientes i, sucursales s
where i.nombre = 'Masa de pizza';

insert into tamanos_pizza (nombre, diametro_cm, personas_min, personas_max, precio_base, orden) values
    ('Personal', 22, 1, 1, 18.00, 1),
    ('Mediana',  30, 2, 3, 32.00, 2),
    ('Familiar', 40, 4, 5, 48.00, 3);

insert into tipos_masa (nombre, recargo, activa) values
    ('Clásica', 0.00, true),
    ('Delgada', 0.00, true),
    ('Borde de queso', 6.00, true);

insert into ingredientes (nombre, tipo, precio_extra, disponible) values
    ('Mozzarella',       'QUESO', 4.00, true),
    ('Queso parmesano',  'QUESO', 4.00, true),
    ('Salsa de tomate',  'SALSA', 0.00, true),
    ('Salsa BBQ',        'SALSA', 2.00, true),
    ('Pepperoni',        'CARNE', 5.00, true),
    ('Jamón',            'CARNE', 4.00, true),
    ('Tocino',           'CARNE', 5.00, true),
    ('Champiñones',      'OTRO',  3.00, true),
    ('Aceitunas',        'OTRO',  2.00, true);

insert into productos (categoria_id, nombre, slug, descripcion, precio_base, requiere_tamano, disponible, destacado)
select c.id, p.nombre, p.slug, p.descripcion, p.precio, p.tamano, true, p.destacado
from (values
    ('pizzas',  'Pepperoni de la Casa',  'pizza-pepperoni',  'Masa madre de 48 h, pomodoro casero, mozzarella fresca y doble pepperoni crocante.',          32.00, true,  true),
    ('pizzas',  'Hawaiana Tropical',   'pizza-hawaiana',   'Masa madre, pomodoro, mozzarella, jamón ahumado artesanal y piña caramelizada.',        32.00, true,  false),
    ('pizzas',  'Huerta Iqueña','pizza-vegetariana','Masa madre, pomodoro, mozzarella, champiñones salteados, aceitunas de botija y pimientos asados.', 30.00, true, false),
    ('bebidas', 'Gaseosa 1.5 L',    'gaseosa-1-5-l',    'Coca-Cola o Inca Kola de 1.5 litros, bien helada.',                                   9.00, false, false),
    ('salsas',  'Salsa BBQ de la casa',        'salsa-bbq',        'Porción de 60 g de BBQ ahumada preparada en el local.',                                    2.50, false, false)
) as p(categoria, nombre, slug, descripcion, precio, tamano, destacado)
join categorias c on c.slug = p.categoria;

insert into producto_tamanos (producto_id, tamano_id, precio)
select p.id, t.id, round(t.precio_base * case p.slug when 'pizza-vegetariana' then 0.95 else 1 end, 2)
from productos p join tamanos_pizza t on true
where p.requiere_tamano;

insert into producto_etiquetas (producto_id, etiqueta_id)
select p.id, e.id
from (values
    ('pizza-pepperoni',   'contiene-gluten'),   ('pizza-pepperoni',   'contiene-lacteos'), ('pizza-pepperoni', 'picante'),
    ('pizza-hawaiana',    'contiene-gluten'),   ('pizza-hawaiana',    'contiene-lacteos'),
    ('pizza-vegetariana', 'contiene-gluten'),   ('pizza-vegetariana', 'contiene-lacteos'), ('pizza-vegetariana', 'vegetariana'),
    ('gaseosa-1-5-l',     'sin-lacteos'),
    ('salsa-bbq',         'sin-lacteos')
) as x(producto, etiqueta)
join productos p on p.slug = x.producto
join etiquetas e on e.slug = x.etiqueta;


-- ═════════════ 2. Carta artesanal, sedes de Ica y promociones ═════════════
-- =====================================================================================
-- Catálogo completo, combos y las 3 sedes de Ica.
-- Las imágenes son rutas del frontend (frontend/public/images).
-- Coordenadas de las sucursales: aproximadas; se pueden ajustar con Google Maps.
-- =====================================================================================

-- ── Sucursales ───────────────────────────────────────────────────────────────────────
-- La sede inicial pasa a ser la de Calle Lima (conserva empleados, horario, zonas e inventario).
update sucursales
set nombre             = 'Toto''s Pizza Calle Lima',
    direccion          = 'Calle Lima 423',
    referencia         = 'A tres cuadras de la Plaza de Armas',
    distrito           = 'Ica',
    latitud            = -14.066500,
    longitud           = -75.730200,
    telefono           = '970909904',
    imagen_url         = 'images/local-calle-lima-web.jpg',
    radio_cobertura_km = 3.5
where nombre = 'Toto''s Pizza Ica Centro';

insert into sucursales (nombre, direccion, referencia, distrito, latitud, longitud, telefono, imagen_url, activa, radio_cobertura_km) values
    ('Toto''s Pizza Av. San Martín', 'Av. San Martín 1437', 'Cerca a la Av. Ayabaca', 'Ica',
     -14.074500, -75.736000, '956232580', 'images/local-san-martin-web.jpg', true, 3.5),
    ('Toto''s Pizza Huacachina', 'Los Ficus, camino a Huacachina, Sector II Mz. C Lt. 16', 'En la vía a la laguna de Huacachina', 'Ica',
     -14.082200, -75.752000, '956232581', 'images/local-ficus.jpg', true, 3.5);

-- Horario, zonas de reparto e inventario web solo para las sucursales nuevas
insert into horarios_sucursal (sucursal_id, dia_semana, hora_inicio, hora_fin, cerrado)
select s.id, d, '12:00', '23:00', false
from sucursales s, unnest(array['MONDAY','TUESDAY','WEDNESDAY','THURSDAY','FRIDAY','SATURDAY','SUNDAY']) as d
where s.nombre in ('Toto''s Pizza Av. San Martín', 'Toto''s Pizza Huacachina');

insert into zonas_reparto (sucursal_id, nombre, distancia_desde_km, distancia_hasta_km, costo_envio, activa)
select s.id, z.nombre, z.desde, z.hasta, z.costo, true
from sucursales s,
     (values ('Zona 1', 0.0, 1.5, 3.00), ('Zona 2', 1.5, 3.5, 5.00)) as z(nombre, desde, hasta, costo)
where s.nombre in ('Toto''s Pizza Av. San Martín', 'Toto''s Pizza Huacachina');

-- Stock Web Exclusivo: 30 masas diarias por sucursal nueva
insert into inventario_ingredientes (ingrediente_id, sucursal_id, canal, stock_actual, stock_minimo, unidad)
select i.id, s.id, 'ONLINE', 30, 5, 'UNIDAD'
from ingredientes i, sucursales s
where i.nombre = 'Masa de pizza'
  and s.nombre in ('Toto''s Pizza Av. San Martín', 'Toto''s Pizza Huacachina');

-- ── Categoría Antojitos ──────────────────────────────────────────────────────────────
insert into categorias (nombre, slug, orden) values ('Antojitos', 'antojitos', 4);

-- ── Imágenes de los primeros productos ────────────────────────────────────────────────────────────────────────────────────────
update productos set imagen_url = 'images/pepperoni.jpg' where slug = 'pizza-pepperoni';
update productos set imagen_url = 'images/verde.jpg'     where slug = 'pizza-vegetariana';
update productos set imagen_url = 'images/cocacola.jpg'  where slug = 'gaseosa-1-5-l';

-- ── Pizzas de la casa ────────────────────────────────────────────────────────────────
-- precio_base = precio de la mediana; cada tamaño usa el precio base del tamaño por el factor de la pizza.
insert into productos (categoria_id, nombre, slug, descripcion, imagen_url, precio_base, requiere_tamano, disponible, destacado)
select c.id, p.nombre, p.slug, p.descripcion, p.imagen, round(32.00 * p.factor, 2), true, true, p.destacado
from (values
    ('Margherita Verace',   'margherita-verace', 'Salsa San Marzano, fior di latte, albahaca fresca y aceite de oliva.', 'images/margherita.jpg', 1.00, false),
    ('Diavola Picante',     'diavola-picante',   'Salame italiano, mozzarella, ají limo y miel picante.',                'images/diavola.jpg',    1.10, true),
    ('Carnívora TOTO',      'carnivora-toto',    'Salchicha italiana, tocino ahumado, pepperoni y cebolla morada.',       'images/carnivora.jpg',  1.15, true),
    ('La Burrata',          'la-burrata',        'Pomodoro, burrata cremosa, pesto y tomates confitados.',               'images/burrata.jpg',    1.20, true),
    ('Prosciutto e Rúcula', 'prosciutto-rucula', 'Prosciutto, rúcula, parmesano y aceite de oliva.',                     'images/prosciutto.jpg', 1.20, false),
    ('Portobello',          'portobello',        'Hongos portobello, mozzarella, ajo confitado y tomillo fresco.',       'images/portobello.jpg', 1.05, false),
    ('Andina',              'andina',            'Chorizo artesanal, rocoto, cebolla encurtida, choclo y huacatay.',     'images/andina.jpg',     1.10, true),
    ('La Verde',            'la-verde',          'Pesto de albahaca, zucchini, alcachofa, aceitunas y ricotta.',         'images/verde.jpg',      1.05, false)
) as p(nombre, slug, descripcion, imagen, factor, destacado)
join categorias c on c.slug = 'pizzas';

insert into producto_tamanos (producto_id, tamano_id, precio)
select p.id, t.id, round(t.precio_base * p.precio_base / 32.00, 2)
from productos p
join tamanos_pizza t on true
where p.slug in ('margherita-verace', 'diavola-picante', 'carnivora-toto', 'la-burrata',
                 'prosciutto-rucula', 'portobello', 'andina', 'la-verde');

-- ── Antojitos y bebidas ──────────────────────────────────────────────────────────────
insert into productos (categoria_id, nombre, slug, descripcion, imagen_url, precio_base, requiere_tamano, disponible, destacado)
select c.id, p.nombre, p.slug, p.descripcion, p.imagen, p.precio, false, true, false
from (values
    ('antojitos', 'Alitas BBQ',          'alitas-bbq',    '8 alitas bañadas en salsa BBQ de la casa.',              'images/antojo-alitas.png',      22.90),
    ('antojitos', 'Papas fritas',        'papas-fritas',  'Porción para compartir, crocantes y doradas.',           'images/antojo-papas.png',       14.90),
    ('antojitos', 'Nuggets',             'nuggets',       '10 nuggets de pollo con salsa a elección.',              'images/antojo-nuggets.png',     17.90),
    ('antojitos', 'Pan de ajo',          'pan-de-ajo',    '4 rebanadas de pan de la casa con mantequilla de ajo.',  'images/antojo-pan-ajo.png',     13.90),
    ('antojitos', 'Onion rings',         'onion-rings',   '12 aros de cebolla apanados.',                           'images/antojo-onion-rings.png', 15.90),
    ('antojitos', 'Tequeños',            'tequenos',      '6 tequeños de queso con guacamole.',                     'images/antojo-tequenos.png',    16.90),
    ('antojitos', 'Croquetas',           'croquetas',     '6 croquetas de jamón y queso.',                          'images/antojo-croquetas.png',   18.90),
    ('bebidas',   'Coca-Cola 500 ml',    'coca-cola-500', 'Botella personal bien helada.',                          'images/cocacola.jpg',            5.00),
    ('bebidas',   'Inca Kola 500 ml',    'inca-kola-500', 'Botella personal bien helada.',                          'images/InkaK.jpg',               5.00),
    ('bebidas',   'Agua sin gas 625 ml', 'agua-sin-gas',  'Agua de mesa sin gas.',                                  null,                             3.00)
) as p(categoria, nombre, slug, descripcion, imagen, precio)
join categorias c on c.slug = p.categoria;

-- ── Etiquetas (alérgenos y dietas) ───────────────────────────────────────────────────
insert into producto_etiquetas (producto_id, etiqueta_id)
select p.id, e.id
from (values
    ('margherita-verace', 'contiene-gluten'), ('margherita-verace', 'contiene-lacteos'), ('margherita-verace', 'vegetariana'),
    ('diavola-picante',   'contiene-gluten'), ('diavola-picante',   'contiene-lacteos'), ('diavola-picante',   'picante'),
    ('carnivora-toto',    'contiene-gluten'), ('carnivora-toto',    'contiene-lacteos'),
    ('la-burrata',        'contiene-gluten'), ('la-burrata',        'contiene-lacteos'), ('la-burrata', 'contiene-frutos-secos'), ('la-burrata', 'vegetariana'),
    ('prosciutto-rucula', 'contiene-gluten'), ('prosciutto-rucula', 'contiene-lacteos'),
    ('portobello',        'contiene-gluten'), ('portobello',        'contiene-lacteos'), ('portobello', 'vegetariana'),
    ('andina',            'contiene-gluten'), ('andina',            'contiene-lacteos'), ('andina', 'picante'),
    ('la-verde',          'contiene-gluten'), ('la-verde',          'contiene-lacteos'), ('la-verde', 'contiene-frutos-secos'), ('la-verde', 'vegetariana'),
    ('alitas-bbq',        'sin-lacteos'),
    ('papas-fritas',      'sin-lacteos'),     ('papas-fritas',      'vegetariana'),
    ('nuggets',           'contiene-gluten'),
    ('pan-de-ajo',        'contiene-gluten'), ('pan-de-ajo',        'contiene-lacteos'), ('pan-de-ajo', 'vegetariana'),
    ('onion-rings',       'contiene-gluten'), ('onion-rings',       'vegetariana'),
    ('tequenos',          'contiene-gluten'), ('tequenos',          'contiene-lacteos'), ('tequenos', 'vegetariana'),
    ('croquetas',         'contiene-gluten'), ('croquetas',         'contiene-lacteos'),
    ('coca-cola-500',     'sin-lacteos'),     ('inca-kola-500',     'sin-lacteos'),       ('agua-sin-gas', 'sin-lacteos')
) as x(producto, etiqueta)
join productos p on p.slug = x.producto
join etiquetas e on e.slug = x.etiqueta;

-- ── Promociones ──────────────────────────────────────────────────────────────────────
-- Carrusel del inicio: tipo DESCUENTO.
-- "Elige tu Duo": tipo COMBO. Las promociones con la misma etiqueta forman un duo
-- y cada una es una opción para completarlo.
create temporary table promos_carga (
    clave       text primary key,
    titulo      text not null,
    descripcion text,
    tipo        text not null,
    etiqueta    text,
    precio      numeric(10,2) not null,
    costo       numeric(10,2),
    imagen      text,
    color       text not null,
    condiciones text,
    orden       integer not null
);

insert into promos_carga values
    ('familiar',      'La noche sabe mejor en familia', 'Pizza Pepperoni y Carnívora TOTO familiares + pan de ajo + gaseosa de 1.5 L.', 'DESCUENTO', 'Promo familiar', 89.90, 55.00, 'images/hero-promo-familiar.jpg', 'ROJO',   'Hasta agotar el stock web del día.', 1),
    ('cena-dos',      'Pizza + pan de ajo + gaseosa',   'La cena para dos: Pizza Pepperoni mediana, pan de ajo y gaseosa de 1.5 L.',   'DESCUENTO', 'Combo',          44.90, 26.00, 'images/hero-combo.jpg',          'BLANCO', 'Hasta agotar el stock web del día.', 2),
    ('veggie',        'Pizza veggie para compartir',    'La Verde familiar + 2 Inca Kola de 500 ml.',                                   'DESCUENTO', 'Oferta',         49.90, 30.00, 'images/hero-oferta-veggie.jpg',  'VERDE',  'Hasta agotar el stock web del día.', 3),

    ('pp-coca',       'Pack Pepperoni + Coca-Cola',     'Pizza Pepperoni mediana + 1 bebida a tu elección.', 'COMBO', 'Pack Pepperoni & Co', 34.90, 20.00, 'images/cocacola.jpg', 'ROJO', null, 10),
    ('pp-inca',       'Pack Pepperoni + Inca Kola',     'Pizza Pepperoni mediana + 1 bebida a tu elección.', 'COMBO', 'Pack Pepperoni & Co', 34.90, 20.00, 'images/InkaK.jpg',    'ROJO', null, 11),
    ('pp-agua',       'Pack Pepperoni + Agua',          'Pizza Pepperoni mediana + 1 bebida a tu elección.', 'COMBO', 'Pack Pepperoni & Co', 33.90, 19.50, null,                  'ROJO', null, 12),

    ('mp-pan',        'Match Perfecto + Pan de ajo',    'Inca Kola de 500 ml + 1 antojito para compartir.', 'COMBO', 'Match Perfecto', 16.90,  9.00, 'images/antojo-pan-ajo.png',     'BLANCO', null, 20),
    ('mp-tequenos',   'Match Perfecto + Tequeños',      'Inca Kola de 500 ml + 1 antojito para compartir.', 'COMBO', 'Match Perfecto', 19.90, 10.50, 'images/antojo-tequenos.png',    'BLANCO', null, 21),
    ('mp-croquetas',  'Match Perfecto + Croquetas',     'Inca Kola de 500 ml + 1 antojito para compartir.', 'COMBO', 'Match Perfecto', 21.90, 11.50, 'images/antojo-croquetas.png',   'BLANCO', null, 22),
    ('mp-alitas',     'Match Perfecto + Alitas BBQ',    'Inca Kola de 500 ml + 1 antojito para compartir.', 'COMBO', 'Match Perfecto', 24.90, 14.00, 'images/antojo-alitas.png',      'BLANCO', null, 23),
    ('mp-onion',      'Match Perfecto + Onion rings',   'Inca Kola de 500 ml + 1 antojito para compartir.', 'COMBO', 'Match Perfecto', 18.90, 10.00, 'images/antojo-onion-rings.png', 'BLANCO', null, 24),

    ('ac-margherita', 'Antojo Compartido + Margherita', 'Alitas BBQ + papas fritas, más la pizza mediana que elijas.', 'COMBO', 'Antojo Compartido', 59.90, 36.00, 'images/margherita.jpg', 'VERDE', null, 30),
    ('ac-verde',      'Antojo Compartido + La Verde',   'Alitas BBQ + papas fritas, más la pizza mediana que elijas.', 'COMBO', 'Antojo Compartido', 61.90, 37.00, 'images/verde.jpg',      'VERDE', null, 31),
    ('ac-andina',     'Antojo Compartido + Andina',     'Alitas BBQ + papas fritas, más la pizza mediana que elijas.', 'COMBO', 'Antojo Compartido', 62.90, 37.50, 'images/andina.jpg',     'VERDE', null, 32),
    ('ac-portobello', 'Antojo Compartido + Portobello', 'Alitas BBQ + papas fritas, más la pizza mediana que elijas.', 'COMBO', 'Antojo Compartido', 61.90, 37.00, 'images/portobello.jpg', 'VERDE', null, 33),

    ('bf-burrata',    'Banquete Familiar + La Burrata', 'Carnívora TOTO familiar + otra pizza familiar a tu elección.', 'COMBO', 'Banquete Familiar', 99.90, 60.00, 'images/burrata.jpg',    'ROJO', null, 40),
    ('bf-diavola',    'Banquete Familiar + Diavola',    'Carnívora TOTO familiar + otra pizza familiar a tu elección.', 'COMBO', 'Banquete Familiar', 94.90, 57.00, 'images/diavola.jpg',    'ROJO', null, 41),
    ('bf-prosciutto', 'Banquete Familiar + Prosciutto', 'Carnívora TOTO familiar + otra pizza familiar a tu elección.', 'COMBO', 'Banquete Familiar', 99.90, 60.00, 'images/prosciutto.jpg', 'ROJO', null, 42),
    ('bf-andina',     'Banquete Familiar + Andina',     'Carnívora TOTO familiar + otra pizza familiar a tu elección.', 'COMBO', 'Banquete Familiar', 94.90, 57.00, 'images/andina.jpg',     'ROJO', null, 43);

insert into promociones (titulo, descripcion, tipo, etiqueta, precio_promocional, costo_estimado, imagen_url, color_fondo,
                         condiciones, vigente_desde, vigente_hasta, activa, orden)
select titulo, descripcion, tipo, etiqueta, precio, costo, imagen, color,
       condiciones, now() - interval '1 day', now() + interval '1 year', true, orden
from promos_carga;

-- Productos de cada promoción (tamaño solo en las pizzas)
insert into promocion_items (promocion_id, producto_id, tamano_id, cantidad)
select pr.id, p.id, t.id, x.cantidad
from (values
    ('familiar', 'pizza-pepperoni', 'Familiar', 1), ('familiar', 'carnivora-toto', 'Familiar', 1),
    ('familiar', 'pan-de-ajo',      null,       1), ('familiar', 'gaseosa-1-5-l',  null,       1),
    ('cena-dos', 'pizza-pepperoni', 'Mediana',  1), ('cena-dos', 'pan-de-ajo',     null,       1), ('cena-dos', 'gaseosa-1-5-l', null, 1),
    ('veggie',   'la-verde',        'Familiar', 1), ('veggie',   'inca-kola-500',  null,       2),

    ('pp-coca', 'pizza-pepperoni', 'Mediana', 1), ('pp-coca', 'coca-cola-500', null, 1),
    ('pp-inca', 'pizza-pepperoni', 'Mediana', 1), ('pp-inca', 'inca-kola-500', null, 1),
    ('pp-agua', 'pizza-pepperoni', 'Mediana', 1), ('pp-agua', 'agua-sin-gas',  null, 1),

    ('mp-pan',       'inca-kola-500', null, 1), ('mp-pan',       'pan-de-ajo',  null, 1),
    ('mp-tequenos',  'inca-kola-500', null, 1), ('mp-tequenos',  'tequenos',    null, 1),
    ('mp-croquetas', 'inca-kola-500', null, 1), ('mp-croquetas', 'croquetas',   null, 1),
    ('mp-alitas',    'inca-kola-500', null, 1), ('mp-alitas',    'alitas-bbq',  null, 1),
    ('mp-onion',     'inca-kola-500', null, 1), ('mp-onion',     'onion-rings', null, 1),

    ('ac-margherita', 'alitas-bbq', null, 1), ('ac-margherita', 'papas-fritas', null, 1), ('ac-margherita', 'margherita-verace', 'Mediana', 1),
    ('ac-verde',      'alitas-bbq', null, 1), ('ac-verde',      'papas-fritas', null, 1), ('ac-verde',      'la-verde',          'Mediana', 1),
    ('ac-andina',     'alitas-bbq', null, 1), ('ac-andina',     'papas-fritas', null, 1), ('ac-andina',     'andina',            'Mediana', 1),
    ('ac-portobello', 'alitas-bbq', null, 1), ('ac-portobello', 'papas-fritas', null, 1), ('ac-portobello', 'portobello',        'Mediana', 1),

    ('bf-burrata',    'carnivora-toto', 'Familiar', 1), ('bf-burrata',    'la-burrata',        'Familiar', 1),
    ('bf-diavola',    'carnivora-toto', 'Familiar', 1), ('bf-diavola',    'diavola-picante',   'Familiar', 1),
    ('bf-prosciutto', 'carnivora-toto', 'Familiar', 1), ('bf-prosciutto', 'prosciutto-rucula', 'Familiar', 1),
    ('bf-andina',     'carnivora-toto', 'Familiar', 1), ('bf-andina',     'andina',            'Familiar', 1)
) as x(promo, producto, tamano, cantidad)
join promos_carga d on d.clave = x.promo
join promociones pr on pr.titulo = d.titulo
join productos p on p.slug = x.producto
left join tamanos_pizza t on t.nombre = x.tamano;

-- Precio anterior = lo que costarían los productos comprados por separado
update promociones pr
set precio_anterior = suelto.total
from (
    select pi.promocion_id,
           sum(pi.cantidad * coalesce(pt.precio, p.precio_base)) as total
    from promocion_items pi
    join productos p on p.id = pi.producto_id
    left join producto_tamanos pt on pt.producto_id = pi.producto_id and pt.tamano_id = pi.tamano_id
    group by pi.promocion_id
) as suelto
where pr.id = suelto.promocion_id
  and pr.titulo in (select titulo from promos_carga);

drop table promos_carga;


-- ═════════════ 3. Operación: pedidos, pagos, entregas, reseñas, finanzas ═════════════
-- =====================================================================================
-- Datos de operación para probar TODOS los flujos (local y nube).
-- Requiere las secciones 1 y 2 de este script.
--
-- Crea: personal por sede, clientes con direcciones, ingredientes por pizza, inventario
-- (con stock crítico), ~90 días de pedidos con pagos, entregas, historial, reseñas y
-- movimientos financieros, turnos, liquidaciones de motorizados, pedidos activos de HOY
-- para cocina/mostrador/reparto, notificaciones, un carrito activo y una pizza personalizada.
--
-- Contraseña de todos los usuarios: Toto1234  (cámbiala en la nube después de probar).
-- Las fechas son relativas al momento en que corre la migración (hora de Lima).
-- =====================================================================================

-- ── Perfil del negocio ───────────────────────────────────────────────────────────────
update perfil_negocio
set razon_social      = 'Toto''s Pizza S.A.C.',
    ruc               = '20612345678',
    correo_contacto   = 'contacto@totospizza.pe',
    telefono_contacto = '970909904',
    direccion_fiscal  = 'Calle Lima 423, Ica',
    instagram_url     = 'https://www.instagram.com/totospizza',
    facebook_url      = 'https://www.facebook.com/totospizza',
    whatsapp          = '51970909904';

-- ── Personal y clientes (clave Toto1234) ─────────────────────────────────────────────
insert into usuarios (nombres, apellidos, tipo_documento, numero_documento, fecha_nacimiento, telefono, correo, contrasena_hash, rol, activo) values
    ('Rosa',      'Quispe Huamán',   'DNI', '41258963', '1992-03-14', '956111201', 'pizzero.sanmartin@totospizza.pe',    '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'PIZZERO',     true),
    ('Ana',       'Torres Pecho',    'DNI', '45789632', '1995-07-22', '956111202', 'pizzero.huacachina@totospizza.pe',   '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'PIZZERO',     true),
    ('Luis',      'Cabrera Soto',    'DNI', '46321578', '1998-11-02', '956111203', 'despacho.sanmartin@totospizza.pe',   '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'DESPACHADOR', true),
    ('Pedro',     'Ramos Uchuya',    'DNI', '47852136', '1997-01-30', '956111204', 'despacho.huacachina@totospizza.pe',  '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'DESPACHADOR', true),
    ('Jorge',     'Hernández Lévano','DNI', '44125896', '1994-05-18', '956111205', 'moto.sanmartin@totospizza.pe',       '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'MOTORIZADO',  true),
    ('Kevin',     'Mendoza Aquije',  'DNI', '48965321', '2000-09-09', '956111206', 'moto.huacachina@totospizza.pe',      '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'MOTORIZADO',  true),
    ('Renzo',     'Pachas Cordero',  'DNI', '49632587', '1999-12-12', '956111207', 'moto2.callelima@totospizza.pe',      '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'MOTORIZADO',  true),

    ('Lucía',     'Mendoza Ramos',   'DNI', '72145896', '1999-02-11', '987654301', 'lucia.mendoza@example.com',  '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'CLIENTE', true),
    ('Carlos',    'Huamán Flores',   'DNI', '70325814', '1988-06-25', '987654302', 'carlos.huaman@example.com',  '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'CLIENTE', true),
    ('Valeria',   'Pérez Castillo',  'DNI', '74589632', '2001-10-03', '987654303', 'valeria.perez@example.com',  '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'CLIENTE', true),
    ('José',      'García Aquije',   'DNI', '71236985', '1993-04-17', '987654304', 'jose.garcia@example.com',    '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'CLIENTE', true),
    ('Camila',    'Rojas Benavides', 'DNI', '73698521', '2000-08-29', '987654305', 'camila.rojas@example.com',   '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'CLIENTE', true),
    ('Diego',     'Vásquez Tueros',  'DNI', '70145236', '1990-12-01', '987654306', 'diego.vasquez@example.com',  '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'CLIENTE', true),
    ('Fernanda',  'Salazar Muñante', 'DNI', '75896321', '2002-01-15', '987654307', 'fernanda.salazar@example.com','$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'CLIENTE', true),
    ('Miguel',    'Ccahua Yañez',    'DNI', '72589634', '1985-09-07', '987654308', 'miguel.ccahua@example.com',  '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'CLIENTE', true),
    ('Andrea',    'Loayza Hernández','CE',  '001258963', '1996-03-21', '987654309', 'andrea.loayza@example.com', '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'CLIENTE', true),
    ('Sebastián', 'Uribe Calderón',  'DNI', '71478523', '1998-07-08', '987654310', 'sebastian.uribe@example.com','$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'CLIENTE', true),
    ('Gabriela',  'Martínez Oré',    'DNI', '74123698', '1994-11-30', '987654311', 'gabriela.martinez@example.com','$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'CLIENTE', true),
    ('Ricardo',   'Peña Arteaga',    'DNI', '70896325', '1982-02-14', '987654312', 'ricardo.pena@example.com',   '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'CLIENTE', false);

-- Personal nuevo asignado a su sede (Renzo es el 2.º motorizado de Calle Lima)
insert into empleados (usuario_id, sucursal_id, estado, hora_inicio, hora_fin, fecha_ingreso, pago_base_turno, bono_por_entrega)
select u.id, s.id,
       case u.rol when 'MOTORIZADO' then 'DISPONIBLE' else 'ACTIVO' end,
       '12:00', '23:00', current_date - 120,
       case u.rol when 'MOTORIZADO' then 0 else 40 end,
       case u.rol when 'MOTORIZADO' then 3 else 0 end
from usuarios u
join sucursales s on s.nombre = case
        when u.correo like '%sanmartin%'  then 'Toto''s Pizza Av. San Martín'
        when u.correo like '%huacachina%' then 'Toto''s Pizza Huacachina'
        else 'Toto''s Pizza Calle Lima' end
where u.correo in ('pizzero.sanmartin@totospizza.pe', 'pizzero.huacachina@totospizza.pe',
                   'despacho.sanmartin@totospizza.pe', 'despacho.huacachina@totospizza.pe',
                   'moto.sanmartin@totospizza.pe', 'moto.huacachina@totospizza.pe',
                   'moto2.callelima@totospizza.pe');

update empleados set fecha_ingreso = current_date - 180 where fecha_ingreso = current_date;

-- ── Direcciones de clientes (Ica, dentro de la cobertura) ───────────────────────────
insert into direcciones_cliente (usuario_id, etiqueta, direccion, referencia, distrito, latitud, longitud, favorita)
select u.id, d.etiqueta, d.direccion, d.referencia, 'Ica', d.lat, d.lng, d.favorita
from (values
    ('cliente@totospizza.pe',          'Casa',     'Av. Municipalidad 245',        'Frente al parque Luren',          -14.068900, -75.727300, true),
    ('cliente@totospizza.pe',          'Trabajo',  'Calle Libertad 180',           'Segundo piso, oficina 4',         -14.064700, -75.729800, false),
    ('lucia.mendoza@example.com',      'Casa',     'Jr. Huánuco 312',              'Puerta verde',                    -14.069800, -75.731500, true),
    ('carlos.huaman@example.com',      'Casa',     'Av. Los Maestros 820',         'Al costado de la bodega Rosita',  -14.078300, -75.740200, true),
    ('valeria.perez@example.com',      'Depa',     'Urb. San Isidro Mz. B Lt. 7',  'Edificio azul, dpto. 302',        -14.061200, -75.722800, true),
    ('jose.garcia@example.com',        'Casa',     'Calle Callao 455',             'Cerca al mercado Arenales',       -14.066100, -75.733900, true),
    ('camila.rojas@example.com',       'Casa',     'Av. Cutervo 1020',             'Portón negro',                    -14.073500, -75.725100, true),
    ('diego.vasquez@example.com',      'Oficina',  'Av. Grau 560',                 'Banco de la esquina',             -14.067200, -75.726400, true),
    ('fernanda.salazar@example.com',   'Casa',     'Res. Santa María Mz. D Lt. 12','Frente a la losa deportiva',      -14.080100, -75.745600, true),
    ('miguel.ccahua@example.com',      'Casa',     'Calle Ayacucho 233',           'Casa de dos pisos',               -14.065400, -75.731000, true),
    ('andrea.loayza@example.com',      'Hostal',   'Balneario de Huacachina s/n',  'Hostal frente a la laguna',       -14.087000, -75.763000, true),
    ('sebastian.uribe@example.com',    'Casa',     'Urb. Los Viñedos Mz. A Lt. 3', 'Última casa de la cuadra',        -14.083900, -75.749900, true),
    ('gabriela.martinez@example.com',  'Casa',     'Av. Ayabaca 742',              'Al lado de la farmacia',          -14.076000, -75.735800, true)
) as d(correo, etiqueta, direccion, referencia, lat, lng, favorita)
join usuarios u on u.correo = d.correo;

-- ── Ingredientes de cada pizza (catálogo administrable) ───────────────────────
insert into ingredientes (nombre, tipo, precio_extra, disponible) values
    ('Salame italiano',     'CARNE', 5.00, true),
    ('Salchicha italiana',  'CARNE', 5.00, true),
    ('Prosciutto',          'CARNE', 6.00, true),
    ('Chorizo artesanal',   'CARNE', 5.00, true),
    ('Burrata',             'QUESO', 7.00, true),
    ('Ricotta',             'QUESO', 4.00, true),
    ('Pesto de albahaca',   'SALSA', 2.50, true),
    ('Piña',                'OTRO',  2.00, true),
    ('Rúcula',              'OTRO',  2.00, true),
    ('Cebolla morada',      'OTRO',  1.50, true),
    ('Rocoto',              'OTRO',  1.50, true),
    ('Choclo',              'OTRO',  1.50, true),
    ('Hongos portobello',   'OTRO',  4.00, true),
    ('Albahaca fresca',     'OTRO',  1.00, true),
    ('Zucchini',            'OTRO',  2.00, true),
    ('Alcachofa',           'OTRO',  3.00, false);

insert into producto_ingredientes (producto_id, ingrediente_id)
select p.id, i.id
from (values
    ('pizza-pepperoni',   'Salsa de tomate'), ('pizza-pepperoni',   'Mozzarella'),      ('pizza-pepperoni',   'Pepperoni'),
    ('pizza-hawaiana',    'Salsa de tomate'), ('pizza-hawaiana',    'Mozzarella'),      ('pizza-hawaiana',    'Jamón'),            ('pizza-hawaiana', 'Piña'),
    ('pizza-vegetariana', 'Salsa de tomate'), ('pizza-vegetariana', 'Mozzarella'),      ('pizza-vegetariana', 'Champiñones'),      ('pizza-vegetariana', 'Aceitunas'),
    ('margherita-verace', 'Salsa de tomate'), ('margherita-verace', 'Mozzarella'),      ('margherita-verace', 'Albahaca fresca'),
    ('diavola-picante',   'Salsa de tomate'), ('diavola-picante',   'Mozzarella'),      ('diavola-picante',   'Salame italiano'),  ('diavola-picante', 'Rocoto'),
    ('carnivora-toto',    'Salsa de tomate'), ('carnivora-toto',    'Mozzarella'),      ('carnivora-toto',    'Salchicha italiana'),('carnivora-toto', 'Tocino'), ('carnivora-toto', 'Pepperoni'), ('carnivora-toto', 'Cebolla morada'),
    ('la-burrata',        'Salsa de tomate'), ('la-burrata',        'Burrata'),         ('la-burrata',        'Pesto de albahaca'),
    ('prosciutto-rucula', 'Salsa de tomate'), ('prosciutto-rucula', 'Mozzarella'),      ('prosciutto-rucula', 'Prosciutto'),       ('prosciutto-rucula', 'Rúcula'), ('prosciutto-rucula', 'Queso parmesano'),
    ('portobello',        'Mozzarella'),      ('portobello',        'Hongos portobello'),
    ('andina',            'Salsa de tomate'), ('andina',            'Mozzarella'),      ('andina',            'Chorizo artesanal'), ('andina', 'Rocoto'), ('andina', 'Choclo'), ('andina', 'Cebolla morada'),
    ('la-verde',          'Pesto de albahaca'),('la-verde',         'Zucchini'),        ('la-verde',          'Alcachofa'),        ('la-verde', 'Aceitunas'), ('la-verde', 'Ricotta')
) as x(producto, ingrediente)
join productos p on p.slug = x.producto
join ingredientes i on i.nombre = x.ingrediente;

-- ── Inventario por sede (físico y web) ───────────────────────────────────────────────
-- Stock físico: insumos del local. Algunos quedan bajo el mínimo para ver "stock crítico".
insert into inventario_ingredientes (ingrediente_id, sucursal_id, canal, stock_actual, stock_minimo, unidad)
select i.id, s.id, 'FISICO',
       case when (i.id + s.id) % 9 = 0 then 0.800 else round((4 + ((i.id * 7 + s.id * 3) % 12))::numeric, 3) end,
       2.000,
       'KILOGRAMO'
from ingredientes i cross join sucursales s
where i.nombre <> 'Masa de pizza';

insert into inventario_ingredientes (ingrediente_id, sucursal_id, canal, stock_actual, stock_minimo, unidad)
select i.id, s.id, 'FISICO', 60, 20, 'UNIDAD'
from ingredientes i cross join sucursales s
where i.nombre = 'Masa de pizza';

-- La masa web de Huacachina queda casi agotada para probar la alerta y el bloqueo de compra.
update inventario_ingredientes ii
set stock_actual = 4
from ingredientes i, sucursales s
where ii.ingrediente_id = i.id and ii.sucursal_id = s.id
  and i.nombre = 'Masa de pizza' and ii.canal = 'ONLINE' and s.nombre = 'Toto''s Pizza Huacachina';

insert into movimientos_inventario (inventario_id, tipo, cantidad, motivo, registrado_por_id, creado_en, actualizado_en)
select ii.id, 'ENTRADA', ii.stock_actual + 5, 'Compra semanal a proveedor',
       (select id from usuarios where correo = 'admin@totospizza.pe'),
       now() - interval '6 days', now() - interval '6 days'
from inventario_ingredientes ii;

insert into movimientos_inventario (inventario_id, tipo, cantidad, motivo, registrado_por_id, creado_en, actualizado_en)
select ii.id, 'MERMA', 1.000, 'Insumo vencido',
       (select id from usuarios where correo = 'admin@totospizza.pe'),
       now() - interval '2 days', now() - interval '2 days'
from inventario_ingredientes ii
join ingredientes i on i.id = ii.ingrediente_id
where ii.canal = 'FISICO' and i.nombre in ('Rúcula', 'Albahaca fresca');

-- ── Pizza personalizada guardada por la clienta principal ────────────────────────────────
insert into pizzas_personalizadas (usuario_id, nombre, tamano_id, tipo_masa_id, precio_total)
select u.id, 'Mi pizza de los viernes', t.id, m.id, 48.00 + 6.00 + 5.00 + 4.00 + 3.00
from usuarios u, tamanos_pizza t, tipos_masa m
where u.correo = 'cliente@totospizza.pe' and t.nombre = 'Familiar' and m.nombre = 'Borde de queso';

insert into pizza_personalizada_ingredientes (pizza_id, ingrediente_id, paso, precio_aplicado)
select pp.id, i.id, x.paso, x.precio
from pizzas_personalizadas pp
join (values ('Mozzarella', 'QUESO', 0.00), ('Salsa de tomate', 'SALSA', 0.00),
             ('Pepperoni', 'INGREDIENTES', 5.00), ('Jamón', 'INGREDIENTES', 4.00), ('Champiñones', 'INGREDIENTES', 3.00)
     ) as x(ingrediente, paso, precio) on true
join ingredientes i on i.nombre = x.ingrediente
where pp.nombre = 'Mi pizza de los viernes';

-- ── Pedidos históricos (90 días) + pedidos activos de hoy ───────────────────────────
-- Todo se genera con una semilla fija: siempre produce los mismos datos.
do $$
declare
    v_admin        bigint := (select id from usuarios where correo = 'admin@totospizza.pe');
    v_clientes     bigint[] := array(select id from usuarios where rol = 'CLIENTE' and activo order by id);
    v_sucursales   bigint[] := array(select id from sucursales where activa order by id);
    v_hoy          date := (now() at time zone 'America/Lima')::date;
    v_total_hist   integer := 450;
    v_activos      text[] := array['CONFIRMADO', 'EN_PREPARACION', 'EN_HORNO', 'LISTO', 'LISTO', 'EN_CAMINO', 'EN_HORNO', 'CONFIRMADO'];
    v_metodos      text[] := array['TARJETA', 'TARJETA', 'YAPE', 'YAPE', 'YAPE', 'PLIN', 'CMR'];
    v_comentarios  text[] := array[
        'Llegó caliente y antes de lo esperado. ¡La Carnívora es top!',
        'Muy buena masa, crocante por fuera y suave por dentro.',
        'El motorizado muy amable. Volveré a pedir.',
        'La Andina tiene un sabor único, me encantó el huacatay.',
        'Buena relación precio-calidad, el combo familiar rinde bastante.',
        'Demoró un poco más de lo indicado, pero estaba rica.',
        'Las alitas BBQ son lo mejor del menú.',
        'Me gustó poder ver los alérgenos antes de pedir.',
        'La pizza llegó algo fría, el sabor bien.',
        'Excelente atención en el local de Calle Lima.'];
    i              integer;
    k              integer;
    v_items        integer;
    v_pedido       bigint;
    v_cliente      bigint;
    v_sucursal     bigint;
    v_dir          record;
    v_suc          record;
    v_op           record;
    v_cant         integer;
    v_subtotal     numeric(10,2);
    v_delivery     numeric(10,2);
    v_total        numeric(10,2);
    v_tipo         text;
    v_estado       text;
    v_metodo       text;
    v_creado       timestamptz;
    v_dist         numeric(5,2);
    v_moto         bigint;
    v_pago         bigint;
    v_num          integer := 1000;
    v_es_hoy       boolean;
    v_cancelado    boolean;
begin
    perform setseed(0.2026);

    create temporary table tmp_opciones on commit drop as
    select p.id as producto_id, p.nombre || ' ' || t.nombre as nombre,
           'Pizza ' || lower(t.nombre) || ' · ' || t.diametro_cm || ' cm' as descripcion,
           pt.precio, case t.nombre when 'Familiar' then 5 when 'Mediana' then 6 else 2 end as peso,
           c.slug as categoria
    from productos p
    join categorias c on c.id = p.categoria_id
    join producto_tamanos pt on pt.producto_id = p.id
    join tamanos_pizza t on t.id = pt.tamano_id
    where p.requiere_tamano
    union all
    select p.id, p.nombre, p.descripcion, p.precio_base,
           case c.slug when 'bebidas' then 4 when 'antojitos' then 3 else 1 end, c.slug
    from productos p
    join categorias c on c.id = p.categoria_id
    where not p.requiere_tamano;

    for i in 1 .. v_total_hist + array_length(v_activos, 1) loop
        v_es_hoy   := i > v_total_hist;
        v_num      := v_num + 1;
        v_cliente  := v_clientes[1 + floor(random() * array_length(v_clientes, 1))::int];
        v_sucursal := v_sucursales[1 + floor(random() * array_length(v_sucursales, 1))::int];
        select * into v_suc from sucursales where id = v_sucursal;

        -- Fecha: más pedidos los fines de semana; los activos son de hace minutos.
        if v_es_hoy then
            v_creado := now() - make_interval(mins => 5 + (array_length(v_activos, 1) - (i - v_total_hist)) * 6);
        else
            v_creado := ((v_hoy - (1 + floor(random() * 90))::int) + time '12:00'
                         + make_interval(mins => floor(random() * 650)::int)) at time zone 'America/Lima';
        end if;

        v_tipo := case when random() < 0.7 then 'DELIVERY' else 'RECOJO' end;
        if v_es_hoy then
            v_estado := v_activos[i - v_total_hist];
            if v_estado = 'EN_CAMINO' then v_tipo := 'DELIVERY'; end if;
        else
            v_estado := case
                when random() < 0.07 then 'CANCELADO'
                when v_tipo = 'RECOJO' and random() < 0.08 then 'NO_RECOGIDO'
                else 'ENTREGADO' end;
        end if;
        v_cancelado := v_estado = 'CANCELADO';

        select * into v_dir from direcciones_cliente where usuario_id = v_cliente order by favorita desc, id limit 1;
        if v_tipo = 'DELIVERY' and v_dir is null then
            v_tipo := 'RECOJO';
        end if;
        v_dist := case when v_tipo = 'DELIVERY' then round((0.6 + random() * 2.8)::numeric, 2) end;

        insert into pedidos (numero, cliente_id, sucursal_id, tipo_entrega, estado,
                             entrega_direccion, entrega_referencia, entrega_distrito, entrega_latitud, entrega_longitud,
                             instrucciones, subtotal, costo_delivery, descuento, total, minutos_estimados,
                             creado_en, actualizado_en)
        values ('PZ-' || v_num, v_cliente, v_sucursal, v_tipo, v_estado,
                case when v_tipo = 'DELIVERY' then v_dir.direccion end,
                case when v_tipo = 'DELIVERY' then v_dir.referencia end,
                case when v_tipo = 'DELIVERY' then v_dir.distrito end,
                case when v_tipo = 'DELIVERY' then v_dir.latitud end,
                case when v_tipo = 'DELIVERY' then v_dir.longitud end,
                case when random() < 0.2 then 'Tocar el timbre, por favor' end,
                0, 0, 0, 0,
                25 + coalesce(ceil(v_dist * 4)::int, 0),
                v_creado, v_creado)
        returning id into v_pedido;

        -- Detalle: 1 a 4 líneas, a veces una promoción.
        v_subtotal := 0;
        v_items := 1 + floor(random() * 3)::int + case when random() < 0.25 then 1 else 0 end;
        for k in 1 .. v_items loop
            if k = 1 and random() < 0.18 then
                select pr.id as producto_id, pr.titulo as nombre, pr.descripcion, pr.precio_promocional as precio, 'promo' as categoria
                into v_op
                from promociones pr where pr.activa order by random() limit 1;
                v_cant := 1;
                insert into detalles_pedido (pedido_id, promocion_id, nombre, descripcion, cantidad, precio_unitario, subtotal, creado_en, actualizado_en)
                values (v_pedido, v_op.producto_id, v_op.nombre, left(v_op.descripcion, 255), v_cant, v_op.precio, v_cant * v_op.precio, v_creado, v_creado);
            else
                select * into v_op from tmp_opciones
                where (k = 1 and categoria = 'pizzas') or k > 1
                order by -ln(random()) / peso limit 1;
                v_cant := case when v_op.categoria = 'bebidas' then 1 + floor(random() * 2)::int else 1 end;
                insert into detalles_pedido (pedido_id, producto_id, nombre, descripcion, cantidad, precio_unitario, subtotal,
                                             notas, creado_en, actualizado_en)
                values (v_pedido, v_op.producto_id, v_op.nombre, left(v_op.descripcion, 255), v_cant, v_op.precio, v_cant * v_op.precio,
                        case when v_op.categoria = 'pizzas' and random() < 0.15 then 'Sin aceitunas' end, v_creado, v_creado);
            end if;
            v_subtotal := v_subtotal + v_cant * v_op.precio;
        end loop;

        -- Adicional en algunas pizzas
        if random() < 0.2 then
            insert into detalle_pedido_adicionales (detalle_pedido_id, ingrediente_id, nombre, cantidad, precio_unitario, creado_en, actualizado_en)
            select d.id, i2.id, 'Extra ' || lower(i2.nombre), 1, i2.precio_extra, v_creado, v_creado
            from detalles_pedido d, ingredientes i2
            where d.pedido_id = v_pedido and d.producto_id is not null and i2.nombre = 'Mozzarella'
            order by d.id limit 1;
            if found then
                v_subtotal := v_subtotal + 4.00;
                update detalles_pedido d set subtotal = d.subtotal + 4.00
                where d.id = (select min(id) from detalles_pedido where pedido_id = v_pedido and producto_id is not null);
            end if;
        end if;

        v_delivery := case
            when v_tipo = 'RECOJO' or v_subtotal >= 49 then 0
            when v_dist <= 1.5 then 3.00
            else 5.00 end;
        v_total := v_subtotal + v_delivery;

        update pedidos set
            subtotal = v_subtotal, costo_delivery = v_delivery, total = v_total,
            confirmado_en = case when v_estado <> 'PENDIENTE_PAGO' then v_creado + interval '1 minute' end,
            listo_en = case when v_estado in ('LISTO', 'EN_CAMINO', 'ENTREGADO', 'NO_RECOGIDO') then v_creado + interval '24 minutes' end,
            entregado_en = case when v_estado = 'ENTREGADO' then v_creado + make_interval(mins => 30 + coalesce(ceil(v_dist * 4)::int, 5)) end,
            cancelado_en = case when v_cancelado then v_creado + interval '8 minutes' end,
            motivo_cancelacion = case when v_cancelado then
                (array['El cliente canceló antes de la preparación', 'Dirección fuera de cobertura', 'Sin stock web de masas'])[1 + floor(random() * 3)::int] end,
            vencimiento_recojo = case when v_tipo = 'RECOJO' and v_estado in ('LISTO', 'ENTREGADO', 'NO_RECOGIDO') then v_creado + interval '114 minutes' end,
            garantia_aplicada = (v_estado = 'ENTREGADO' and v_tipo = 'DELIVERY' and random() < 0.04),
            actualizado_en = v_creado + interval '40 minutes'
        where id = v_pedido;

        -- Historial de estados (camino real del pedido)
        insert into pedido_estados_historial (pedido_id, estado, cambiado_por_id, comentario, creado_en, actualizado_en)
        select v_pedido, e.estado, null, e.comentario, v_creado + make_interval(mins => e.minuto), v_creado + make_interval(mins => e.minuto)
        from (values (1, 'PENDIENTE_PAGO', 0, 'Pedido creado'),
                     (2, 'CONFIRMADO', 1, 'Pago aprobado'),
                     (3, 'EN_PREPARACION', 4, null),
                     (4, 'EN_HORNO', 12, null),
                     (5, 'LISTO', 24, null),
                     (6, 'EN_CAMINO', 26, null),
                     (7, 'ENTREGADO', 40, null)) as e(orden, estado, minuto, comentario)
        where (v_cancelado and e.orden <= 2)
           or (not v_cancelado and e.orden <= case v_estado
                    when 'CONFIRMADO' then 2 when 'EN_PREPARACION' then 3 when 'EN_HORNO' then 4
                    when 'LISTO' then 5 when 'NO_RECOGIDO' then 5 when 'EN_CAMINO' then 6 else 7 end
               and not (v_tipo = 'RECOJO' and e.estado = 'EN_CAMINO'));
        if v_cancelado or v_estado = 'NO_RECOGIDO' then
            insert into pedido_estados_historial (pedido_id, estado, cambiado_por_id, comentario, creado_en, actualizado_en)
            values (v_pedido, v_estado, case when v_cancelado then v_admin end,
                    case when v_cancelado then 'Cancelado y reembolsado' else 'El cliente no recogió a tiempo' end,
                    v_creado + interval '2 hours', v_creado + interval '2 hours');
        end if;

        -- Pago aprobado (todos los pedidos pasaron por la pasarela)
        v_metodo := v_metodos[1 + floor(random() * array_length(v_metodos, 1))::int];
        insert into pagos (pedido_id, metodo, estado, monto, referencia_intento, referencia_externa,
                           ultimos_digitos, marca_tarjeta, pagado_en, reembolsado_en, monto_reembolsado, motivo_reembolso,
                           creado_en, actualizado_en)
        values (v_pedido, v_metodo,
                case when v_cancelado then 'REEMBOLSADO' else 'APROBADO' end,
                v_total,
                'PZ-' || v_num || '-' || upper(substr(md5(v_pedido::text || 'toto'), 1, 12)),
                'SIM-' || upper(substr(md5(v_pedido::text), 1, 10)),
                case when v_metodo in ('TARJETA', 'CMR') then lpad((1000 + floor(random() * 8999))::int::text, 4, '0') end,
                case v_metodo when 'TARJETA' then (array['VISA', 'MASTERCARD'])[1 + floor(random() * 2)::int] when 'CMR' then 'CMR' end,
                v_creado + interval '1 minute',
                case when v_cancelado then v_creado + interval '10 minutes' end,
                case when v_cancelado then v_total end,
                case when v_cancelado then 'Pedido cancelado' end,
                v_creado, v_creado + interval '1 minute')
        returning id into v_pago;

        insert into movimientos_financieros (sucursal_id, tipo, concepto, monto, pedido_id, pago_id, ocurrido_en, creado_en, actualizado_en)
        values (v_sucursal, 'INGRESO', 'Venta online PZ-' || v_num, v_total, v_pedido, v_pago,
                v_creado + interval '1 minute', v_creado, v_creado);
        if v_cancelado then
            insert into movimientos_financieros (sucursal_id, tipo, concepto, monto, pedido_id, pago_id, registrado_por_id, ocurrido_en, creado_en, actualizado_en)
            values (v_sucursal, 'EGRESO', 'Reembolso PZ-' || v_num, v_total, v_pedido, v_pago, v_admin,
                    v_creado + interval '10 minutes', v_creado, v_creado);
        end if;

        -- Entrega a domicilio
        if v_tipo = 'DELIVERY' and not v_cancelado then
            select e.id into v_moto
            from empleados e join usuarios u on u.id = e.usuario_id
            where e.sucursal_id = v_sucursal and u.rol = 'MOTORIZADO'
            order by random() limit 1;

            insert into entregas (pedido_id, motorizado_id, estado, codigo_pin, intentos_fallidos,
                                  asignada_en, recogida_en, entregada_en, distancia_km, creado_en, actualizado_en)
            values (v_pedido,
                    case when v_estado in ('EN_CAMINO', 'ENTREGADO') then v_moto end,
                    case v_estado when 'ENTREGADO' then 'ENTREGADA' when 'EN_CAMINO' then 'EN_CAMINO' else 'SIN_ASIGNAR' end,
                    case when v_estado = 'EN_CAMINO' then '1234' else lpad(floor(random() * 10000)::int::text, 4, '0') end,
                    0,
                    case when v_estado in ('EN_CAMINO', 'ENTREGADO') then v_creado + interval '25 minutes' end,
                    case when v_estado in ('EN_CAMINO', 'ENTREGADO') then v_creado + interval '26 minutes' end,
                    case when v_estado = 'ENTREGADO' then v_creado + make_interval(mins => 30 + ceil(v_dist * 4)::int) end,
                    v_dist, v_creado, v_creado);
        end if;

        -- Reseña en ~55 % de los entregados
        if v_estado = 'ENTREGADO' and random() < 0.55 then
            insert into resenas (usuario_id, pedido_id, calificacion, comentario, destacada, visible, creado_en, actualizado_en)
            values (v_cliente, v_pedido,
                    case when random() < 0.6 then 5 when random() < 0.7 then 4 else 3 end,
                    case when random() < 0.75 then v_comentarios[1 + floor(random() * array_length(v_comentarios, 1))::int] end,
                    false, true, v_creado + interval '2 hours', v_creado + interval '2 hours');
        end if;
    end loop;

    -- Pedido de hoy pendiente de pago: lo cancela el job de expiración (el sistema lo cancela solo a los 15 min)
    insert into pedidos (numero, cliente_id, sucursal_id, tipo_entrega, estado, subtotal, costo_delivery, total, minutos_estimados, creado_en, actualizado_en)
    values ('PZ-' || (v_num + 1), v_clientes[1], v_sucursales[1], 'RECOJO', 'PENDIENTE_PAGO', 36.00, 0, 36.00, 25, now(), now())
    returning id into v_pedido;
    insert into detalles_pedido (pedido_id, producto_id, nombre, descripcion, cantidad, precio_unitario, subtotal)
    select v_pedido, p.id, p.nombre || ' Mediana', 'Pizza mediana · 30 cm', 1, 36.00, 36.00
    from productos p where p.slug = 'diavola-picante';
    insert into pedido_estados_historial (pedido_id, estado, comentario) values (v_pedido, 'PENDIENTE_PAGO', 'Pedido creado');
end $$;

-- Pedido con la pizza personalizada (último entregado de la clienta principal)
insert into detalles_pedido (pedido_id, pizza_personalizada_id, nombre, descripcion, cantidad, precio_unitario, subtotal)
select p.id, pp.id, pp.nombre, 'Familiar · Borde de queso · 3 ingredientes', 1, pp.precio_total, pp.precio_total
from pizzas_personalizadas pp
join lateral (
    select p.* from pedidos p
    where p.cliente_id = pp.usuario_id and p.estado = 'ENTREGADO'
    order by p.creado_en desc limit 1
) p on true;

update pedidos p
set subtotal = d.suma,
    costo_delivery = case when p.tipo_entrega = 'RECOJO' or d.suma >= 49 then 0 else p.costo_delivery end,
    total = d.suma + case when p.tipo_entrega = 'RECOJO' or d.suma >= 49 then 0 else p.costo_delivery end
from (select pedido_id, sum(subtotal) as suma from detalles_pedido group by pedido_id) d
where d.pedido_id = p.id
  and p.id = (select pedido_id from detalles_pedido where pizza_personalizada_id is not null limit 1);

update pagos g set monto = p.total from pedidos p
where g.pedido_id = p.id and p.id = (select pedido_id from detalles_pedido where pizza_personalizada_id is not null limit 1);

update movimientos_financieros m set monto = p.total from pedidos p
where m.pedido_id = p.id and m.tipo = 'INGRESO'
  and p.id = (select pedido_id from detalles_pedido where pizza_personalizada_id is not null limit 1);

-- Un intento de entrega fallido en un pedido ya entregado
update entregas
set intentos_fallidos = 1,
    motivo_fallo = 'Cliente no contestaba; se reintentó y se entregó',
    fallida_en = recogida_en + interval '8 minutes'
where id = (select min(id) from entregas where estado = 'ENTREGADA');

-- Una reseña destacada para el inicio
update resenas set destacada = true
where id in (select id from resenas where calificacion = 5 and comentario is not null order by id limit 3);

-- Calificación por producto de cada reseña y promedio en el catálogo
insert into calificaciones_producto (resena_id, producto_id, estrellas, creado_en, actualizado_en)
select distinct on (r.id, d.producto_id) r.id, d.producto_id,
       least(5, greatest(1, r.calificacion + case when d.id % 5 = 0 then -1 else 0 end)),
       r.creado_en, r.creado_en
from resenas r
join detalles_pedido d on d.pedido_id = r.pedido_id
where d.producto_id is not null;

update productos p
set calificacion_promedio = round(c.promedio, 2), total_resenas = c.total
from (select producto_id, avg(estrellas) as promedio, count(*) as total
      from calificaciones_producto group by producto_id) c
where c.producto_id = p.id;

-- ── Gastos del negocio (para el panel de finanzas) ──────────────────────────────────
insert into movimientos_financieros (sucursal_id, tipo, concepto, monto, registrado_por_id, ocurrido_en)
select s.id, 'EGRESO', g.concepto, g.monto, (select id from usuarios where correo = 'admin@totospizza.pe'),
       (date_trunc('month', now() at time zone 'America/Lima') - make_interval(months => m.n) + make_interval(days => g.dia)) at time zone 'America/Lima'
from sucursales s
cross join generate_series(0, 2) as m(n)
cross join (values ('Insumos: harina, quesos y embutidos', 950.00, 3), ('Luz, agua e internet', 240.00, 10),
                   ('Gas del horno', 160.00, 15), ('Empaques y cajas', 180.00, 20)) as g(concepto, monto, dia)
where (date_trunc('month', now() at time zone 'America/Lima') - make_interval(months => m.n) + make_interval(days => g.dia))
      <= now() at time zone 'America/Lima';

-- ── Turnos: 2 semanas finalizados, hoy en curso, próxima semana programados ─────────
insert into turnos (empleado_id, sucursal_id, fecha, hora_inicio, hora_fin, estado, puesto)
select e.id, e.sucursal_id, f.fecha, '12:00', '23:00',
       case when f.fecha < current_date then 'FINALIZADO'
            when f.fecha = current_date then 'EN_CURSO'
            else 'PROGRAMADO' end,
       case u.rol when 'PIZZERO' then 'Cocina' when 'DESPACHADOR' then 'Mostrador' else 'Reparto' end
from empleados e
join usuarios u on u.id = e.usuario_id
cross join lateral (select g::date as fecha
                    from generate_series(current_date - 14, current_date + 7, interval '1 day') as g) as f
where extract(isodow from f.fecha) <> 1;   -- lunes de descanso

update turnos set estado = 'CANCELADO'
where id = (select min(id) from turnos where estado = 'FINALIZADO');

update empleados e set estado = 'EN_TURNO'
from usuarios u where u.id = e.usuario_id and u.rol in ('PIZZERO', 'DESPACHADOR');

-- ── Liquidaciones de motorizados: 3 semanas pagadas y la semana actual pendiente ───
insert into pagos_motorizado (empleado_id, periodo_desde, periodo_hasta, total_entregas, monto_base, monto_bonos, monto_total, estado, pagado_en)
select e.id, s.desde, s.desde + 6,
       count(en.id),
       0,
       count(en.id) * coalesce(e.bono_por_entrega, 0),
       count(en.id) * coalesce(e.bono_por_entrega, 0),
       case when s.desde + 6 < current_date then 'PAGADO' else 'PENDIENTE' end,
       case when s.desde + 6 < current_date then (s.desde + 7)::timestamp at time zone 'America/Lima' end
from empleados e
join usuarios u on u.id = e.usuario_id and u.rol = 'MOTORIZADO'
cross join (select (date_trunc('week', current_date) - make_interval(weeks => w))::date as desde
            from generate_series(0, 3) as w) s
left join entregas en on en.motorizado_id = e.id and en.estado = 'ENTREGADA'
     and (en.entregada_en at time zone 'America/Lima')::date between s.desde and s.desde + 6
group by e.id, s.desde, e.bono_por_entrega;

insert into movimientos_financieros (sucursal_id, tipo, concepto, monto, registrado_por_id, ocurrido_en)
select e.sucursal_id, 'EGRESO',
       'Pago a motorizado ' || u.nombres || ' (' || to_char(pm.periodo_desde, 'DD/MM') || ' - ' || to_char(pm.periodo_hasta, 'DD/MM') || ')',
       pm.monto_total, (select id from usuarios where correo = 'admin@totospizza.pe'), pm.pagado_en
from pagos_motorizado pm
join empleados e on e.id = pm.empleado_id
join usuarios u on u.id = e.usuario_id
where pm.estado = 'PAGADO' and pm.monto_total > 0;

-- ── Notificaciones ───────────────────────────────────────────────────────────────────
insert into notificaciones (usuario_id, tipo, titulo, mensaje, leida)
select u.id, n.tipo, n.titulo, n.mensaje, n.leida
from (values
    ('admin@totospizza.pe',      'STOCK_BAJO',      'Stock web bajo en Huacachina',  'Quedan 4 masas para venta online.',               false),
    ('admin@totospizza.pe',      'SISTEMA',         'Carga inicial completada',      'Catálogo, sedes, personal e historial de ventas listos.', true),
    ('pizzero@totospizza.pe',    'PEDIDO_NUEVO',    'Nuevo pedido en cocina',        'Revisa el panel de cocina.',                      false),
    ('despachador@totospizza.pe','PEDIDO_LISTO',    'Pedido listo en mostrador',     'Hay pedidos listos para entregar.',               false),
    ('motorizado@totospizza.pe', 'ENTREGA_ASIGNADA','Tienes una entrega asignada',   'Código de entrega del cliente: 1234.',              false),
    ('cliente@totospizza.pe',    'PEDIDO_EN_CAMINO','Tu pedido va en camino',        'El motorizado ya salió del local.',               true)
) as n(correo, tipo, titulo, mensaje, leida)
join usuarios u on u.correo = n.correo;

-- ── Carrito activo de la clienta principal ────────────────────────────────────────────────
insert into carritos (usuario_id, estado)
select id, 'ACTIVO' from usuarios where correo = 'cliente@totospizza.pe';

insert into items_carrito (carrito_id, producto_id, tamano_id, tipo_masa_id, cantidad, precio_unitario)
select c.id, p.id, t.id, m.id, 1, pt.precio
from carritos c
join usuarios u on u.id = c.usuario_id and u.correo = 'cliente@totospizza.pe'
join productos p on p.slug = 'andina'
join tamanos_pizza t on t.nombre = 'Mediana'
join producto_tamanos pt on pt.producto_id = p.id and pt.tamano_id = t.id
join tipos_masa m on m.nombre = 'Clásica';

insert into items_carrito (carrito_id, producto_id, cantidad, precio_unitario)
select c.id, p.id, 2, p.precio_base
from carritos c
join usuarios u on u.id = c.usuario_id and u.correo = 'cliente@totospizza.pe'
join productos p on p.slug = 'inca-kola-500';

-- ── Correlativo de pedidos después del último número cargado ─────────────────
select setval('seq_numero_pedido',
              greatest(coalesce((select max(substring(numero from '(\d+)$')::bigint) from pedidos), 0), 1000));
