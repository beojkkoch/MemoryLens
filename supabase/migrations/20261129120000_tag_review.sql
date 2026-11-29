-- Revisión de etiquetas (HU-16): saber qué fotos analizadas esperan que la persona revise sus
-- etiquetas. Una foto ya analizada (estado_analisis = 'listo') con revisada_en en null está
-- pendiente de revisión; «Confirmar todo y salir» (HU-19) la marca con la hora de la revisión.
--
-- Las fotos analizadas antes de esta migración quedan pendientes: el escaneo de la galería ya
-- terminaba con la revisión de etiquetas (escaneo_galeria.finalizado_en), que hasta ahora no
-- tenía pantalla.

alter table public.foto
  add column revisada_en timestamptz;

comment on column public.foto.revisada_en is
  'Cuándo la persona confirmó las etiquetas de la foto (HU-19). Null si aún no las revisa (HU-16).';

-- La revisión cuenta y lista las pendientes de cada persona, las más recientes primero.
create index foto_pendiente_revision_idx on public.foto(usuario_id, analizada_en desc)
  where estado_analisis = 'listo' and revisada_en is null;
