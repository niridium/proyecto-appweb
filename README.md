# 📚 BookShelf

> Gestión de biblioteca personal y comunidad de lectura

## Descripción

Aplicación web para gestionar tu librería personal: registrar libros y ejemplares,
seguer lecturas en curso, escribir reseñas, participar en retos de lectura y
compartir actividad con amigos.

## Funcionalidades

- Registrar libros por ISBN o manualmente
- Asociar múltiples autores (autores principales, coautores, traductores)
- Control de ejemplares físicos y digitales
- Seguimiento de lecturas con barra de progreso
- Reseñas con puntuación (1-5)
- Retos de lectura personalizados
- Estadísticas por género, autor, año y puntuación media
- Explorar la actividad de amigos

## Entidades del modelo de datos

| # | Entidad | Descripción |
|---|---------|-------------|
| 1 | **Libro** | título, ISBN, editorial, año, número de páginas |
| 2 | **Autor** | nombre, nacionalidad, biografía breve |
| 3 | **Género** | novela, ensayo, fantasy, ciencia ficción, historia… |
| 4 | **Ejemplar** | copia física/digital — estado, fecha de adquisición, precio, formato (tapa dura, bolsillo, ebook) |
| 5 | **Lectura** | usuario × ejemplar — fecha inicio, fecha fin, páginas leídas, puntuación, estado (leyendo / terminada / dejada) |
| 6 | **Reseña** | texto libre, puntuación, lectura asociada, fecha |
| 7 | **Reto** | nombre (ej. "50 libros en 2025"), objetivo numérico, periodo |
| 8 | **Amigo / Grupo** | nombre, email, Discord — para compartir lecturas |

### Relaciones muchas a muchas

- **Libro ↔ Autor** — múltiples autores por libro; atributo: `rol` (autor principal, coautor, traductor)
- **Ejemplar ↔ Usuario** a través de **Lectura** — páginas leídas, fecha inicio/fin, puntuación, estado

## Requisitos funcionales

1. Registrar un libro por ISBN o manualmente
2. Asociar uno o varios autores a un libro
3. Registrar un ejemplar nuevo (comprado / prestado / regalado)
4. Marcar un libro como "leyendo" con seguimiento de páginas
5. Completar una lectura con fecha fin y puntuación (1-5)
6. Escribir una reseña sobre una lectura
7. Ver estadísticas: libros leídos al año, páginas totales, media de puntuación, distribución por género
8. Crear y seguir un reto de lectura
9. Buscar libros por autor, género o año
10. Filtrar la librería por estado (leyendo / pendiente / terminada)
11. Ver qué están leyendo los amigos
12. Consultar libros sin leer comprados hace más de 1 año

## Consultas de ejemplo

- **SELECT** — libros leídos por género con nota media, retos activos, libros sin leer de >1 año, autores con más obras
- **INSERT** — nueva lectura, nueva reseña, nuevo reto
- **UPDATE** — progreso de páginas, puntuación, fecha de finalización
- **DELETE** — eliminar reseña, quitar de wishlist

## Mocks de interfaz

1. **Dashboard** — libros leídos este año, lecturas en curso, progreso de retos
2. **Catálogo** — grid de portadas con filtros
3. **Ficha de libro** — autores, ejemplares, estado actual
4. **Seguimiento de lectura** — barra de progreso, fechas, notas
5. **Reseñas** — lista con puntuaciones y texto
6. **Estadísticas** — gráficos por género y media de notas

### Estado del proyecto

Ver [TODO.md](TODO.md) para las tareas pendientes.
