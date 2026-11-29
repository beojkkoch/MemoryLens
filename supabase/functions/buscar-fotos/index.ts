// HU-21: busca las fotos de la persona que responden a una pregunta escrita con sus palabras.
// La pregunta se convierte en un embedding con el mismo modelo que las fotos y se compara con
// los de ellas en buscar_fotos_semanticas, que además da un bono a las palabras que aparecen
// en sus datos de ahora.
//
// Antes de buscar, recalcula el embedding de texto de las fotos cuyas etiquetas o datos
// cambió la persona (CA5), en la misma llamada a Gemini que la pregunta.
//
// Cuerpo: { "pregunta": "factura del café", "palabras": ["factura", "cafe"] }
// Respuesta 200: { "foto_ids": ["uuid", ...] }   (hasta 12, la más relevante primero)
// Respuesta 429: { "error": "ocupado", "reintentar_en": 30 }  (límite del plan gratuito)
// Respuesta 503: { "error": "no_disponible" }
//
// Usa el token de quien llama, así que la RLS deja buscar solo entre sus fotos (CA2).

import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";
import {
  embeddingsDeTextos,
  GeminiFallo,
  GeminiOcupado,
  textoDePregunta,
} from "../analizar-fotos/gemini.ts";
import { leerPedido, leerUmbral, MAX_FOTOS, type Pedido } from "./pedido.ts";

/** Fotos viejas que se recalculan por búsqueda, para no demorar la respuesta (CA6). */
const MAX_PENDIENTES = 20;

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "metodo" }, 405);

  const auth = req.headers.get("Authorization");
  if (!auth) return json({ error: "sin_sesion" }, 401);

  let pedido: Pedido;
  try {
    pedido = leerPedido(await req.json());
  } catch (e) {
    return json({ error: "pedido_invalido", detalle: String(e) }, 400);
  }

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_ANON_KEY")!,
    { global: { headers: { Authorization: auth } } },
  );

  try {
    return json({ foto_ids: await buscar(supabase, pedido) });
  } catch (e) {
    if (e instanceof GeminiOcupado) {
      return json({ error: "ocupado", reintentar_en: e.reintentarEnSegundos }, 429);
    }
    if (e instanceof GeminiFallo) {
      console.error(e);
      return json({ error: "no_disponible" }, 503);
    }
    console.error(e);
    return json({ error: "interno" }, 500);
  }
});

async function buscar(supabase: SupabaseClient, pedido: Pedido): Promise<string[]> {
  const { data: pendientes, error } = await supabase.rpc("textos_pendientes_busqueda", {
    p_limite: MAX_PENDIENTES,
  });
  if (error) throw error;
  const viejas = (pendientes ?? []) as { id: string; texto: string }[];

  const [pregunta, ...recalculados] = await embeddingsDeTextos([
    textoDePregunta(pedido.pregunta),
    ...viejas.map((v) => v.texto),
  ]);

  // Si alguna no se guarda sigue pendiente; la búsqueda no se detiene por eso, porque las
  // palabras ya cuentan sus etiquetas de ahora.
  const guardados = await Promise.allSettled(
    viejas.map((v, i) =>
      supabase.rpc("guardar_embedding_texto_foto", {
        p_foto_id: v.id,
        p_texto: v.texto,
        p_embedding: vector(recalculados[i]),
      }).then(({ error }) => {
        if (error) throw error;
      })
    ),
  );
  for (const g of guardados) {
    if (g.status === "rejected") console.error(g.reason);
  }

  const { data: filas, error: errorBusqueda } = await supabase.rpc(
    "buscar_fotos_semanticas",
    {
      p_embedding: vector(pregunta),
      p_palabras: pedido.palabras,
      p_limite: MAX_FOTOS,
      p_umbral: leerUmbral(Deno.env.get("BUSQUEDA_UMBRAL")),
    },
  );
  if (errorBusqueda) throw errorBusqueda;
  return ((filas ?? []) as { id: string }[]).map((f) => f.id);
}

/** pgvector lee el vector como texto "[0.1,0.2,...]". */
function vector(valores: number[]): string {
  return `[${valores.join(",")}]`;
}

function json(cuerpo: unknown, status = 200): Response {
  return new Response(JSON.stringify(cuerpo), {
    status,
    headers: { ...CORS, "Content-Type": "application/json" },
  });
}
