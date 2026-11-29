-- «Confirmar todo y salir» (HU-19) marca solo las fotos que la revisión llegó a mostrar: las
-- analizadas hasta p_hasta, la hora de análisis de la más reciente que se vio al abrirla. Una foto
-- que se analiza mientras la persona revisa (por ejemplo, una de la cámara en segundo plano) sigue
-- pendiente, y el aviso de Recuerdos la cuenta (CA6). La hora la da el servidor (analizada_en),
-- así que el reloj del teléfono no influye.
--
-- Sin p_hasta marca todas las pendientes, como la versión anterior, así la app de antes sigue
-- funcionando.
drop function if exists public.confirmar_revision_etiquetas();

create function public.confirmar_revision_etiquetas(p_hasta timestamptz default null)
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
       and (p_hasta is null or analizada_en <= p_hasta)
    returning 1
  )
  select count(*)::int from marcadas;
$$;

revoke execute on function public.confirmar_revision_etiquetas from public, anon;
grant execute on function public.confirmar_revision_etiquetas to authenticated;
