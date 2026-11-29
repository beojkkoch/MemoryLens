-- Búsqueda semántica (HU-21): la pregunta se convierte en un embedding (lo hace la Edge
-- Function buscar-fotos, que tiene la clave de Gemini) y se compara con los embeddings de las
-- fotos de la persona. Reemplaza a buscar_fotos_por_palabras, que queda como respaldo si
-- Gemini no responde.
--
-- El embedding de texto de una foto se calcula al analizarla (HU-08). Cuando la persona
-- corrige sus etiquetas (HU-17, HU-18) o sus datos (HU-30) queda viejo, así que se marca
-- como pendiente y la próxima búsqueda lo vuelve a calcular con los datos de ahora (CA5).

alter table public.foto
  add column embedding_texto_pendiente boolean not null default false;

comment on column public.foto.embedding_texto_pendiente is
  'El embedding de texto no refleja las etiquetas o los datos actuales; la próxima búsqueda lo recalcula (HU-21, CA5).';

create index foto_embedding_texto_pendiente_idx on public.foto(usuario_id)
  where embedding_texto_pendiente;

-- Las fotos con etiquetas que ya tocó la persona tienen un embedding de antes de sus cambios.
update public.foto f
   set embedding_texto_pendiente = true
 where f.embedding_texto is not null
   and exists (
     select 1 from public.foto_etiqueta fe where fe.foto_id = f.id and fe.confirmada
   );

-- El texto que representa a la foto en la búsqueda, con los datos de ahora. Es el mismo
-- formato que textoParaBuscar en la Edge Function analizar-fotos, el que recomienda Google
-- para los documentos de gemini-embedding-2.
create or replace function public.texto_para_buscar_foto(p_foto_id uuid)
returns text
language sql
stable
security invoker
set search_path = public
as $$
  select 'title: ' || coalesce(nullif(btrim(f.titulo), ''), 'none')
      || ' | text: ' || coalesce(btrim(f.texto_alt), '')
      || coalesce(' Categoría: ' || c.nombre || '.', '')
      || case when c.nombre = 'Factura'
              then coalesce(' Tipo de compra: ' || f.tipo_compra || '.', '')
                || coalesce(' Total: ' || trim_scale(f.monto)::text || ' ' || f.moneda || '.', '')
              else '' end
      || ' Etiquetas: ' || coalesce((
           select string_agg(e.nombre, ', ' order by fe.agregada_en, e.nombre)
             from foto_etiqueta fe
             join etiqueta e on e.id = fe.etiqueta_id
            where fe.foto_id = f.id
         ), '') || '.'
    from foto f
    left join categoria c on c.id = f.categoria_id
   where f.id = p_foto_id;
$$;

-- Marca el embedding de texto como pendiente cuando cambian los datos que lo forman. Si en
-- la misma escritura llega también un embedding nuevo (guardar_analisis_foto), ese ya los
-- incluye y la foto queda al día.
create or replace function public.marcar_embedding_texto_foto()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if (new.titulo, new.texto_alt, new.categoria_id, new.tipo_compra, new.monto, new.moneda)
     is distinct from
     (old.titulo, old.texto_alt, old.categoria_id, old.tipo_compra, old.monto, old.moneda) then
    new.embedding_texto_pendiente :=
      new.embedding_texto is not distinct from old.embedding_texto
      and new.embedding_texto is not null;
  end if;
  return new;
end;
$$;

create trigger foto_marcar_embedding_texto
  before update on public.foto
  for each row execute function public.marcar_embedding_texto_foto();

-- Lo mismo cuando la foto gana, pierde o cambia una etiqueta. Las etiquetas que escribe el
-- análisis van en la misma transacción que su embedding (analizada_en = now()), así que no
-- la marcan.
create or replace function public.marcar_embedding_texto_etiqueta()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  update foto
     set embedding_texto_pendiente = true
   where id = coalesce(new.foto_id, old.foto_id)
     and embedding_texto is not null
     and not embedding_texto_pendiente
     and analizada_en is distinct from now();
  return null;
end;
$$;

create trigger foto_etiqueta_marcar_embedding_texto
  after insert or update or delete on public.foto_etiqueta
  for each row execute function public.marcar_embedding_texto_etiqueta();

-- Hasta p_limite fotos de la persona con el embedding de texto pendiente, con su texto de
-- ahora. La RLS de foto deja ver solo las propias.
create or replace function public.textos_pendientes_busqueda(p_limite int default 20)
returns table (id uuid, texto text)
language sql
stable
security invoker
set search_path = public
as $$
  select f.id, texto_para_buscar_foto(f.id)
    from foto f
   where f.embedding_texto_pendiente
   order by f.analizada_en desc nulls last, f.id
   limit least(greatest(coalesce(p_limite, 20), 1), 50);
$$;

-- Guarda el embedding recalculado. Solo deja la foto al día si su texto sigue siendo el que
-- se usó: si la persona la cambió mientras tanto, queda pendiente para la próxima búsqueda.
create or replace function public.guardar_embedding_texto_foto(
  p_foto_id uuid,
  p_texto text,
  p_embedding extensions.vector(768)
) returns void
language plpgsql
security invoker
set search_path = public, extensions
as $$
begin
  update foto
     set embedding_texto = p_embedding,
         embedding_texto_pendiente = texto_para_buscar_foto(p_foto_id) is distinct from p_texto
   where id = p_foto_id;
end;
$$;

-- Las fotos analizadas de la persona que responden a una pregunta, la más relevante primero
-- (CA4). Corre con los permisos de quien llama (security invoker): la RLS de foto deja ver solo
-- las propias (CA2).
--
-- La relevancia junta dos cosas:
-- * La semántica (CA1): la similitud de coseno de la pregunta con el embedding de texto
--   (título, descripción, categoría, datos de factura y etiquetas) o con el de la imagen (el
--   contenido), la que sea mayor.
-- * Las palabras de la pregunta que aparecen en los datos de ahora: título, descripción,
--   categoría, tipo de compra y etiquetas, incluidas las corregidas aunque su embedding siga
--   pendiente (CA5). Da un bono proporcional a cuántas palabras coinciden, así «factura del
--   café» pone primero la factura de la cafetería, que tiene las dos, antes que otra foto de
--   café o de la cafetería, que tiene una (CA3).
--
-- Una foto entra si su similitud llega a p_umbral o si tiene alguna de las palabras: nunca se
-- devuelven fotos sin relación con la pregunta solo por llenar los 12 puestos.
create or replace function public.buscar_fotos_semanticas(
  p_embedding extensions.vector(768),
  p_palabras text[] default '{}',
  p_limite int default 12,
  p_umbral double precision default 0.55
) returns table (id uuid, relevancia double precision)
language sql
stable
security invoker
set search_path = public, extensions
as $$
  with palabras as (
    select distinct translate(lower(btrim(w)), 'áéíóúüñ', 'aeiouun') as palabra
      from unnest(coalesce(p_palabras, '{}')) as w
     where btrim(w) <> ''
  ),
  candidatas as (
    select f.id,
           f.fecha_captura,
           greatest(
             coalesce(1 - (f.embedding_texto <=> p_embedding), 0),
             coalesce(1 - (f.embedding_imagen <=> p_embedding), 0)
           ) as semantica,
           (select count(*) from palabras p where strpos(h.texto, p.palabra) > 0) as coincidencias
      from foto f
      left join categoria c on c.id = f.categoria_id
      cross join lateral (
        select translate(
          lower(
            coalesce(f.titulo, '') || ' ' || coalesce(f.texto_alt, '') || ' '
            || coalesce(f.tipo_compra, '') || ' ' || coalesce(c.nombre, '') || ' '
            || coalesce((
              select string_agg(e.nombre, ' ')
                from foto_etiqueta fe
                join etiqueta e on e.id = fe.etiqueta_id
               where fe.foto_id = f.id
            ), '')
          ),
          'áéíóúüñ', 'aeiouun'
        ) as texto
      ) h
     where f.estado_analisis = 'listo'
  )
  select c.id,
         c.semantica
           + 0.3 * c.coincidencias / greatest((select count(*) from palabras), 1)
           as relevancia
    from candidatas c
   where c.semantica >= p_umbral or c.coincidencias > 0
   order by relevancia desc, c.fecha_captura desc nulls last, c.id
   limit least(greatest(coalesce(p_limite, 12), 1), 12);
$$;

revoke execute on function public.texto_para_buscar_foto from public, anon;
revoke execute on function public.textos_pendientes_busqueda from public, anon;
revoke execute on function public.guardar_embedding_texto_foto from public, anon;
revoke execute on function public.buscar_fotos_semanticas from public, anon;
grant execute on function public.texto_para_buscar_foto to authenticated;
grant execute on function public.textos_pendientes_busqueda to authenticated;
grant execute on function public.guardar_embedding_texto_foto to authenticated;
grant execute on function public.buscar_fotos_semanticas to authenticated;
