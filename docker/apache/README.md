# Apache web server

Static web server (Apache `httpd`) that hosts the project's public deliverables:
the application itself, the written report and the presentation.

## Quick start

```bash
cd docker/apache
podman compose up -d
```

Then open <http://localhost:18080>. Stop the server with `docker compose down`.

## Structure

```
docker/apache/
├── compose.yml                 Service definition (httpd:2.4-alpine, port 18080)
└── site/                       Document root, served as-is at /
    ├── index.html              Project cover page (group, app, members, links)
    ├── web/                    Where the application files go
    │   └── index.html          Placeholder page
    ├── docs/                   Deliverable documents
    │   ├── trabajo.pdf         Written report (placeholder — replace)
    │   └── presentacion.pdf    Slides (placeholder — replace)
    └── trabajo/                Browsable HTML version of the report
        ├── index.html          Cover + table of contents
        ├── 01-introduction.html
        └── 02-design.html      Sample section with prev/next navigation
```

## What to replace

| Placeholder                  | Where                | Replace with                        |
| ---------------------------- | -------------------- | ----------------------------------- |
| `Group XX`, `Member 1…3`     | `site/index.html`    | Real group name and team members    |
| `site/docs/trabajo.pdf`      | —                    | Export of the written report (PDF)  |
| `site/docs/presentacion.pdf` | —                    | Export of the presentation (PDF)    |
| `site/web/index.html`        | —                    | The application files themselves    |
| `site/trabajo/*.html`        | one page per section | HTML version of each report section |

When adding a page under `site/trabajo/`, link it from the table of contents in
`site/trabajo/index.html` and update the prev/next navigation in the neighbouring
pages. When adding a new section file, duplicate an existing section page so the
shared styles are kept.

No container rebuild is needed after changing files in `site/`: the directory is
bind-mounted read-only into the container, so edits are visible on refresh.
