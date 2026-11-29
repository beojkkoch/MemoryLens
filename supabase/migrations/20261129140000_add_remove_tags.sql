-- Agregar y eliminar etiquetas en la revisión (HU-18). Como en HU-17, etiqueta es un catálogo
-- compartido: agregar o quitar solo toca el vínculo de esa foto en foto_etiqueta.

-- Orden de las etiquetas de una foto: la etiqueta que agrega la persona va al final (CA2),
-- también al volver a abrir la revisión. Las que ya existían quedan con la misma hora, así que
-- entre ellas se ordenan por nombre, como hasta ahora.
alter table public.foto_etiqueta
  add column agregada_en timestamptz not null default now();

comment on column public.foto_etiqueta.agregada_en is
  'Cuándo se puso la etiqueta en la foto; ordena los chips de la revisión (HU-18, CA2).';

-- Cuántas etiquetas ve la persona en una foto. El tipo de compra de una factura también se
-- guarda como etiqueta para buscarlo, pero se muestra en el chip de la factura, así que no
-- cuenta para el máximo (CA4).
create or replace function public.contar_etiquetas_visibles_foto(p_foto_id uuid)
returns int
language sql
stable
security invoker
set search_path = public
as $$
  select count(*)::int
    from foto_etiqueta fe
    join etiqueta e on e.id = fe.etiqueta_id
    join foto f on f.id = fe.foto_id
    left join categoria c on c.id = f.categoria_id
   where fe.foto_id = p_foto_id
     and not (
       c.nombre is not distinct from 'Factura'
       and f.tipo_compra is not null
       and e.nombre = lower(btrim(f.tipo_compra))
     );
$$;

-- Agrega una etiqueta a una foto, ya confirmada porque la escribió la persona, y devuelve el
-- nombre guardado. Se escribe como en guardar_analisis_foto: en minúsculas y sin espacios de
-- más. No se acepta una vacía, una que la foto ya tenga sin importar mayúsculas (CA3) ni más
-- de 10 por foto (CA4). Corre con los permisos de quien llama (security invoker): la RLS
-- impide tocar fotos ajenas.
create or replace function public.agregar_etiqueta_foto(
  p_foto_id uuid,
  p_nombre text
) returns text
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_nombre text := lower(regexp_replace(btrim(coalesce(p_nombre, '')), '\s+', ' ', 'g'));
  v_etiqueta_id int;
begin
  if char_length(v_nombre) not between 1 and 50 then
    raise exception 'Etiqueta % no válida', p_nombre using errcode = '22023';
  end if;

  if not exists (select 1 from foto where id = p_foto_id) then
    raise exception 'Foto % no encontrada', p_foto_id using errcode = 'P0002';
  end if;

  if exists (
    select 1
      from foto_etiqueta fe
      join etiqueta e on e.id = fe.etiqueta_id
     where fe.foto_id = p_foto_id and e.nombre = v_nombre
  ) then
    raise exception 'La foto % ya tiene la etiqueta %', p_foto_id, v_nombre
      using errcode = '23505';
  end if;

  if contar_etiquetas_visibles_foto(p_foto_id) >= 10 then
    raise exception 'La foto % ya tiene 10 etiquetas', p_foto_id using errcode = '23514';
  end if;

  insert into etiqueta (nombre)
  values (v_nombre)
  on conflict (nombre) do nothing;
  select id into v_etiqueta_id from etiqueta where nombre = v_nombre;

  insert into foto_etiqueta (foto_id, etiqueta_id, confirmada)
  values (p_foto_id, v_etiqueta_id, true);

  return v_nombre;
end;
$$;

-- Quita una etiqueta de una foto (CA5); la etiqueta sigue en el catálogo y en las demás
-- fotos. Si la foto ya no la tenía no hace nada, así repetirlo no falla. Una foto puede
-- quedarse sin etiquetas (CA7).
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
     and e.nombre = lower(regexp_replace(btrim(coalesce(p_nombre, '')), '\s+', ' ', 'g'));
$$;

-- La misma función de HU-17, pero la etiqueta editada conserva su lugar (agregada_en), así no
-- se va al final al volver a abrir la revisión.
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
  v_agregada_en timestamptz;
  v_nueva_id int;
begin
  if char_length(v_nueva) not between 1 and 50 then
    raise exception 'Etiqueta % no válida', p_nueva using errcode = '22023';
  end if;

  select e.id, fe.agregada_en into v_anterior_id, v_agregada_en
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

  insert into foto_etiqueta (foto_id, etiqueta_id, confirmada, agregada_en)
  values (p_foto_id, v_nueva_id, true, v_agregada_en);

  return v_nueva;
end;
$$;

revoke execute on function public.contar_etiquetas_visibles_foto from public, anon;
revoke execute on function public.agregar_etiqueta_foto from public, anon;
revoke execute on function public.quitar_etiqueta_foto from public, anon;
grant execute on function public.contar_etiquetas_visibles_foto to authenticated;
grant execute on function public.agregar_etiqueta_foto to authenticated;
grant execute on function public.quitar_etiqueta_foto to authenticated;
