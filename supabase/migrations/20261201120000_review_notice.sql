-- Aviso de fotos nuevas por revisar (HU-14) y la confirmación de la revisión (la parte de HU-19
-- que el aviso necesita para desaparecer, CA4).
--
-- Hasta ahora nadie podía confirmar una revisión, así que todas las fotos analizadas estaban
-- pendientes y el aviso habría contado la galería entera. Se toman por revisadas las de antes de
-- este cambio: el aviso cuenta solo lo que se analice desde ahora (CA2). Se pueden seguir
-- corrigiendo desde el detalle de cada foto.
update public.foto
   set revisada_en = coalesce(analizada_en, now())
 where estado_analisis = 'listo'
   and revisada_en is null;

-- «Confirmar todo y salir» (HU-19): marca como revisadas las fotos analizadas que esperaban la
-- revisión y devuelve cuántas. Corre con los permisos de quien llama (security invoker): la RLS
-- de foto deja marcar solo las propias. Las que se analicen después vuelven a contar (CA4).
--
-- No cierra el escaneo de la galería (escaneo_galeria.finalizado_en): la importación lo usa
-- para retomar una importación a medias.
create or replace function public.confirmar_revision_etiquetas()
returns int
language sql
security invoker
set search_path = public
as $$
  with marcadas as (
    update foto
       set revisada_en = now()
     where estado_analisis = 'listo'
       and revisada_en is null
    returning 1
  )
  select count(*)::int from marcadas;
$$;

revoke execute on function public.confirmar_revision_etiquetas from public, anon;
grant execute on function public.confirmar_revision_etiquetas to authenticated;
