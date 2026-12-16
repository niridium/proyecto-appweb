#set document(title: "Containers", author: "Callisto")
#set text(font: "Typesetter Slab", spacing: 150%, lang: "en")
#set par(justify: true, leading: 1.15em, spacing: 1.8em)
#set heading(numbering: "1.")
#show heading: set block(above: 2.4em, below: 1.2em)
#set list(spacing: 1.1em)
#set terms(spacing: 1.1em)
#show raw.where(block: true): set block(above: 1.6em, below: 1.6em)
#set table(inset: (x: 0.8em, y: 0.6em))
#show link: underline

= Overview

The `mariadb` branch adds a containerized development stack: a MariaDB server with a phpMyAdmin web UI, defined in `docker/compose.yml`.

#table(
  columns: (auto, 1.4fr, auto, 1fr),
  [*Service*], [*Image*], [*Ports*], [*Purpose*],
  [mariadb], [`mariadb-bookshelf:lts-noble` (built from `docker/Dockerfile.mariadb`)], [], [Database server for `bookshelf`],
  [phpmyadmin], [`phpmyadmin-bookshelf:5.2-apache` (built from `docker/Dockerfile.phpmyadmin`)], [`8080 → 80`], [Web UI at `http://localhost:8080`],
)

= Configuration

== Required `.env` file

Create a `.env` file next to `docker/compose.yml` (ignored by git):

#table(
  columns: (1fr, 1fr),
  [*Variable*], [*Purpose*],
  [`MARIADB_ROOT_PASSWORD`], [Password for the MariaDB root user],
  [`MARIADB_PASSWORD`], [Password for the app-level user `bookshelf-user`],
)

== Restricting remote access

By default, `MARIADB_ROOT_HOST` and `MARIADB_USER_HOST` are equal to `%`, which means connections are accepted from any host. To restrict access to one host, set both to that host's address:

```bash
MARIADB_ROOT_HOST=192.168.1.100
MARIADB_USER_HOST=192.168.1.100
```

= Usage

All commands run from the `docker/` directory, next to `compose.yml`. The stack is driven with `podman-compose` (the `docker` command on this machine is an alias for it).

== Everyday commands

#table(
  columns: (1fr, 1fr),
  [*Task*], [*Command*],
  [Start the stack], [`podman-compose up -d` — the `-d` flag daemonizes: containers run in the background instead of attaching to the terminal. Builds missing images on first use, then starts `mariadb` and waits for its healthcheck before starting `phpmyadmin`],
  [Stop the stack], [`podman-compose down` — containers are deleted; the `bookshelf-db-data` volume and its data survive until it is removed explicitly],
  [Stop and erase data], [`podman-compose down -v` — also deletes the `bookshelf-db-data` volume; the database (schema and all rows) is gone, and the next `up -d` creates an empty `bookshelf` database],
)

The web UI is at `http://localhost:8080` once `phpmyadmin` is up.

== Rebuilding after config changes

The phpMyAdmin configuration (`config.user.inc.php`) is baked into the `phpmyadmin-bookshelf` image at build time, not bind-mounted. After editing it, rebuild and recreate the service:

```bash
podman-compose build phpmyadmin
podman-compose up -d phpmyadmin
```

The MariaDB image has no config to copy, but the same two commands apply if `Dockerfile.mariadb` ever changes.

= The `mariadb` service

#table(
  columns: (auto, 1fr),
  [*Setting*], [*Value and rationale*],
  [Image], [`mariadb-bookshelf:lts-noble` — derived from `mariadb:lts-noble` (LTS build on Ubuntu Noble, pinned for reproducibility) with one addition, see below],
  [Restart policy], [`unless-stopped`],
  [Database], [`bookshelf`, created on first start only, while the volume is still empty],
  [User], [Non-root `bookshelf-user` with full privileges on `bookshelf`],
  [Secrets], [`MARIADB_ROOT_PASSWORD` and `MARIADB_PASSWORD` read from `.env` via `${VAR}` substitution, never hardcoded],
  [Persistence], [Named volume `bookshelf-db-data` at `/var/lib/mysql`; data survives container recreation and image upgrades],
  [Network], [No published ports. Containers reach each other over the internal compose network; add a `ports` mapping only if an app or local client must connect directly],
)

=== Derived image

`mariadb` does not use the stock image directly: `Dockerfile.mariadb` builds `mariadb-bookshelf:lts-noble` from `mariadb:lts-noble` with a single `RUN` step that creates a system user named `bookshelf-user` (UID/GID 1001, `nologin` shell), the same name as `MARIADB_USER` in `compose.yml`.

This is a naming-only addition. The MariaDB user `bookshelf-user` created from `MARIADB_USER` is a database login and has no relation to Linux users; likewise, the new system user does not change how the service runs — the entrypoint and `CMD` are inherited untouched, and `mariadbd` still runs as the image's own `mysql` user (UID/GID 999), which also owns the data volume. No ownership, permissions or startup behavior change.

The image is tagged explicitly (`image:` next to `build:`) so the result is named and reused instead of left as an anonymous build.

=== Healthcheck

```yaml
healthcheck:
  test: ["CMD", "healthcheck.sh", "--connect", "--innodb_initialized"]
  interval: 10s
  timeout: 5s
  retries: 5
```

`healthcheck.sh` ships inside the MariaDB image at `/usr/local/bin/healthcheck.sh`:

/ `--connect`: the server accepts connections.
/ `--innodb_initialized`: InnoDB finished crash recovery on startup.

After 5 failed attempts the container is marked `unhealthy`.

The first element of `test` is a keyword, not a command; it tells the engine how to run the rest:

/ `CMD`: executes the remaining items directly (exec form, no shell). The check's exit code is the script's own, and no shell process is spawned.
/ `CMD-SHELL`: runs the rest inside `/bin/sh -c "..."`; required for pipes, variables or command chains.

Writing `test` as a plain string (e.g. `test: healthcheck.sh --connect`) implies `CMD-SHELL`. The list form with `CMD` avoids spawning a shell on every check, which here runs every 10 seconds.

= The `phpmyadmin` service

#table(
  columns: (auto, 1fr),
  [*Setting*], [*Value and rationale*],
  [Image], [`phpmyadmin-bookshelf:5.2-apache` — derived from `phpmyadmin:5.2-apache`, see below],
  [Web UI], [`http://localhost:8080` (port mapping `8080 → 80`)],
  [Connection], [`PMA_HOST: mariadb` — Compose resolves the service name as a DNS name; `PMA_PORT` is unnecessary because 3306 is the image's default],
  [Imports], [`UPLOAD_LIMIT: 100M` — the image defaults to roughly 2 MB, which fails on any real SQL dump],
  [Auth], [No `PMA_USER` / `PMA_PASSWORD` on purpose: they would auto-login as root for anyone reaching port 8080; omitting them keeps the login prompt],
)

=== Derived image

`phpmyadmin` does not use the stock image directly: `Dockerfile.phpmyadmin` builds `phpmyadmin-bookshelf:5.2-apache` from `phpmyadmin:5.2-apache`, copying the custom `config.user.inc.php` (which hides the system databases, see above) into `/etc/phpmyadmin/` inside the image instead of bind-mounting it from the host.

The `COPY` uses `--chown=33:33 --chmod=640`: the file is owned by `www-data` (UID/GID 33, the user Apache/PHP runs as in the image) and is readable only by its owner and group. A bind mount would have copied the host file's ownership (the local user, not `www-data`) into the container, so a restrictive `chmod 640` on the host would have made the config unreadable for the web server. Baking the file in fixes both ownership and mode at build time, independently of the host.

As with the `mariadb` image, the entrypoint and `CMD` are inherited untouched, and the image is tagged explicitly (`image:` next to `build:`) so the result is named and reused.

=== Startup order

`depends_on` uses the long syntax with `condition: service_healthy`: Compose waits for the `mariadb` healthcheck to pass, not merely for its container to start. The possible conditions are `service_started` (container started — what the short syntax `depends_on: [mariadb]` implies), `service_healthy` (healthcheck passes) and `service_completed_successfully` (a one-shot job exited with code 0).

This matters most on the first boot, when MariaDB may still be initializing its data directory while already being "started": without the condition, phpMyAdmin would come up in that window and show connection errors. Compose polls the healthcheck every 10 s, giving MariaDB roughly 50 s (5 retries) to become healthy; otherwise it is marked `unhealthy` and phpMyAdmin is not started in that run.

The gate applies only at startup. If MariaDB crashes afterwards, its `restart: unless-stopped` policy brings it back on its own (the policy reacts to the container exiting, not to being `unhealthy`); phpMyAdmin keeps running and simply reports the failed connection in its web UI.

= Other files

/ `docker/Dockerfile.mariadb`: builds the derived `mariadb` image; adds the `bookshelf-user` system user, nothing else.
/ `docker/Dockerfile.phpmyadmin`: builds the derived `phpmyadmin` image; bakes in `config.user.inc.php` with `640` permissions owned by `www-data`.
/ `docker/phpmyadmin/config.user.inc.php`: the custom config copied into the phpMyAdmin image (hides the system databases).
/ `.gitignore`: ignores `.env` so database credentials stay out of version control.
/ `containers.typ`: this documentation file.
