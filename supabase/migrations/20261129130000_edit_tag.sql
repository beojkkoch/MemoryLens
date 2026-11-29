-- Editar una etiqueta en la revisión (HU-17). etiqueta es un catálogo compartido, así que
-- editar no la renombra (cambiaría la de todas las fotos de todas las personas): reemplaza el
-- vínculo de esa foto por el de la etiqueta nueva, ya confirmada porque la escribió la persona.
-- La búsqueda lee foto_etiqueta, así que usa la etiqueta editada de inmediato (CA4).

-- Cambia la etiqueta p_anterior de una foto por p_nueva, todo o nada, y devuelve el nombre
-- guardado. Corre con los permisos de quien llama (security invoker): la RLS de foto y
-- foto_etiqueta impide tocar fotos ajenas.
--
-- Las etiquetas se escriben como en guardar_analisis_foto: en minúsculas y sin espacios de
-- más. No se acepta una vacía (CA3) ni una que la foto ya tenga (HU-18, CA3).
create or replace function public.cambiar_etiqueta_foto(
  p_foto_id uuid,
  p_anterior text,
  p_nueva text
) returns text
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_anterior text := lower(btrim(coalesce(p_anterior, '')));
  v_nueva text := lower(regexp_replace(btrim(coalesce(p_nueva, '')), '\s+', ' ', 'g'));
  v_anterior_id int;
  v_nueva_id int;
begin
  if char_length(v_nueva) not between 1 and 50 then
    raise exception 'Etiqueta % no válida', p_nueva using errcode = '22023';
  end if;

  select e.id into v_anterior_id
    from foto_etiqueta fe
    join etiqueta e on e.id = fe.etiqueta_id
   where fe.foto_id = p_foto_id and e.nombre = v_anterior;
  if v_anterior_id is null then
    raise exception 'La foto % no tiene la etiqueta %', p_foto_id, p_anterior
      using errcode = 'P0002';
  end if;

  if v_nueva = v_anterior then
    return v_nueva;
  end if;

  if exists (
    select 1
      from foto_etiqueta fe
      join etiqueta e on e.id = fe.etiqueta_id
     where fe.foto_id = p_foto_id and e.nombre = v_nueva
  ) then
    raise exception 'La foto % ya tiene la etiqueta %', p_foto_id, v_nueva
      using errcode = '23505';
  end if;

  insert into etiqueta (nombre)
  values (v_nueva)
  on conflict (nombre) do nothing;
  select id into v_nueva_id from etiqueta where nombre = v_nueva;

  delete from foto_etiqueta
   where foto_id = p_foto_id and etiqueta_id = v_anterior_id;

  insert into foto_etiqueta (foto_id, etiqueta_id, confirmada)
  values (p_foto_id, v_nueva_id, true);

  return v_nueva;
end;
$$;

revoke execute on function public.cambiar_etiqueta_foto from public, anon;
grant execute on function public.cambiar_etiqueta_foto to authenticated;
