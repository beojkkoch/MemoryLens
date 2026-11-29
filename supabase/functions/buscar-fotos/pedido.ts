// Lo que la app manda a buscar-fotos, ya revisado. Separado del servidor para probarlo.

/** Más largo que esto no es una pregunta para buscar fotos. */
export const MAX_PREGUNTA = 500;

/** Las mismas que usa la app (SupabasePhotoSearchDataSource.maxTerms). */
export const MAX_PALABRAS = 8;

/** Resultados como máximo (CA4). */
export const MAX_FOTOS = 12;

/**
 * Similitud mínima para que una foto sin ninguna de las palabras entre en los resultados. Se
 * ajusta sin tocar código con el secret BUSQUEDA_UMBRAL.
 */
export const UMBRAL_POR_DEFECTO = 0.55;

export interface Pedido {
  pregunta: string;
  palabras: string[];
}

export function leerPedido(cuerpo: unknown): Pedido {
  const { pregunta, palabras } = (cuerpo ?? {}) as { pregunta?: unknown; palabras?: unknown };
  if (typeof pregunta !== "string" || !pregunta.trim()) {
    throw new Error("pregunta debe ser un texto");
  }
  if (pregunta.length > MAX_PREGUNTA) {
    throw new Error(`pregunta debe tener hasta ${MAX_PREGUNTA} caracteres`);
  }
  const lista = palabras ?? [];
  if (!Array.isArray(lista) || !lista.every((p) => typeof p === "string")) {
    throw new Error("palabras debe ser una lista de textos");
  }
  return {
    pregunta: pregunta.trim(),
    palabras: [...new Set(lista.map((p) => p.trim().slice(0, 50)).filter((p) => p))]
      .slice(0, MAX_PALABRAS),
  };
}

/** El umbral del secret, si es un número entre 0 y 1. */
export function leerUmbral(valor: string | undefined): number {
  const umbral = Number(valor);
  return valor && Number.isFinite(umbral) && umbral >= 0 && umbral <= 1
    ? umbral
    : UMBRAL_POR_DEFECTO;
}
