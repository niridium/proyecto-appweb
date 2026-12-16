# Sourced by the MariaDB entrypoint during first init (docker-entrypoint-initdb.d),
# after 02_usuarios.sql has created 'bookshelf-user'. Sets the application
# user's password from an environment variable so that no credential is
# hardcoded in the SQL scripts.
#
# Ordering matters: mounted as /docker-entrypoint-initdb.d/02b_app_password.sh,
# which sorts after 02_usuarios.sql. Kept non-executable so the entrypoint
# sources it in its own shell and docker_process_sql is available.

if [ -z "${MARIADB_APP_PASSWORD:-}" ]; then
    echo "ERROR: MARIADB_APP_PASSWORD is not set; 'bookshelf-user' would be left without a password." >&2
    exit 1
fi

# Escape single quotes for the SQL string literal (many systems refuse weak
# passwords anyway, but this keeps the script correct for any value).
escaped=${MARIADB_APP_PASSWORD//\'/\'\'}

docker_process_sql <<< "ALTER USER 'bookshelf-user'@'%' IDENTIFIED BY '$escaped';"
