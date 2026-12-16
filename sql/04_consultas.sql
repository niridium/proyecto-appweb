-- ============================================================================
-- BookShelf · 04_consultas.sql
-- Catálogo de consultas C01–C37, agrupadas por pantalla (P1–P11 de las maquetas).
-- Total: 14 SELECT · 12 INSERT · 6 UPDATE · 5 DELETE
-- ----------------------------------------------------------------------------
-- Se ejecuta sobre la base de datos creada con 01_crear.sql y los datos de
-- 03_datos.sql. Los valores que en la app vendrían del formulario o de la sesión
-- se guardan en variables (@usuario, @libro…) al principio de cada pantalla.
-- Si vuestros datos de prueba usan otros ids, cambiad solo esas variables.
-- ============================================================================

USE bookshelf;

-- Usuario con la sesión iniciada (en la app viene de la sesión tras el login)
SET @usuario = 1;


-- ============================================================================
-- P1 · INICIO DE SESIÓN
-- ============================================================================

-- C01 · SELECT · P1 · botón "Entrar"
-- Busca el usuario por email. La app compara la contraseña escrita con
-- password_hash (password_verify); la contraseña nunca viaja en la consulta.
SELECT id_usuario, nombre_usuario, password_hash
FROM usuario
WHERE email = 'lucia.martin@email.com';


-- ============================================================================
-- P2 · CATÁLOGO (listado principal)
-- ============================================================================

-- C02 · SELECT · P2 · al abrir la pantalla, al usar los filtros o el buscador
-- Ejemplares del usuario con su libro, autores, géneros y el estado de su
-- última lectura (si no hay lectura, se muestra como "pendiente").
SELECT e.id_ejemplar,
       l.id_libro,
       l.titulo,
       GROUP_CONCAT(DISTINCT a.nombre ORDER BY a.nombre SEPARATOR ', ') AS autores,
       GROUP_CONCAT(DISTINCT g.nombre ORDER BY g.nombre SEPARATOR ', ') AS generos,
       l.anio_publicacion,
       COALESCE(le.estado, 'pendiente') AS estado_lectura
FROM ejemplar e
JOIN libro l             ON l.id_libro = e.id_libro
LEFT JOIN libro_autor la ON la.id_libro = l.id_libro AND la.rol <> 'traductor'
LEFT JOIN autor a        ON a.id_autor = la.id_autor
LEFT JOIN libro_genero lg ON lg.id_libro = l.id_libro
LEFT JOIN genero g       ON g.id_genero = lg.id_genero
LEFT JOIN lectura le     ON le.id_lectura = (SELECT MAX(x.id_lectura)
                                             FROM lectura x
                                             WHERE x.id_ejemplar = e.id_ejemplar
                                               AND x.id_usuario  = @usuario)
WHERE e.id_usuario = @usuario
  -- Filtros opcionales (la app añade solo los que el usuario elige):
  -- AND COALESCE(le.estado, 'pendiente') = 'leyendo'
  -- AND EXISTS (SELECT 1 FROM libro_genero x JOIN genero y ON y.id_genero = x.id_genero
  --             WHERE x.id_libro = l.id_libro AND y.nombre = 'Fantasía')
  -- AND EXISTS (SELECT 1 FROM libro_autor x JOIN autor y ON y.id_autor = x.id_autor
  --             WHERE x.id_libro = l.id_libro AND y.nombre LIKE '%Rothfuss%')
  -- AND l.anio_publicacion = 2007
GROUP BY e.id_ejemplar, l.id_libro, l.titulo, l.anio_publicacion, le.estado
ORDER BY l.titulo;


-- ============================================================================
-- P3 · FICHA DE LIBRO
-- ============================================================================

SET @libro = 1;   -- libro que se ha pulsado en P2

-- C03 · SELECT · P3 · al abrir la ficha
-- Datos del libro, sus autores con su rol y sus géneros.
SELECT l.id_libro, l.titulo, l.isbn, l.editorial, l.anio_publicacion, l.num_paginas,
       (SELECT GROUP_CONCAT(CONCAT(a.nombre, ' (', la.rol, ')')
                            ORDER BY FIELD(la.rol, 'autor_principal', 'coautor', 'traductor')
                            SEPARATOR ', ')
        FROM libro_autor la JOIN autor a ON a.id_autor = la.id_autor
        WHERE la.id_libro = l.id_libro) AS autores,
       (SELECT GROUP_CONCAT(g.nombre ORDER BY g.nombre SEPARATOR ', ')
        FROM libro_genero lg JOIN genero g ON g.id_genero = lg.id_genero
        WHERE lg.id_libro = l.id_libro) AS generos
FROM libro l
WHERE l.id_libro = @libro;

-- C04 · SELECT · P3 · tabla "Tus ejemplares" y bloque "Tu lectura"
-- Ejemplares del usuario de este libro y su lectura en curso (si la hay).
SELECT e.id_ejemplar, e.formato, e.origen, e.estado_conservacion,
       e.fecha_adquisicion, e.precio,
       le.estado AS estado_lectura, le.paginas_leidas, l.num_paginas,
       ROUND(100 * le.paginas_leidas / l.num_paginas) AS porcentaje
FROM ejemplar e
JOIN libro l         ON l.id_libro = e.id_libro
LEFT JOIN lectura le ON le.id_ejemplar = e.id_ejemplar
                    AND le.id_usuario = @usuario
                    AND le.estado IN ('pendiente', 'leyendo')
WHERE e.id_libro = @libro
  AND e.id_usuario = @usuario;

-- C05 · INSERT · P3 · botón "Empezar a leer" (con el ejemplar elegido en el select)
SET @ejemplar = (SELECT id_ejemplar FROM ejemplar
                 WHERE id_libro = @libro AND id_usuario = @usuario
                 ORDER BY id_ejemplar LIMIT 1);
INSERT INTO lectura (id_usuario, id_ejemplar, estado, fecha_inicio, paginas_leidas)
VALUES (@usuario, @ejemplar, 'leyendo', CURDATE(), 0);
SET @lectura = LAST_INSERT_ID();   -- se usa en P5

-- C06 · DELETE · P3 (y P10) · botón "Quitar de la wishlist"
DELETE FROM wishlist
WHERE id_usuario = @usuario
  AND id_libro   = @libro;


-- ============================================================================
-- P4 · AÑADIR LIBRO (formulario de creación) · FLUJO DE CREACIÓN COMPLETO
-- La app valida los campos obligatorios (*) y ejecuta C07 → C08 → C09 → C10
-- dentro de una transacción: si una falla, se deshace todo (ROLLBACK).
-- ============================================================================

START TRANSACTION;

-- C07 · INSERT · P4 · "Guardar libro" (1/4): la obra
INSERT INTO libro (titulo, isbn, editorial, anio_publicacion, num_paginas)
VALUES ('El temor de un hombre sabio', NULL, 'Plaza & Janés', 2011, 1200);
SET @nuevo_libro = LAST_INSERT_ID();

-- C08 · INSERT · P4 · "Guardar libro" (2/4): una fila por autor de la sección 2
INSERT INTO libro_autor (id_libro, id_autor, rol)
VALUES (@nuevo_libro, (SELECT id_autor FROM autor WHERE nombre = 'Patrick Rothfuss'), 'autor_principal'),
       (@nuevo_libro, (SELECT id_autor FROM autor WHERE nombre = 'Gabriel Dols Gallardo'), 'traductor');

-- C09 · INSERT · P4 · "Guardar libro" (3/4): una fila por género elegido
INSERT INTO libro_genero (id_libro, id_genero)
SELECT @nuevo_libro, id_genero
FROM genero
WHERE nombre IN ('Fantasía', 'Aventura');

-- C10 · INSERT · P4 · "Guardar libro" (4/4): el ejemplar del usuario
INSERT INTO ejemplar (id_libro, id_usuario, formato, origen, estado_conservacion,
                      fecha_adquisicion, precio)
VALUES (@nuevo_libro, @usuario, 'bolsillo', 'comprado', 'bueno', '2026-12-10', 12.95);
SET @nuevo_ejemplar = LAST_INSERT_ID();

COMMIT;


-- ============================================================================
-- P5 · SEGUIMIENTO DE LECTURA (editar y eliminar)
-- ============================================================================

-- C11 · UPDATE · P5 · botón "Actualizar progreso"
UPDATE lectura
SET paginas_leidas = 312
WHERE id_lectura = @lectura
  AND id_usuario = @usuario;

-- C12 · UPDATE · P5 · botón "Marcar como terminada"
-- CHECK ck_lec_terminada obliga a rellenar fecha_fin y puntuacion a la vez.
UPDATE lectura le
JOIN ejemplar e ON e.id_ejemplar = le.id_ejemplar
JOIN libro l    ON l.id_libro = e.id_libro
SET le.estado         = 'terminada',
    le.fecha_fin      = CURDATE(),
    le.puntuacion     = 4,
    le.paginas_leidas = l.num_paginas
WHERE le.id_lectura = @lectura
  AND le.id_usuario = @usuario;

-- C13 · INSERT · P5 · botón "Guardar reseña"
-- Solo una reseña por lectura (UNIQUE). La puntuación ya está en lectura (3FN).
INSERT INTO resena (id_lectura, titulo, texto, publica)
VALUES (@lectura, 'Una historia que atrapa',
        'La voz de Kvothe te atrapa desde la primera página y el sistema de magia parece real.',
        TRUE);

-- C14 · DELETE · P5 · botón "Eliminar reseña" (tras confirmar)
DELETE FROM resena
WHERE id_lectura = @lectura
  AND id_lectura IN (SELECT id_lectura FROM lectura WHERE id_usuario = @usuario);


-- ============================================================================
-- P6 · PANEL Y ESTADÍSTICAS
-- ============================================================================

-- C15 · SELECT · P6 · tarjetas de estadísticas (a), gráfico por género (b) y
-- lista de lecturas en curso (c)
-- (a) Libros y páginas leídos este año, nota media y lecturas en curso
SELECT COUNT(*)                     AS libros_leidos,
       COALESCE(SUM(l.num_paginas), 0) AS paginas_leidas,
       ROUND(AVG(le.puntuacion), 1) AS puntuacion_media,
       (SELECT COUNT(*) FROM lectura x
        WHERE x.id_usuario = @usuario AND x.estado = 'leyendo') AS leyendo_ahora
FROM lectura le
JOIN ejemplar e ON e.id_ejemplar = le.id_ejemplar
JOIN libro l    ON l.id_libro = e.id_libro
WHERE le.id_usuario = @usuario
  AND le.estado = 'terminada'
  AND YEAR(le.fecha_fin) = YEAR(CURDATE());

-- (b) Libros leídos por género con su nota media
SELECT g.nombre                        AS genero,
       COUNT(DISTINCT le.id_lectura)   AS libros,
       ROUND(AVG(le.puntuacion), 1)    AS nota_media
FROM lectura le
JOIN ejemplar e      ON e.id_ejemplar = le.id_ejemplar
JOIN libro_genero lg ON lg.id_libro = e.id_libro
JOIN genero g        ON g.id_genero = lg.id_genero
WHERE le.id_usuario = @usuario
  AND le.estado = 'terminada'
GROUP BY g.id_genero, g.nombre
ORDER BY libros DESC, g.nombre;

-- (c) Lista "Lecturas en curso" con su porcentaje de avance
SELECT l.titulo, le.paginas_leidas, l.num_paginas,
       ROUND(100 * le.paginas_leidas / l.num_paginas) AS porcentaje
FROM lectura le
JOIN ejemplar e ON e.id_ejemplar = le.id_ejemplar
JOIN libro l    ON l.id_libro = e.id_libro
WHERE le.id_usuario = @usuario
  AND le.estado = 'leyendo'
ORDER BY le.fecha_inicio DESC;

-- C16 · SELECT · P6 · tarjeta "Reto de lectura" (solo retos activos hoy)
-- El progreso se calcula desde lectura; no se guarda (evita datos desincronizados).
SELECT t.*, ROUND(100 * t.progreso / t.objetivo_final) AS porcentaje
FROM (
  SELECT r.id_reto, r.nombre, r.tipo_objetivo, r.fecha_fin,
         COALESCE(ur.objetivo_personal, r.objetivo) AS objetivo_final,
         CASE r.tipo_objetivo
           WHEN 'libros' THEN (SELECT COUNT(*) FROM lectura le
                               WHERE le.id_usuario = ur.id_usuario AND le.estado = 'terminada'
                                 AND le.fecha_fin BETWEEN r.fecha_inicio AND r.fecha_fin)
           ELSE (SELECT COALESCE(SUM(l.num_paginas), 0)
                 FROM lectura le
                 JOIN ejemplar e ON e.id_ejemplar = le.id_ejemplar
                 JOIN libro l    ON l.id_libro = e.id_libro
                 WHERE le.id_usuario = ur.id_usuario AND le.estado = 'terminada'
                   AND le.fecha_fin BETWEEN r.fecha_inicio AND r.fecha_fin)
         END AS progreso
  FROM usuario_reto ur
  JOIN reto r ON r.id_reto = ur.id_reto
  WHERE ur.id_usuario = @usuario
    AND CURDATE() BETWEEN r.fecha_inicio AND r.fecha_fin
) AS t;

-- C17 · SELECT · P6 · lista "Sin leer desde hace más de un año"
SELECT l.titulo, e.formato, e.fecha_adquisicion
FROM ejemplar e
JOIN libro l ON l.id_libro = e.id_libro
WHERE e.id_usuario = @usuario
  AND e.fecha_adquisicion < CURDATE() - INTERVAL 1 YEAR
  AND NOT EXISTS (SELECT 1 FROM lectura le
                  WHERE le.id_ejemplar = e.id_ejemplar
                    AND le.estado IN ('leyendo', 'terminada'))
ORDER BY e.fecha_adquisicion;

-- C37 · SELECT · P6 · tarjeta "Relecturas"
-- Libros que el usuario ha leído más de una vez y días transcurridos desde la
-- lectura anterior del mismo libro. Solo usa fecha_inicio (no la fecha de fin).
-- Se agrupa por libro (no por ejemplar): releer en otro formato también cuenta.
-- ROW_NUMBER numera las lecturas de cada libro y LAG trae la fecha anterior.
SELECT titulo, numero_lectura, fecha_inicio, fecha_inicio_anterior,
       DATEDIFF(fecha_inicio, fecha_inicio_anterior) AS dias_desde_lectura_anterior
FROM (
  SELECT l.titulo, le.fecha_inicio,
         ROW_NUMBER() OVER (PARTITION BY e.id_libro ORDER BY le.fecha_inicio) AS numero_lectura,
         LAG(le.fecha_inicio) OVER (PARTITION BY e.id_libro ORDER BY le.fecha_inicio) AS fecha_inicio_anterior
  FROM lectura le
  JOIN ejemplar e ON e.id_ejemplar = le.id_ejemplar
  JOIN libro l    ON l.id_libro = e.id_libro
  WHERE le.id_usuario = @usuario
    AND le.fecha_inicio IS NOT NULL
) AS t
WHERE numero_lectura > 1
ORDER BY fecha_inicio DESC;

-- C18 · INSERT · P6 (y P8) · botón "+ Nuevo reto"
INSERT INTO reto (nombre, descripcion, tipo_objetivo, objetivo, fecha_inicio, fecha_fin, id_creador)
VALUES ('25 libros en 2027', 'Un libro cada dos semanas', 'libros', 25,
        '2027-01-01', '2027-12-31', @usuario);
SET @nuevo_reto = LAST_INSERT_ID();

-- C19 · INSERT · P6 (y P8) · justo después de C18: el creador se une a su reto
INSERT INTO usuario_reto (id_usuario, id_reto)
VALUES (@usuario, @nuevo_reto);


-- ============================================================================
-- P7 · REGISTRO
-- ============================================================================

-- C20 · SELECT · P7 · antes de crear la cuenta: ¿nombre o email ya usados?
SELECT EXISTS (SELECT 1 FROM usuario WHERE nombre_usuario = 'javi_23')        AS nombre_ocupado,
       EXISTS (SELECT 1 FROM usuario WHERE email = 'javi.ortega@email.com')    AS email_ocupado;

-- C21 · INSERT · P7 · botón "Crear cuenta"
-- La app genera el hash (password_hash() de PHP, bcrypt); nunca se guarda la contraseña.
INSERT INTO usuario (nombre_usuario, email, password_hash, discord)
VALUES ('javi_23', 'javi.ortega@email.com',
        '$2y$10$ejemploDeHashGeneradoPorLaAppXXXXXXXXXXXXXXXXXXXXXXXXX', NULL);


-- ============================================================================
-- P8 · RETOS
-- ============================================================================

-- C22 · SELECT · P8 · "Mis retos" (todos, con su progreso y nº de participantes)
SELECT t.*, ROUND(100 * t.progreso / t.objetivo_final) AS porcentaje
FROM (
  SELECT r.id_reto, r.nombre, r.tipo_objetivo, r.fecha_inicio, r.fecha_fin,
         u.nombre_usuario AS creador,
         COALESCE(ur.objetivo_personal, r.objetivo) AS objetivo_final,
         (SELECT COUNT(*) FROM usuario_reto x WHERE x.id_reto = r.id_reto) AS participantes,
         CASE r.tipo_objetivo
           WHEN 'libros' THEN (SELECT COUNT(*) FROM lectura le
                               WHERE le.id_usuario = ur.id_usuario AND le.estado = 'terminada'
                                 AND le.fecha_fin BETWEEN r.fecha_inicio AND r.fecha_fin)
           ELSE (SELECT COALESCE(SUM(l.num_paginas), 0)
                 FROM lectura le
                 JOIN ejemplar e ON e.id_ejemplar = le.id_ejemplar
                 JOIN libro l    ON l.id_libro = e.id_libro
                 WHERE le.id_usuario = ur.id_usuario AND le.estado = 'terminada'
                   AND le.fecha_fin BETWEEN r.fecha_inicio AND r.fecha_fin)
         END AS progreso
  FROM usuario_reto ur
  JOIN reto r    ON r.id_reto = ur.id_reto
  JOIN usuario u ON u.id_usuario = r.id_creador
  WHERE ur.id_usuario = @usuario
) AS t
ORDER BY t.fecha_fin;

-- C23 · SELECT · P8 · "Retos de tus amigos" en los que todavía no participo
SELECT r.id_reto, r.nombre, r.tipo_objetivo, r.objetivo, r.fecha_inicio, r.fecha_fin,
       u.nombre_usuario AS creador,
       (SELECT COUNT(*) FROM usuario_reto x WHERE x.id_reto = r.id_reto) AS participantes
FROM reto r
JOIN usuario u ON u.id_usuario = r.id_creador
WHERE r.fecha_fin >= CURDATE()
  AND r.id_creador IN (SELECT IF(a.id_solicitante = @usuario, a.id_destinatario, a.id_solicitante)
                       FROM amistad a
                       WHERE a.estado = 'aceptada'
                         AND @usuario IN (a.id_solicitante, a.id_destinatario))
  AND NOT EXISTS (SELECT 1 FROM usuario_reto ur
                  WHERE ur.id_reto = r.id_reto AND ur.id_usuario = @usuario)
ORDER BY r.fecha_inicio;

-- C24 · INSERT · P8 · botón "Unirme" (reto elegido de la lista de C23)
SET @reto_amigo = (SELECT r.id_reto FROM reto r
                   WHERE r.id_creador <> @usuario
                     AND NOT EXISTS (SELECT 1 FROM usuario_reto ur
                                     WHERE ur.id_reto = r.id_reto AND ur.id_usuario = @usuario)
                   ORDER BY r.id_reto LIMIT 1);
INSERT INTO usuario_reto (id_usuario, id_reto)
VALUES (@usuario, @reto_amigo);

-- C25 · DELETE · P8 · botón "Salir del reto"
DELETE FROM usuario_reto
WHERE id_usuario = @usuario
  AND id_reto    = @reto_amigo;


-- ============================================================================
-- P9 · AMIGOS
-- ============================================================================

-- C26 · SELECT · P9 · "Solicitudes recibidas" (pendientes)
SELECT a.id_amistad, u.nombre_usuario AS solicitante, a.fecha_solicitud
FROM amistad a
JOIN usuario u ON u.id_usuario = a.id_solicitante
WHERE a.id_destinatario = @usuario
  AND a.estado = 'pendiente'
ORDER BY a.fecha_solicitud DESC;

-- C27 · UPDATE · P9 · botón "Aceptar" (con "Rechazar" sería estado = 'rechazada')
SET @solicitud = (SELECT id_amistad FROM amistad
                  WHERE id_destinatario = @usuario AND estado = 'pendiente'
                  ORDER BY id_amistad LIMIT 1);
UPDATE amistad
SET estado = 'aceptada'
WHERE id_amistad = @solicitud
  AND id_destinatario = @usuario
  AND estado = 'pendiente';

-- C28 · INSERT · P9 · botón "Enviar solicitud" (busca por nombre de usuario o email)
-- UNIQUE impide repetir la solicitud; CHECK ck_am_distintos impide enviársela a uno mismo.
INSERT INTO amistad (id_solicitante, id_destinatario)
SELECT @usuario, id_usuario
FROM usuario
WHERE nombre_usuario = 'javi_23' OR email = 'javi_23';

-- C29 · SELECT · P9 · "Mis amigos" + "Qué están leyendo tus amigos"
SELECT u.id_usuario, u.nombre_usuario, u.discord,
       (SELECT l.titulo
        FROM lectura le
        JOIN ejemplar e ON e.id_ejemplar = le.id_ejemplar
        JOIN libro l    ON l.id_libro = e.id_libro
        WHERE le.id_usuario = u.id_usuario AND le.estado = 'leyendo'
        ORDER BY le.fecha_inicio DESC LIMIT 1) AS leyendo_ahora,
       (SELECT ROUND(100 * le.paginas_leidas / l.num_paginas)
        FROM lectura le
        JOIN ejemplar e ON e.id_ejemplar = le.id_ejemplar
        JOIN libro l    ON l.id_libro = e.id_libro
        WHERE le.id_usuario = u.id_usuario AND le.estado = 'leyendo'
        ORDER BY le.fecha_inicio DESC LIMIT 1) AS porcentaje,
       (SELECT CONCAT(l.titulo, ' · ', r.titulo, ' · ', le.puntuacion, '/5')
        FROM resena r
        JOIN lectura le ON le.id_lectura = r.id_lectura
        JOIN ejemplar e ON e.id_ejemplar = le.id_ejemplar
        JOIN libro l    ON l.id_libro = e.id_libro
        WHERE le.id_usuario = u.id_usuario AND r.publica = TRUE
        ORDER BY r.fecha_publicacion DESC LIMIT 1) AS ultima_resena_publica
FROM usuario u
WHERE u.id_usuario IN (SELECT IF(a.id_solicitante = @usuario, a.id_destinatario, a.id_solicitante)
                       FROM amistad a
                       WHERE a.estado = 'aceptada'
                         AND @usuario IN (a.id_solicitante, a.id_destinatario))
ORDER BY u.nombre_usuario;

-- C30 · DELETE · P9 · botón "Eliminar" amigo (la amistad puede estar guardada en
-- cualquiera de los dos sentidos)
SET @amigo = (SELECT id_solicitante FROM amistad WHERE id_amistad = @solicitud);
DELETE FROM amistad
WHERE estado = 'aceptada'
  AND ((id_solicitante = @usuario AND id_destinatario = @amigo)
    OR (id_solicitante = @amigo   AND id_destinatario = @usuario));


-- ============================================================================
-- P10 · WISHLIST
-- ============================================================================

SET @libro_deseado = @nuevo_libro;   -- libro elegido en el buscador "Añadir"

-- C31 · SELECT · P10 · lista de la wishlist (filtro "Prioridad" opcional)
SELECT w.id_wishlist, l.id_libro, l.titulo,
       GROUP_CONCAT(a.nombre ORDER BY a.nombre SEPARATOR ', ') AS autores,
       w.prioridad, w.fecha_alta
FROM wishlist w
JOIN libro l             ON l.id_libro = w.id_libro
LEFT JOIN libro_autor la ON la.id_libro = l.id_libro AND la.rol <> 'traductor'
LEFT JOIN autor a        ON a.id_autor = la.id_autor
WHERE w.id_usuario = @usuario
  -- AND w.prioridad = 1        -- filtro "Prioridad: Alta"
GROUP BY w.id_wishlist, l.id_libro, l.titulo, w.prioridad, w.fecha_alta
ORDER BY w.prioridad, w.fecha_alta DESC;

-- C32 · INSERT · P10 · botón "Añadir" (UNIQUE impide repetir el libro)
INSERT INTO wishlist (id_usuario, id_libro, prioridad)
VALUES (@usuario, @libro_deseado, 2);

-- C33 · UPDATE · P10 · cambiar la prioridad (1 alta · 2 media · 3 baja)
UPDATE wishlist
SET prioridad = 1
WHERE id_usuario = @usuario
  AND id_libro   = @libro_deseado;

-- "Quitar" en P10 usa la misma consulta C06 (DELETE wishlist).


-- ============================================================================
-- P11 · EDITAR LIBRO Y EJEMPLAR (pantalla de edición y borrado)
-- Se llega desde el botón "Editar" de P3.
-- ============================================================================

-- C34 · UPDATE · P11 · "Guardar cambios" (datos del libro)
UPDATE libro
SET titulo           = 'El temor de un hombre sabio',
    editorial        = 'Debolsillo',
    anio_publicacion = 2011,
    num_paginas      = 1196
WHERE id_libro = @nuevo_libro;

-- C35 · UPDATE · P11 · "Guardar cambios" (datos del ejemplar)
UPDATE ejemplar
SET formato             = 'tapa_blanda',
    estado_conservacion = 'aceptable',
    precio              = 9.95
WHERE id_ejemplar = @nuevo_ejemplar
  AND id_usuario  = @usuario;

-- C36 · DELETE · P11 · botón "Eliminar ejemplar" (tras confirmar)
-- Si el ejemplar ya tiene lecturas, la FK fk_lec_ejemplar (ON DELETE RESTRICT)
-- impide borrarlo y la app muestra un aviso.
DELETE FROM ejemplar
WHERE id_ejemplar = @nuevo_ejemplar
  AND id_usuario  = @usuario;
