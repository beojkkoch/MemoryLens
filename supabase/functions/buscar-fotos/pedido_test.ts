// deno test --allow-env supabase/functions/buscar-fotos
import { assertEquals, assertThrows } from "jsr:@std/assert@1";
import { leerPedido, leerUmbral, MAX_PALABRAS, UMBRAL_POR_DEFECTO } from "./pedido.ts";
import { textoDePregunta } from "../analizar-fotos/gemini.ts";

Deno.test("lee la pregunta y sus palabras sin repetidas ni vacías", () => {
  assertEquals(
    leerPedido({ pregunta: "  factura del café ", palabras: ["factura", " cafe", "cafe", ""] }),
    { pregunta: "factura del café", palabras: ["factura", "cafe"] },
  );
});

Deno.test("sin palabras se busca solo por el sentido", () => {
  assertEquals(leerPedido({ pregunta: "mi perro" }), { pregunta: "mi perro", palabras: [] });
});

Deno.test("no acepta una pregunta vacía, larga o que no es texto", () => {
  assertThrows(() => leerPedido({ pregunta: "   " }));
  assertThrows(() => leerPedido({ pregunta: 3 }));
  assertThrows(() => leerPedido({ pregunta: "a".repeat(501) }));
  assertThrows(() => leerPedido(null));
  assertThrows(() => leerPedido({ pregunta: "perro", palabras: "perro" }));
  assertThrows(() => leerPedido({ pregunta: "perro", palabras: [1] }));
});

Deno.test("usa como mucho las palabras que manda la app", () => {
  const palabras = Array.from({ length: 12 }, (_, i) => `palabra${i}`);
  assertEquals(leerPedido({ pregunta: "x", palabras }).palabras.length, MAX_PALABRAS);
});

Deno.test("el umbral del secret solo vale entre 0 y 1", () => {
  assertEquals(leerUmbral("0.7"), 0.7);
  assertEquals(leerUmbral(undefined), UMBRAL_POR_DEFECTO);
  assertEquals(leerUmbral(""), UMBRAL_POR_DEFECTO);
  assertEquals(leerUmbral("alto"), UMBRAL_POR_DEFECTO);
  assertEquals(leerUmbral("1.5"), UMBRAL_POR_DEFECTO);
});

Deno.test("la pregunta va con el formato de búsqueda de Google", () => {
  assertEquals(
    textoDePregunta("  factura   del café "),
    "task: search result | query: factura del café",
  );
});
