
### Opción C — BookShelf (Gestión de biblioteca personal y comunidad de lectura)

 Dominio: App para gestionar tu librería personal, registrar lecturas, escribir reseñas, seguir retos de lectura, y compartir con amigos.

 Entidades (8):

 ┌───┬─────────────┬─────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
 │ # │ Entidad     │ Descripción                                                                                                 │
 ├───┼─────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
 │ 1 │ Libro       │ título, ISBN, editorial, año, número páginas                                                                │
 ├───┼─────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
 │ 2 │ Autor       │ nombre, nacionalidad, biografía breve                                                                       │
 ├───┼─────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
 │ 3 │ Género      │ novela, ensayo, fantasy, ciencia ficción, historia...                                                       │
 ├───┼─────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
 │ 4 │ Ejemplar    │ (una copia física/digital) estado, fecha adquisición, precio, formato (tapa dura, bolsillo, ebook)          │
 ├───┼─────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
 │ 5 │ Lectura     │ (usuario × ejemplar) fecha inicio, fecha fin, páginas leídas, puntuación, estado (leyendo/terminada/dejada) │
 ├───┼─────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
 │ 6 │ Reseña      │ texto, puntuación, lectura asociada, fecha                                                                  │
 ├───┼─────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
 │ 7 │ Reto        │ nombre (ej: "50 libros en 2025"), objetivo, periodo                                                         │
 ├───┼─────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
 │ 8 │ Amigo/Grupo │ nombre, email, Discord — para compartir lecturas                                                            │
 └───┴─────────────┴─────────────────────────────────────────────────────────────────────────────────────────────────────────────┘

 Relaciones M:N con atributos:
 - Libro ↔ Autor → muchos autores por libro (coautores, traductores), atributo: rol (autor principal, coautor, traductor)
 - Lectura une Ejemplar ↔ Usuario con atributos: páginas leídas, fecha inicio, fecha fin, puntuación, estado

 Requisitos funcionales (12):
 1. Registrar un libro por ISBN (o manualmente)
 2. Asociar uno o varios autores (incluyendo traductores)
 3. Registrar un ejemplar nuevo comprado/prestado/regalado
 4. Marcar un libro como "leyendo" con seguimiento de páginas
 5. Completar lectura con fecha fin y puntuación (1-5)
 6. Escribir una reseña (texto libre) sobre una lectura
 7. Ver estadísticas: libros leídos en el año, páginas totales, media de puntuación, libros por género
 8. Crear y seguir un reto de lectura (ej: "Leer 24 libros en 2025")
 9. Buscar libros por autor/género/año
 10. Ver librería filtrada por estado (leyendo/pendiente/terminada)
 11. Ver amigos y qué están leyendo
 12. Consultar libros sin leer comprados hace más de 1 año

 Consultas ricas (12+):
 - SELECT: libros leídos por género con media de nota, retos de lectura, libros no leídos de >1 año, autores con más obras, librería por estado
 - INSERT: nueva lectura, nueva reseña, registro de reto
 - UPDATE: progreso de páginas, puntuación, fecha fin
 - DELETE: eliminar reseña, quitar de wishlist

 Mocks (6+):
 1. Dashboard (libros leídos este año, en curso, progreso de retos)
 2. Catálogo de librería (grid con portadas)
 3. Ficha de libro (autores, ejemplares, estado)
 4. Seguimiento de lectura (barra de progreso, fecha inicio/fin)
 5. Reseñas (lista con puntuaciones)
 6. Estadísticas (gráfico por género, media de notas)
