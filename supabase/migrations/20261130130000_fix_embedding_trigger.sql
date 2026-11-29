-- Arreglo de 20261130120000_semantic_search.sql: el trigger compara embeddings y el operador =
-- de pgvector está en el esquema extensions, que faltaba en su search_path. Sin él, toda
-- escritura que cambiara los datos de una foto fallaba, entre ellas guardar_analisis_foto y
-- guardar_correccion_foto.
create or replace function public.marcar_embedding_texto_foto()
returns trigger
language plpgsql
set search_path = public, extensions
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
