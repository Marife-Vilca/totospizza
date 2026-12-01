-- Único usuario inicial: el administrador, para entrar al panel y registrar los datos reales.
-- Correo: admin@totospizza.pe  ·  Clave temporal: Toto1234  →  cámbiala en "Mi cuenta" al primer ingreso.
-- Si el correo ya existe (base local antigua), no hace nada.
insert into usuarios (nombres, apellidos, correo, contrasena_hash, rol, activo)
values ('Administrador', 'Toto''s Pizza', 'admin@totospizza.pe',
        '$2a$10$c2etcmD8ml.ZWdFwhNWhBeHTl9JEVT0kBf48Dej8QOXU6Mcnwjvbu', 'ADMINISTRADOR', true)
on conflict (correo) do nothing;
