-- Arreglo de quitar_etiqueta_foto (HU-18): juntaba los espacios del nombre antes de buscarlo,
-- pero el análisis guarda las etiquetas solo en minúsculas y sin espacios en los extremos. Una
-- etiqueta de la IA con dos espacios seguidos («café  con leche») no se encontraba, la función
-- no borraba nada y, como no avisa, la app creía que sí. Ahora la busca escrita como llega y
-- también con los espacios juntos, igual que cambiar_etiqueta_foto encuentra la anterior.
-- create or replace conserva los permisos de la función.
create or replace function public.quitar_etiqueta_foto(
  p_foto_id uuid,
  p_nombre text
) returns void
language sql
security invoker
set search_path = public
as $$
  delete from foto_etiqueta fe
   using etiqueta e
   where fe.foto_id = p_foto_id
     and fe.etiqueta_id = e.id
     and e.nombre in (
       lower(btrim(coalesce(p_nombre, ''))),
       lower(regexp_replace(btrim(coalesce(p_nombre, '')), '\s+', ' ', 'g'))
     );
$$;
