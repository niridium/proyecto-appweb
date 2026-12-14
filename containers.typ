#set text(font: "Typesetter Slab", spacing: 150%, lang: "en")
#set par(justify: true, leading: 1em, spacing: 2em)
#show link: underline

- MariaDB environment variables:

  By default, MARIADB_ROOT_HOST and MARIADB_USER_HOST are equal to `%`, which means you can connect from any host.

= Changes in this branch (`mariadb`)

- *Added `docker/compose.yml`:*

  - Defines a `mariadb` service using the `mariadb:13.1.2` image (version pinned for stability) with `restart: unless-stopped`.

  - Sets up the `bookshelf` database with a non-root user `bookshelf-user`. Sensitive values (`MARIADB_ROOT_PASSWORD`, `MARIADB_PASSWORD`) are read from environment variables, not hardcoded.

  - Persists data in a named volume `bookshelf-db-data` mounted at `/var/lib/mysql`.

  - Publishes port `3306:3306` so the database is reachable from the host.

- *Added `.gitignore`:* ignores the `.env` file so database credentials stay out of version control.

- *Added `containers.typ`:* this documentation file.
