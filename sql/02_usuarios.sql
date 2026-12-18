-- ============================================================================
-- BookShelf · 02_usuarios.sql (DCL)
-- Usuario de aplicación con permisos limitados EXCLUSIVAMENTE a la base
-- de datos "bookshelf". Es el usuario "enlace" con la aplicación y el único
-- que se usará para entrar en phpMyAdmin.
-- ----------------------------------------------------------------------------
-- Permisos concedidos : SELECT, INSERT, UPDATE, DELETE sobre bookshelf.*
-- Permisos NO concedidos: CREATE, DROP, ALTER, INDEX, GRANT OPTION,
--                         SHOW DATABASES, ni nada sobre otras bases
--                         (mysql, sys, performance_schema...).
-- ----------------------------------------------------------------------------
-- El usuario se crea AQUÍ (y no con MARIADB_USER en el compose) porque la
-- imagen de MariaDB daría a ese usuario ALL PRIVILEGES sobre la base.
-- Su nombre coincide con el usuario del sistema del contenedor (Dockerfile).
-- Host '%': solo es alcanzable desde la red interna del compose (el puerto
-- 3306 no se publica).
-- ----------------------------------------------------------------------------
-- CONTRASEÑA: no se declara aquí. En el despliegue con contenedores la fija
-- docker/db/initdb-app-password.sh a partir de la variable MARIADB_APP_PASSWORD
-- (.env, ignorado por git). En ejecución manual, fijarla justo después, p. ej.:
--   mariadb -u root -p -e "ALTER USER 'bookshelf-user'@'%' IDENTIFIED BY '...'"
-- ============================================================================

CREATE USER IF NOT EXISTS 'bookshelf-user'@'%';

GRANT SELECT, INSERT, UPDATE, DELETE
    ON bookshelf.*
    TO 'bookshelf-user'@'%';

FLUSH PRIVILEGES;

-- Comprobación (ejecutar como root):
--   SHOW GRANTS FOR 'bookshelf-user'@'%';
-- Resultado esperado:
--   GRANT USAGE ON *.* TO `bookshelf-user`@`%` IDENTIFIED BY PASSWORD '...'
--   GRANT SELECT, INSERT, UPDATE, DELETE ON `bookshelf`.* TO `bookshelf-user`@`%`
