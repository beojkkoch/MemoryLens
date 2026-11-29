# MemoryLens
Proyecto Apps Moviles

Aplicación móvil que funciona como una memoria inteligente para el dispositivo. Su objetivo es analizar la galería de fotos del usuario para extraer, verificar y organizar información clave contenida en las imágenes, a partir de peticiones o consultas puntuales en lenguaje natural.

## Cómo correrlo

El proyecto de Flutter está en la raíz del repositorio:

```bash
flutter pub get
flutter run
```

La `Project URL` y la `publishable key` de Supabase están en `lib/main.dart`.

## Guía rápida para probar la app

### Requisitos

- **Android o iOS** (dispositivo real o emulador) con algunas fotos en la galería. Los flujos de galería, importación, análisis y cámara solo funcionan en móvil: en web y escritorio no hay permiso de fotos ni de cámara y la app lo avisa. Para la cámara conviene un dispositivo real; el emulador muestra una imagen de prueba.
- Para que el análisis muestre datos de factura, conviene tener en la galería al menos **una foto de un recibo o factura** con el total visible, además de fotos de comida, lugares, mascotas, etc.
- Conexión a internet (Supabase y la IA corren en la nube; el proyecto ya está desplegado, no hay que configurar nada).

### Cuenta de prueba

Ya confirmada y con fotos analizadas, para entrar sin registrarse:

| Correo | Contraseña |
|---|---|
| `<jhondoetitor@gmail.com>` | `<Contrasena@123>` |

Para crear una cuenta propia: **Regístrate** → llena los dos pasos (la contraseña debe tener al menos 6 caracteres) → abre el enlace que llega al correo **desde el mismo teléfono** (abre la app con `memorylens://login-callback/`) → **Ir a iniciar sesión**. Sin confirmar el correo el login responde *«Confirma tu correo antes de iniciar sesión»*.

### Recorrido sugerido

1. **Bienvenida** → **Continuar con correo electrónico** → inicia sesión con la cuenta de prueba.
2. **Recuerdos**: las fotos analizadas agrupadas por día (*«Hoy»*, *«Ayer»*, fechas). Desplázate hacia abajo para cargar más.
3. Toca una foto → **Detalle**: título, descripción, fecha y categoría escritos por la IA. Abre una **factura** para ver *Tipo de compra* y *Monto total*.
4. En el detalle cambia la categoría o el monto y toca **Hecho**; al volver a abrir la foto se ve lo corregido.
5. Toma o descarga una foto nueva en el teléfono y vuelve a la app: aparece *«Analizando N fotos nuevas…»* y luego *«N nuevas fotos analizadas.»*. Toca el aviso (o **Revisar etiquetas**) para ver las fotos pendientes de revisión con sus etiquetas, y **Confirmar todo y salir**: el aviso desaparece hasta que se analicen fotos nuevas.
6. Botón **Buscar con IA** → escribe *«factura del café»* y envía: ves *«Pensando…»* y luego las fotos que coinciden. Abre una con un toque. Prueba **+** (nueva conversación) y el botón de conversaciones (panel *«Búsquedas»*) para abrir o eliminar las anteriores.
7. Botón de **cámara** (junto a **Buscar con IA**) → **Permitir** → la vista previa en vivo con el marco de enfoque. Prueba **Cambiar cámara** y cierra con la **X** o con el botón de volver del dispositivo.
8. Ícono de persona → **Mi perfil** → **Cerrar sesión**.
9. Con una **cuenta nueva** (sin fotos): **Permitir acceso a la galería** → **Permitir** en la ventana de la app y en la del sistema → **Analizando** muestra el progreso de importación y análisis → al llegar al 100 % abre **Recuerdos**.

Para probar errores: activa el modo avión en cualquier pantalla (aparece *«Sin conexión»*, y Analizando espera y sigue solo al volver la red), o niega el permiso de fotos en el paso 9 (aparece el mensaje y, si queda bloqueado, **Abrir ajustes**). Para la cámara, niega el permiso en el paso 7 (aparece *«Memory Lens necesita la cámara para tomar fotos»*; niégalo dos veces en Android para que quede bloqueado y aparezca **Abrir ajustes**).

## Cómo navegar la app

La app tiene **un solo tipo de usuario**: la persona dueña de la galería. 

```text
Bienvenida ──► Registro (paso 1 → paso 2) ──► Confirma tu correo ──► Iniciar sesión ──► Recuerdos ──► Analizando
     │                                                                    ▲                │
     └──────────────── Continuar con correo electrónico ─────────────────┘                ├──► Cámara
     ▲                                                                                     ▼
     │                                                                                 Mi perfil
     └─────────────────────────────── Cerrar sesión ◄────────────────────────────────────┘
```

### 1. Bienvenida

Pantalla inicial con el logo de Memory Lens AI.

- **Regístrate**: abre el registro (cuenta nueva).
- **Continuar con correo electrónico**: abre el inicio de sesión (cuenta existente).

### 2. Registro (2 pasos)

**Paso 1 de 2 – Cuenta.** Llena nombre completo, correo, contraseña, confirmar contraseña y ciudad, y toca **Continuar**. El formulario no avanza si:

- falta algún campo,
- el correo no es válido,
- la contraseña tiene menos de 6 caracteres,
- las contraseñas no coinciden.

**Paso 2 de 2 – Caracterización.** Escribe tu profesión u ocupación y elige **al menos un interés** del catálogo. También puedes escribir uno nuevo en *Agrega otro interés* y tocar **+**. Toca **Comenzar** para crear la cuenta.

Si el correo ya está registrado, la app muestra *"Ya existe una cuenta con ese correo"*.

### 3. Confirma tu correo

Supabase envía un enlace de confirmación al correo registrado. Ábrelo:

- **Web:** el enlace vuelve a `http://localhost:3000/`, así que la app debe estar corriendo en ese puerto.
- **Android/iOS:** el enlace abre la app con `memorylens://login-callback/`.

Despues de confirmar toca **Ir a iniciar sesión**.

### 4. Iniciar sesión

Escribe correo y contraseña y toca **Entrar**. Si todo va bien se abre **Recuerdos**. Mensajes posibles:

- *"Correo o contraseña incorrectos"*.
- *"Confirma tu correo antes de iniciar sesión"*: aún no se abrió el enlace del paso 3.


### 5. Recuerdos

Es la pantalla principal. Arriba a la derecha el icono de persona abre **Mi perfil**. Abajo a la derecha hay dos botones flotantes (HU-13): el de **cámara** (*«Abrir cámara»*) abre la [cámara](#11-cámara), y **Buscar con IA** abre el [chat de búsqueda](#9-búsqueda-con-ia-chat) en su conversación más reciente. Los botones quedan visibles al desplazarse, y la cuadrícula deja espacio debajo de la última fila para que no la tapen.

- **Sin fotos todavía:** muestra *«Sin conectar»*, el contador *«0 fotos»*, *«Aún no tienes recuerdos»* y el botón **Permitir acceso a la galería**. Si la persona ya tiene fotos guardadas, esta invitación no aparece.
- **Línea de tiempo (HU-12):** las fotos ya analizadas se ven en una cuadrícula de 3 columnas con miniaturas cuadradas, agrupadas por el día en que se tomaron (`fecha_captura`, no la fecha de importación): *«Hoy»*, *«Ayer»* y luego fechas como *«15 jun 2024»*, del día más reciente al más antiguo, y dentro de cada día de la más reciente a la más antigua. Las fotos sin fecha van al final en *«Sin fecha»*. Bajo el título *«Recuerdos»* aparece el mes de la foto más reciente (*«Junio 2024»*), y a la derecha el total de fotos analizadas (*«128 fotos»*, *«1 foto»*), que se actualiza cuando termina el análisis de fotos nuevas.
  - Las miniaturas salen del bucket privado con URLs firmadas que duran 24 h. Cada página firma solo sus propias fotos, en una sola llamada.
  - **Carga por partes (HU-15):** al abrir Recuerdos solo llegan las 60 fotos más recientes (`GetMemoriesUseCase.pageSize`), junto con el total y el conteo de analizadas, pedidos en paralelo. A unos 800 px del final se pide la página siguiente sin frenar el desplazamiento, y mientras llega se ve un indicador al final. Solo se construyen las miniaturas cercanas a la pantalla, y siempre son miniaturas de 400 px, nunca la foto original. Si una página falla, lo ya cargado se queda y el siguiente desplazamiento vuelve a intentarlo. Cuando termina el análisis de fotos nuevas (HU-11) se piden las fotos analizadas en esa corrida (por `foto.analizada_en`, con una hora de margen por si el reloj del teléfono no coincide con el del servidor) que caen dentro de lo ya cargado, y cada una aparece bajo su día aunque se haya tomado hace años. Las más antiguas que lo cargado llegan con las páginas siguientes. No se pierde nada de lo cargado, así la cuadrícula no salta al inicio.
  - Mientras carga se ven cuadros grises. Si la carga falla aparece **Reintentar**, y una miniatura que no carga se ve como un cuadro gris con un ícono de imagen.
  - Cada miniatura se anuncia como *«Abrir [título]»*. Al tocarla se abre el **Detalle de foto** (`/foto`, con el id de la foto como argumento), y al volver la cuadrícula sigue en la misma posición.
  - Si no hay ninguna foto analizada no se muestra una cuadrícula vacía sino la galería vacía.
- **Conectar la galería** necesita dos permisos, y sin ambos la app no lee ninguna foto:
  1. Ventana propia *«Memory Lens quiere acceder a tus fotos»* con **No permitir** y **Permitir**. **No permitir** la cierra y deja todo como estaba: la app no vuelve a preguntar por su cuenta.
  2. Con **Permitir** se pide el permiso del sistema. Si lo concede, se abre **Analizando**.
- **Si el sistema dice que no:** aparece *«Sin acceso a tus fotos no hay recuerdos para analizar»* y el botón sigue disponible para intentarlo otra vez. Si el sistema ya no vuelve a preguntar (permiso bloqueado) el mensaje trae **Abrir ajustes**; al volver de los ajustes con el permiso activado la app sigue a **Analizando**.

- **Importación a medias:** si la app se cierra mientras importa, al abrir Recuerdos con el permiso aún activo vuelve sola a **Analizando** y continúa. No vuelve a preguntar nada.
- **Fotos nuevas (HU-11):** con la galería ya conectada, cada vez que se abre Recuerdos o la app vuelve al frente se comparan las fotos del dispositivo con las ya importadas (`CountNewPhotosUseCase`). Si hay nuevas, se importan y analizan ahí mismo, sin pasar por **Analizando**, con los mismos pasos de HU-07 y HU-08 (`ImportNewPhotosUseCase`): no se resube ni se reanaliza nada ya procesado. Mientras tanto se ve *«Analizando N fotos nuevas…»*, y al terminar aparece el aviso de fotos por revisar (HU-14, abajo). Solo cuentan las fotos que la IA sí describió. Sin fotos nuevas no aparece nada, y si la persona retiró el permiso en el sistema la galería ni se lee. Si se corta la conexión, lo hecho queda guardado y la siguiente apertura sigue.
- **Aviso de fotos por revisar (HU-14):** sobre la cuadrícula aparece *«N nuevas fotos analizadas. Revisar etiquetas»*. N son las fotos analizadas que esperan la revisión de sus etiquetas, contadas en la cuenta (`foto.revisada_en` en null), no el total de la galería: cuenta tanto las de la galería como las de la cámara. Tocar el aviso o **Revisar etiquetas** abre la [revisión](#10-revisar-etiquetas). El aviso no tiene botón para cerrarlo: desaparece cuando la persona confirma la revisión con **Confirmar todo y salir**, y no vuelve hasta que se analicen fotos nuevas. El conteo se vuelve a leer al abrir Recuerdos, al volver a la app (por si se confirmó en otro dispositivo), al terminar un análisis y al volver de la revisión. Sin fotos pendientes no se muestra; si no se puede leer el conteo, Recuerdos funciona igual. Las fotos analizadas antes de este cambio se dieron por revisadas, porque hasta entonces no había cómo confirmar la revisión.

La app solo pide fotos con `permission_handler`, aislado en `GalleryPermissionDataSource`: en Android 13 o superior usa `READ_MEDIA_IMAGES`, en Android 12 o inferior el permiso de almacenamiento y en iOS `NSPhotoLibraryUsageDescription`. En iOS, si la persona elige solo algunas fotos (acceso limitado) cuenta como permiso concedido. En web y escritorio no hay permiso de fotos y se muestra un aviso.

### 6. Analizando

Importa las fotos de la galería a tu espacio en Memory Lens (HU-07):

- **Lee** la lista de fotos del dispositivo con su fecha de captura y guarda cuántas hay (`escaneo_galeria.total_fotos`) antes de subir la primera, para mostrarlo en el progreso.
- **Sube** cada foto como copia JPEG (lado largo hasta 2560 px) más una miniatura de 400 px al bucket privado `fotos`, en `<usuario>/<foto>.jpg` y `<usuario>/thumbs/<foto>.jpg`. La ruta solo depende de la persona y de la foto, así que repetir una subida reemplaza el archivo y no lo duplica.
- **No resube** las que ya están: la fila en `foto` (con su `asset_id`) marca la foto como importada, y cada corrida solo toma las que faltan.
- **Sin conexión:** muestra *«Esperando conexión»* y sigue sola donde quedó cuando vuelve la red. Si tras varios intentos seguidos no entra ninguna foto (por ejemplo, wifi sin internet) muestra el error con **Reintentar**.
- **Fotos que no se pueden leer** (borradas durante la importación, o en la nube sin descargar) se omiten y no detienen al resto.
- **Después la IA describe cada foto** (HU-08), con el título *«Analizando tu galería…»*. Gemini escribe en español un **título**, una **categoría** del catálogo (Factura, Comida, Lugar, Viaje, Mascotas, Personas, Arte, Trabajo), entre 3 y 8 **etiquetas** y una descripción corta (`foto.texto_alt`). Las etiquetas entran a `foto_etiqueta` con `confirmada = false`.
- **Facturas (HU-09):** si la foto queda en **Factura**, la misma llamada lee el **tipo de compra** (por ejemplo *Cafetería*), el **monto total** y su **moneda** (código ISO, como `COP` o `USD`), y los guarda en `foto.tipo_compra`, `foto.monto` y `foto.moneda`. Si el símbolo es solo «$», la IA usa la ciudad del perfil para saber de qué país es. Lo que no se lee con claridad queda vacío: monto y moneda van juntos o no van, y una foto que no es factura nunca los tiene (la función SQL lo hace cumplir). El tipo de compra también entra como etiqueta y en el texto de la búsqueda. Para mostrarlos, `InvoiceDetails.label()` arma el chip *«Factura · Cafetería · $23.10»* y `Money.format()` da el monto con el formato de su moneda (`$23.10`, `$23.100`, `€1.234,50`).
- **Embeddings para la búsqueda (HU-21):** cada foto guarda dos vectores de 768 dimensiones de `gemini-embedding-2`, uno de la imagen (`embedding_imagen`) y otro de su texto (`embedding_texto`). Los dos están en el mismo espacio, así que una consulta en texto se compara con ambos.
- **No se paga dos veces:** `foto.estado_analisis` (`pendiente`, `listo`, `error`) marca lo que ya se hizo. Cada corrida solo envía las pendientes, 4 por llamada y 2 llamadas a la vez (128 fotos son 32 llamadas, unos 3 a 4 minutos).
- **Límite del plan gratuito:** si Gemini pide esperar, la app espera lo que indica y repite la llamada, hasta 4 veces. Si sigue ocupado, muestra el error con **Reintentar**. Sin conexión hace lo mismo que la importación: *«Esperando conexión»* y sigue sola.
- **Reintentos (HU-10):** si la IA no logra describir una foto, o una llamada falla por un error del servidor, la foto se reintenta sola hasta **3 veces**. La cuenta vive en `foto.intentos_analisis`, así que se respeta aunque la app se cierre. Una foto que sigue fallando queda en `error` (*«No analizada»*) y no frena al resto. Una foto que ya no está en el bucket pasa a `error` de una vez. Perder la conexión o un Gemini que sigue ocupado no gasta intentos: el análisis espera.
- **Reintentar las no analizadas (HU-10):** si al terminar quedan fotos *«No analizadas»*, la pantalla no salta sola a Recuerdos: ofrece **Reintentar**, que las devuelve a la cola con sus 3 intentos (`reintentar_fotos_no_analizadas`) y analiza solo esas, o **Ver mis recuerdos**. Si todas salen bien, abre Recuerdos como siempre.
- **Progreso real (HU-10):** un anillo con el porcentaje, *«Analizadas X de N fotos»* y, si las hay, *«N fotos no analizadas»*. El porcentaje cuenta las fotos procesadas, analizadas o no, y solo llega a 100 % cuando no queda ninguna en cola. Los números cambian cada vez que termina una llamada a la IA, no con una animación, y además cada 4 s se vuelven a leer los conteos guardados en la cuenta, así la pantalla nunca pasa más de 5 s sin novedades aunque una llamada tarde. Mientras importa, el mismo anillo muestra *«Preparadas X de N fotos»*.
- **A medias:** si la app se cierra durante el análisis, Recuerdos vuelve sola a **Analizando**, igual que con una importación pendiente, y el anillo arranca desde lo que ya está guardado.
- **Al llegar al 100 %** la pantalla muestra *«¡Listo!»* un momento y abre **Recuerdos** sola.

Las fotos originales del teléfono solo se leen: nada del feature puede modificarlas ni borrarlas, y un test lo vigila.

La clave de la IA nunca está en la app. La Edge Function `analizar-fotos` (`supabase/functions/analizar-fotos`) recibe hasta 4 ids, baja las fotos del bucket con el token de la persona (la RLS aplica), llama a Gemini y guarda todo con la función SQL `guardar_analisis_foto`. Plan gratuito de Google AI Studio: Google puede usar lo que se envía para mejorar sus productos.

### 7. Detalle de foto

Se abre desde Recuerdos y desde las respuestas del chat, con el id de la foto (HU-28):

- Arriba, la foto en grande ocupa cerca del 70 % de la pantalla y un degradado la une al panel de abajo. Es la copia grande del bucket (hasta 2560 px), firmada solo al abrir el detalle y con validez de 1 h; nunca la miniatura. La foto se ve completa, sin recortar, para que una factura se pueda leer entera.
- El panel muestra *«ANÁLISIS DE IA»*, el título con un ícono de etiqueta y la descripción que escribió la IA (`foto.texto_alt`).
- Debajo, en dos columnas: **Fecha** (*«14 jun 2024, 10:27»*, no se puede editar), **Categoría**, **Tipo de compra** y **Monto total**. Tipo de compra y Monto total solo aparecen en fotos de categoría **Factura** (HU-29): una foto de paisaje no muestra datos de compra. Se muestra lo que está guardado en la foto, sea de la IA o corregido por la persona, y *«—»* donde no hay dato.
- El botón de volver, arriba a la izquierda, regresa a la pantalla anterior.
- **Corregir los datos (HU-30):** la categoría se elige del catálogo del sistema (tabla `categoria`) y no puede quedar vacía. En una factura también se corrigen el tipo de compra (hasta 40 caracteres) y el monto. El monto muestra el símbolo de su moneda, solo acepta números con hasta 2 decimales (con punto o coma) y no deja escribir un signo menos ni guardar 0. Una factura que no tenía monto usa COP (`PhotoEdit.defaultCurrency`).
  - Al cambiar a Factura, los campos de compra aparecen vacíos para completarlos. Al cambiar a otra categoría se ocultan, pero sus valores se conservan hasta tocar **Hecho**, así que volver a Factura antes de guardar no pierde nada. Al guardar fuera de Factura, `PhotoEdit.toSave()` los borra (HU-29).
  - **Hecho** guarda con la función SQL `guardar_correccion_foto`, que vuelve a validar todo, borra los datos de compra fuera de Factura y reemplaza la etiqueta del tipo de compra anterior por la corregida, ya confirmada. Mientras guarda, el botón muestra la carga; si falla, se ve el error y la persona sigue en el detalle con lo que escribió. Si sale bien, vuelve a la pantalla de donde se abrió la foto: Recuerdos, o el chat en la misma conversación y posición (HU-22, CA7). Esto reemplaza lo que decía HU-30 CA7 («se abre el inicio»), por decisión del equipo; si el detalle se abrió como única pantalla, abre Recuerdos.
  - Las correcciones quedan en las mismas columnas que escribe la IA (`categoria_id`, `tipo_compra`, `monto`, `moneda`), así que al volver a abrir la foto se ven, y los filtros y el chat las usan. El embedding de texto de la foto no se recalcula al corregir.
- Si la foto no existe o es de otra persona (la RLS no la deja ver), aparece *«Foto no encontrada»* con **Volver**. Si la carga falla, el mensaje trae **Reintentar**.

### 8. Mi perfil

Muestra tu nombre, profesión, ciudad, correo e intereses. **Cerrar sesión** te devuelve a la bienvenida.

### 9. Búsqueda con IA (chat)

Se abre desde **Buscar con IA** en Recuerdos (`/chat`). El argumento de la ruta es el id de la conversación («su propia dirección», HU-24 CA5); sin argumento abre la más reciente, o una vacía si no hay ninguna.

- **Preguntar (HU-20):** el campo dice *«Busca una foto…»* y tiene el cursor al abrir. La pregunta se envía con el botón o con Enter, el campo se limpia y la pregunta aparece a la derecha con el color principal. No se envían textos vacíos o de solo espacios. Mientras la IA responde aparece *«Pensando…»* (animado, anunciado a los lectores de pantalla) y el botón de enviar queda deshabilitado; desaparece cuando llega la respuesta o el error. Lo que se escribe nunca se pierde: el texto vive en el `State` del campo.
- **La respuesta:** a la izquierda, con el texto *«Aquí tienes las coincidencias:»* y las fotos en una cuadrícula de 3 columnas con las mismas miniaturas que Recuerdos (*«Abrir [título]»*, abren el detalle de la foto). Sin coincidencias dice *«No encontré fotos que coincidan»* y no muestra fotos. Si la búsqueda falla, el error se ve en la conversación y se puede preguntar de nuevo.
- **Búsqueda semántica (HU-21):** entiende lo que se quiere decir y no solo las palabras exactas. El chat solo conoce el puerto `PhotoSearchRepository`, y `PhotoSearchRepositoryImpl` manda la pregunta y sus palabras (sin tildes, sin palabras de relleno, hasta 8) a la Edge Function `buscar-fotos`:
  - La pregunta se convierte en un embedding con `gemini-embedding-2`, el mismo modelo de las fotos, y la función SQL `buscar_fotos_semanticas` la compara con el embedding de texto de cada foto (título, descripción, categoría, datos de factura y etiquetas) y con el de su imagen (el contenido), y se queda con la similitud mayor. Corre con la RLS de quien busca, así que solo mira sus fotos.
  - A esa similitud suma un bono por las palabras de la pregunta que aparecen en los datos de ahora (título, descripción, categoría, tipo de compra y etiquetas). Así *«factura del café»* pone primero la factura de la cafetería, que tiene las dos palabras, antes que una taza de café o la fachada de la cafetería, que tienen una.
  - Devuelve hasta 12 fotos, la más relevante primero. Una foto entra si su similitud llega al umbral (0,55; se ajusta sin tocar código con `npx supabase secrets set --remote BUSQUEDA_UMBRAL=0.6`) o si tiene alguna de las palabras: nunca se rellenan los 12 puestos con fotos sin relación.
  - **Etiquetas y datos corregidos:** cuando la persona cambia las etiquetas (HU-17, HU-18) o los datos (HU-30) de una foto, un trigger marca su embedding de texto como pendiente (`foto.embedding_texto_pendiente`). La siguiente búsqueda lo vuelve a calcular con los datos de ahora (`texto_para_buscar_foto`), en la misma llamada a Gemini que convierte la pregunta (hasta 20 fotos por búsqueda). Mientras tanto, el bono de palabras ya cuenta las etiquetas corregidas.
  - **Respaldo:** si Gemini está ocupado, falla o la respuesta tarda más de 5 s, el chat responde igual con la búsqueda por palabras (`buscar_fotos_por_palabras`), que no usa IA. Sin conexión no hay respaldo y el chat muestra el error de siempre.
- **Nueva conversación (HU-23):** el botón **+** de la barra superior («Nueva conversación») y **Nueva búsqueda** del panel abren una conversación vacía titulada *«Nueva búsqueda»* con un id propio (un uuid que genera la app). La anterior no se toca. La conversación vacía **no se guarda**: llega a la cuenta con su primer mensaje, así que si la persona no escribe nada no queda en el historial. Mientras una respuesta está en camino, o un mensaje espera guardarse, no se puede cambiar de conversación para no dejar nada atrás.
- **El historial (HU-24):** el botón de conversaciones abre el panel lateral **Búsquedas** con la lista, de la última actividad a la más antigua. Cada vez que se abre se vuelve a pedir la lista, así aparecen las conversaciones hechas en otro dispositivo. Tocar una la abre con todos sus mensajes y fotos y cierra el panel; se cierra también con la «x» o tocando fuera. La papelera (*«Eliminar [título]»*) pide confirmación; al eliminar la conversación abierta se abre la más reciente que quede, o una vacía si no queda ninguna. Eliminar borra la conversación, sus mensajes y los resultados (`on delete cascade`), nunca las fotos. El título es la primera pregunta (hasta 40 caracteres).
- **Guardado en la cuenta (HU-25):** cada pregunta y cada respuesta, con sus fotos en orden, se guarda en cuanto existe con la función SQL `guardar_mensaje_chat` (crea la conversación con el primer mensaje, guarda los resultados con su posición y sube `conversacion.actualizada_en`, todo o nada). La RLS hace que cada persona vea y escriba solo en sus conversaciones y solo muestre fotos propias. La respuesta se muestra apenas llega y se guarda enseguida. Mientras un mensaje se está guardando no se puede enviar otra pregunta ni cambiar de conversación (el envío y **+** quedan desactivados un instante y lo escrito se conserva), así cada mensaje llega a su conversación y en su orden. Si el guardado falla se avisa con **Reintentar**, el mensaje se conserva y no se puede seguir hasta guardarlo; la pregunta que no se guardó se responde al reintentar. Si el archivo de una foto de una respuesta ya no está, esa foto muestra *«Foto no disponible»* en vez de fallar.

### 10. Revisar etiquetas

Se abre con **Revisar etiquetas** desde el aviso de Recuerdos (`/revisar-etiquetas`) y muestra las fotos que la IA acaba de analizar con sus etiquetas, para comprobar que son correctas (HU-16):

- **Qué fotos:** las que están pendientes de revisión, es decir, las analizadas (`estado_analisis = 'listo'`) con `foto.revisada_en` en null, de la más recientemente analizada a la más antigua. Las fotos analizadas antes de esta historia también quedan pendientes.
- **Encabezado:** *«Análisis completado»*, el título *«N fotos listas»* (*«1 foto lista»*), con N igual al total de fotos pendientes aunque todavía no se hayan cargado todas, y el texto *«Ajusta lo necesario. Si sales, se guardarán automáticamente»*.
- **Tarjetas:** cada foto aparece en una tarjeta con su miniatura (firmada por 1 h; si no carga se ve un cuadro gris), su título y sus etiquetas como chips. El primer chip es la categoría; en una factura incluye también el tipo de compra y el monto, como *«Factura · Cafetería · $23.10»* (`InvoiceDetails.label()`). Como el tipo de compra también se guarda como etiqueta, no se repite entre los demás chips. Las etiquetas van en el orden en que se pusieron en la foto (`foto_etiqueta.agregada_en`): las de la IA, por nombre, y al final las que agregó la persona.
- **Carga por partes:** llegan 30 fotos por página (`GetPendingReviewUseCase.pageSize`), y la siguiente se pide al acercarse al final, con un indicador mientras llega. Si una página falla, lo cargado se queda y el siguiente desplazamiento vuelve a intentarlo.
- **Editar una etiqueta (HU-17):** al tocar un chip (*«Editar etiqueta [nombre]»*) se convierte en un campo con su valor, ya seleccionado, y se confirma con Enter o al salir del campo. El chip de la categoría y la factura no se edita aquí: esos datos se corrigen en el detalle de la foto (HU-30).
  - Solo un chip está en edición a la vez: al tocar otro, lo escrito en el primero se confirma y se abre el segundo.
  - La etiqueta se guarda en minúsculas y sin espacios de más, con hasta 50 caracteres. Un campo vacío, o la misma etiqueta, conserva el valor anterior sin llamar al servidor. Una etiqueta que la foto ya tiene (sin distinguir mayúsculas) no se acepta y se avisa *«Esa etiqueta ya está en la foto»*.
  - El chip cambia al instante y luego se guarda con la función SQL `cambiar_etiqueta_foto`. Como `etiqueta` es un catálogo compartido, no se renombra: se reemplaza el vínculo de esa foto en `foto_etiqueta` por el de la etiqueta nueva, marcada `confirmada`. La búsqueda del chat lee `foto_etiqueta`, así que encuentra la etiqueta editada de inmediato. La foto queda con su embedding de texto pendiente, y la búsqueda semántica lo recalcula (HU-21).
  - Si la cuenta no acepta el cambio (por ejemplo, otro dispositivo ya puso esa etiqueta), el chip vuelve a lo que tiene la cuenta y se avisa. Sin conexión el cambio no se pierde: ver *Cambios sin guardar* más abajo.
- **Agregar y eliminar etiquetas (HU-18):** junto al título de cada tarjeta están el lápiz (*«Editar etiquetas»*) y **+** (*«Agregar etiqueta»*).
  - **+** abre un campo vacío al final de los chips. Se confirma con Enter o al salir del campo, y la etiqueta aparece al final, también al volver a abrir la revisión. Un campo vacío no agrega nada. No se aceptan etiquetas repetidas en la foto, sin distinguir mayúsculas.
  - Una foto muestra como máximo **10 etiquetas**; con 10, **+** avisa *«Esta foto ya tiene 10 etiquetas, el máximo»* y no abre el campo. El tipo de compra de una factura no cuenta, porque se ve en el chip de la factura.
  - El lápiz activa el modo edición de esa tarjeta (cambia a *«Terminar edición»*): cada chip muestra una **x** (*«Eliminar etiqueta [nombre]»*). Al tocarla, el chip desaparece de inmediato, se guarda en la cuenta y aparece *«Etiqueta eliminada»* con **Deshacer** durante 4 s, que la devuelve a su lugar. Una foto puede quedarse sin etiquetas.
  - Se guardan con las funciones SQL `agregar_etiqueta_foto` y `quitar_etiqueta_foto`, que solo tocan el vínculo de esa foto en `foto_etiqueta`, nunca el catálogo. `agregar_etiqueta_foto` vuelve a revisar el largo, las repetidas y el máximo.
  - **Cambios sin guardar (HU-19):** todos los cambios de etiquetas (corregir, agregar, eliminar y deshacer) se muestran al instante, entran a una **cola guardada en el teléfono** (`shared_preferences`, separada por cuenta) y desde ahí se guardan en la cuenta **uno detrás de otro**, en el orden en que la persona los hizo (`SaveTagChangesUseCase`, uno solo en toda la app). Así un **Deshacer** rápido nunca llega antes que la eliminación que deshace.
    - **Sin conexión** los cambios se quedan en pantalla y en la cola, y la tarjeta de la foto dice *«Sin guardar · se guardará al volver la conexión»*. Se guardan solos al volver la conexión (también con la revisión cerrada), al abrir la revisión y antes de confirmar. Sobreviven al cierre de la app: al volver a abrir la revisión, los cambios que seguían en la cola se ven sobre lo que trae la cuenta (CA7).
    - Si la cuenta **no acepta** un cambio por una regla (una etiqueta repetida o que ya no está en la foto, por cambios en otro dispositivo), se descarta junto con los cambios de esa foto que se hicieron encima, la foto vuelve a lo que tiene la cuenta y se avisa. Un error del servidor se reintenta en las siguientes pasadas y, tras 3 intentos, ese cambio también se descarta, para que nunca frene la cola.
  - Un solo campo está abierto a la vez en toda la pantalla, sea para corregir o para agregar. Si un campo se cierra sin confirmar, porque se tocó otro, se desplazó fuera de la pantalla o se salió de la revisión, lo escrito se confirma igual.
- **Botones (HU-19):** **Confirmar todo y salir** queda fijo abajo mientras la lista se desplaza (CA1). Primero guarda los cambios de la cola (CA2) y después marca como revisadas las fotos que la revisión mostró (`confirmar_revision_etiquetas`, hasta la hora de análisis de la más reciente que se vio al abrirla, según el servidor): una foto que se analiza mientras la persona revisa, por ejemplo una de la cámara, sigue pendiente y el aviso de Recuerdos la cuenta (CA6). Luego regresa a Recuerdos, donde el aviso ya no aparece (CA3). Mientras confirma, el botón muestra la carga. Si los cambios no se pueden guardar (sin conexión), avisa *«No pudimos guardar tus cambios…»*, no marca nada y la persona sigue en la revisión con sus cambios (CA4). El botón de volver regresa a Recuerdos sin confirmar: los cambios hechos siguen guardados (o en la cola) y el aviso sigue ahí con el número al día (CA5, CA6).
- Sin fotos pendientes se muestra *«No hay fotos por revisar»* con **Volver a Recuerdos**, en vez de una lista vacía. Si la carga falla aparece **Reintentar**.

### 11. Cámara

Se abre a pantalla completa con el botón de cámara de Recuerdos (`/camara`).

- **Permiso (HU-31, HU-34):** la primera vez la app pide el permiso de cámara del sistema. Mientras lo espera se ve un indicador de carga, nunca una pantalla negra.
  - **Si se niega:** aparece *«Memory Lens necesita la cámara para tomar fotos»* con **Permitir cámara**, para volver a pedirlo, y **Volver al inicio**.
  - **Si queda bloqueado** (el sistema ya no vuelve a preguntar): el mismo mensaje trae **Abrir ajustes** en lugar de **Permitir cámara**. Al volver de los ajustes con el permiso activado, la vista previa aparece sola, sin reiniciar la app. Al volver a la app, el permiso solo se vuelve a leer para pasar a concedido: en Android el diálogo del sistema también pausa y reanuda la app, y una consulta simple no distingue un permiso bloqueado de uno negado.
  - En iOS, cambiar el permiso de cámara en Ajustes hace que el sistema cierre la app. Al volver a abrirla y entrar a la cámara se ve la vista previa.
- **Vista previa (HU-31):** la imagen en vivo de la **cámara trasera**, recortada para llenar la pantalla. Encima se ven un **marco de enfoque** centrado y un degradado oscuro arriba y abajo para que los controles se lean bien. Los controles aparecen solo cuando la imagen ya está en vivo.
  - **Barra superior:** **X** (*«Cerrar cámara»*), el indicador **AUTO** y **Cambiar cámara**, que alterna entre la trasera y la delantera. Si el dispositivo tiene una sola cámara, sigue usando esa.
  - **Barra inferior:** el acceso a la galería (*«Ir a la galería»*), que lleva a Recuerdos, y el **obturador** (*«Tomar foto»*).
- **Tomar la foto (HU-32):** un toque al obturador captura la foto con la mejor resolución de la cámara (`ResolutionPreset.max`). Sobre la imagen corre un barrido de luz de medio segundo (`CaptureLayer.sweepDuration`).
  - Desde el toque, el obturador y **Cambiar cámara** quedan deshabilitados (el obturador se ve atenuado) hasta que terminan el barrido y la captura. Si la captura tarda más que el barrido, siguen deshabilitados hasta que termina. Así un doble toque nunca toma dos fotos, y la cámara no cambia en medio de una captura.
  - Si la captura falla, aparece *«No se pudo tomar la foto. Inténtalo de nuevo.»* flotando sobre la barra inferior, sin tapar el obturador, que vuelve a estar disponible. El error técnico va al registro del equipo.
- **Guardar y analizar la foto (HU-33):** cada foto se guarda sola, sin que la persona haga nada más.
  1. La app copia el archivo de la cámara a su carpeta de soporte, que el sistema no limpia, y guarda la foto en la **galería del teléfono** con la fecha y hora de la captura (`photo_manager`, solo agrega: un test vigila que nada del feature cambie o borre fotos). En Android 10 o superior no pide permiso; en iOS pide el acceso *«solo agregar»* (`NSPhotoLibraryAddUsageDescription`). Si la galería no la acepta, aparece *«La foto no se guardó en tu galería, pero sí llegará a Memory Lens.»* y la foto sigue con un id propio (`camara-<uuid>`).
  2. La foto entra a una **cola** guardada en el teléfono (`shared_preferences`, separada por cuenta), así que no se pierde si no hay conexión o si se cierra la app. Sin una sesión iniciada la foto no entra a la cola, porque nadie la subiría nunca: queda en la galería, y la detección de fotos nuevas (HU-11) la trae después.
  3. En segundo plano (`SyncCapturedPhotosUseCase`, uno solo en toda la app) la cola se sube con la misma copia de 2560 px, la misma miniatura de 400 px y las mismas rutas del bucket que la importación, con `foto.origen = 'camara'` y su `fecha_captura`. Después se envía al **análisis de IA** (HU-08 y HU-09). Sigue aunque se cierre la cámara. Corre al tomar una foto, al abrir Recuerdos, al volver la app al frente y **al reconectar** (CA3), una pasada a la vez.
  - **Una foto que no se puede subir no frena a las demás:** sin conexión la pasada se detiene y todo espera en la cola. Cualquier otro error es de esa foto: el equipo lo ve en `registro_error`, la foto queda en la cola para la próxima pasada y las de detrás siguen subiendo.
  - **El análisis va por turnos:** la cámara y la detección de fotos nuevas (HU-11) analizan con `AnalyzePendingPhotosUseCase.inTurn()`, una corrida detrás de otra, así nunca mandan las mismas fotos a Gemini a la vez ni pagan dos veces por ellas. Cada turno toma lo que esté pendiente cuando le toca.
  4. Al terminar el análisis, Recuerdos agrega la foto a la línea de tiempo bajo **«Hoy»** sin recargar la pantalla.
  - **Sin duplicados (CA5):** el id de la foto en Memory Lens (`foto.asset_id`) es el mismo id que le dio la galería. La detección de fotos nuevas (HU-11) la encuentra ya importada, y si la detecta antes que la cola, las rutas y la fila dependen solo de ese id: la segunda subida reemplaza los archivos y el registro no crea otra fila.
- **Cerrar:** la **X** y el botón de volver del dispositivo cierran la cámara y vuelven a Recuerdos. Si la cámara se abrió como única pantalla, abren Recuerdos en vez de salir de la app.
- **La cámara se libera** cuando la app pasa a segundo plano y se vuelve a abrir al regresar. Si no se puede abrir, se ve *«No se pudo abrir la cámara.»* con **Reintentar** y **Volver al inicio**.

El permiso se pide con `permission_handler`, aislado en `CameraPermissionDataSource`: en Android `CAMERA` y en iOS `NSCameraUsageDescription`. La vista previa usa el paquete `camera`, sin audio. `foto.origen` es texto libre, así que la HU-33 no necesita migración.

## Errores y falta de conexión

- **Sin conexión:** si el dispositivo pierde la red aparece la franja *«Sin conexión»* arriba de cualquier pantalla y desaparece sola al reconectar. Solo detecta si hay red en el dispositivo; si hay wifi pero no hay internet, la pantalla que falle muestra el mensaje de conexión.
- **Mensajes claros:** todo error llega a la pantalla en español y sin términos técnicos (por ejemplo, *«No pudimos conectarnos. Revisa tu conexión a internet e inténtalo de nuevo.»*). Las pantallas que cargan datos (perfil, intereses) ofrecen **Reintentar**.
- **No se pierde lo escrito:** cuando una acción falla, el formulario queda como estaba. Los campos viven en el `State` de la pantalla y el BLoC solo emite `failure`; nunca los reinicia. Las próximas pantallas de guardar, buscar e importar deben seguir esa regla y usar `ErrorRetryView` para los errores de carga.
- **Registro para el equipo:** los errores técnicos se guardan en la tabla `registro_error` con la pantalla (`pantalla`), la acción (`accion`, el evento del BLoC), el tipo, el mensaje y el stack trace. Los errores normales, como una contraseña incorrecta, no se guardan. La tabla solo permite insertar; el equipo la lee desde Dashboard › Table Editor. Si no hay conexión al fallar, ese error no queda registrado.
- **La app no se cierra:** `main.dart` registra `FlutterError.onError` y `PlatformDispatcher.onError`; un widget que falla se reemplaza por *«Algo salió mal en esta sección»* y un BLoC que falla vuelve a un estado con **Reintentar**.


## Supabase

Las migraciones del modelo de datos están en `supabase/migrations`. Para conectar la carpeta con el proyecto:

```bash
npx supabase link --project-ref vhavapudcqyvwycqizun
npx supabase db push
```

La importación de fotos necesita la migración `20261114120000_import_gallery_photos.sql` (bucket `fotos`, políticas de Storage y columnas nuevas): corre `npx supabase db push` antes de probar **Analizando**.

Las correcciones del detalle necesitan la migración `20261115160000_save_photo_corrections.sql` (`guardar_correccion_foto`): corre `npx supabase db push`.

La revisión de etiquetas necesita la migración `20261129120000_tag_review.sql` (columna `foto.revisada_en` y su índice): corre `npx supabase db push` antes de abrir **Revisar etiquetas**. Editar una etiqueta necesita además `20261129130000_edit_tag.sql` (`cambiar_etiqueta_foto`), y agregarlas o eliminarlas, `20261129140000_add_remove_tags.sql` (`foto_etiqueta.agregada_en`, `agregar_etiqueta_foto`, `quitar_etiqueta_foto` y `contar_etiquetas_visibles_foto`; también hace que `cambiar_etiqueta_foto` conserve el lugar de la etiqueta) y `20261130140000_fix_remove_tag_spaces.sql` (que `quitar_etiqueta_foto` encuentre también las etiquetas de la IA con dos espacios seguidos; desde ese arreglo el análisis las guarda con un solo espacio). Confirmar la revisión y el aviso de Recuerdos necesitan `20261201120000_review_notice.sql` (`confirmar_revision_etiquetas`; además da por revisadas las fotos analizadas antes de ella) y `20261201130000_confirm_review_up_to.sql` (que confirme solo hasta la foto más reciente que mostró la revisión; sin ese dato marca todas, como antes, así se puede aplicar antes de publicar la app nueva).

El chat de búsqueda necesita la migración `20261123120000_chat_messages.sql` (`guardar_mensaje_chat` y `buscar_fotos_por_palabras`; las tablas ya existen desde `create_chat`): corre `npx supabase db push` antes de probar **Buscar con IA**. La búsqueda semántica necesita además `20261130120000_semantic_search.sql` (`buscar_fotos_semanticas`, el embedding pendiente con sus triggers y las funciones para recalcularlo) y `20261130130000_fix_embedding_trigger.sql` (le agrega `extensions` al `search_path` del trigger, sin lo cual fallaban el análisis y las correcciones) y la Edge Function `buscar-fotos`, que usa la misma clave de Gemini que el análisis:

```bash
npx supabase db push --remote
npx supabase functions deploy buscar-fotos --remote
```

Las pruebas de las dos funciones corren con `npx deno test --allow-env supabase/functions`.

El análisis con IA necesita cuatro migraciones: `20261115120000_analyze_photos.sql` (pgvector, `estado_analisis`, embeddings y las funciones `guardar_analisis_foto` y `marcar_error_analisis_foto`), `20261115130000_invoice_details.sql` (moneda de las facturas; también devuelve a la cola, una sola vez, las facturas ya analizadas para leerles el monto) `20261115140000_analysis_retries.sql` (intentos por foto y `registrar_fallo_analisis_foto`) y `20261115150000_retry_failed_photos.sql` (`reintentar_fotos_no_analizadas`, para el botón **Reintentar**). Además necesita la Edge Function con su clave de Gemini. La clave se saca gratis en [Google AI Studio](https://aistudio.google.com/apikey):

```bash
npx supabase db push
npx supabase secrets set GEMINI_API_KEY=<tu-clave>
npx supabase functions deploy analizar-fotos
```

El modelo por defecto es `gemini-3.8-flash`. Para cambiarlo sin tocar código: `npx supabase secrets set GEMINI_MODEL=<modelo>`. Los límites del plan gratuito se ven en AI Studio. Las pruebas de la función corren con `npx deno test --allow-env supabase/functions/analizar-fotos`.

El registro necesita que **Confirm email** esté encendido (Dashboard › Authentication › Sign In / Providers › Email), igual que `enable_confirmations = true` en `supabase/config.toml`. Los datos del formulario viajan como metadatos de la cuenta, y el trigger `crear_perfil_al_confirmar` guarda el perfil y los intereses cuando se confirma el correo.

En Dashboard › Authentication › URL Configuration, usa `http://localhost:3000` como **Site URL** y agrega `http://localhost:3000/` y `memorylens://login-callback/` a **Redirect URLs**. La versión web corre siempre en el puerto 3000, fijado en `web_dev_config.yaml`.

### Modelo de datos

Basado en el modelo entidad-relación del proyecto:

- **Cuenta y acceso:** `usuario`, `interes`, `usuario_interes`, `escaneo_galeria`.
- **Fotos y etiquetas:** `categoria`, `foto`, `etiqueta`, `foto_etiqueta`. `foto.revisada_en` dice cuándo la persona confirmó las etiquetas de una foto; en null, una foto analizada está pendiente de revisión (HU-16). `foto_etiqueta.agregada_en` ordena las etiquetas de cada foto (HU-18).
- **Búsqueda con IA (chat):** `conversacion`, `mensaje`, `resultado_mensaje` (las fotos de cada respuesta, con su `posicion`). Se escriben con `guardar_mensaje_chat`; borrar una conversación borra en cascada sus mensajes y resultados, no las fotos.
- **Errores de la app:** `registro_error` (solo inserción, sin lectura desde la app).

**Fotos importadas.** Cada foto importada es una fila de `foto` con `asset_id` (id de la foto en el dispositivo, único por persona), `url_imagen` (la **ruta** del archivo en el bucket `fotos`, no una URL: la URL firmada se pide al mostrarla), `ruta_miniatura` y `fecha_captura` (nula si el dispositivo no tiene fecha). El bucket `fotos` es privado y cada persona solo ve y escribe en su carpeta `<usuario_id>/`. `escaneo_galeria` guarda el total de fotos a procesar y `importacion_finalizada_en`; solo puede haber un escaneo abierto por persona.

`usuario.id` es el mismo id de `auth.users`. La contraseña la guarda Supabase Auth, por eso `usuario` no tiene `contrasena_hash`, y `correo` se copia de `auth.users` con un trigger. Todas las tablas tienen RLS: cada usuario solo ve y modifica sus propias filas; `interes`, `categoria` y `etiqueta` son catálogos.

## Arquitectura

Clean architecture por features, como en el laboratorio del curso:

```text
lib/
  components/            widgets compartidos (botón, error, reintentar, franja sin conexión, logo, chip de interés, app bar)
  theme/                 colores y tema tomados del prototipo de Lovable
  features/
    auth/
      domain/            entidades, contratos de repositorio y casos de uso
      data/              data sources de Supabase e implementaciones de los repositorios
    error_handling/
      domain/            AppException (mensaje en español), ErrorReport y ReportErrorUseCase
      data/              ExceptionMapper (error crudo → mensaje claro) y escritura en registro_error
      ui/                observers del BLoC y de la pantalla actual, y handlers globales de errores
    connectivity/
      domain/            contrato y caso de uso para seguir la conexión
      data/              connectivity_plus detrás de un data source
      ui/                ConnectivityBloc y ConnectivityShell (muestra «Sin conexión»)
    gallery_access/
      domain/            estado del permiso (concedido, negado, bloqueado), contrato y casos de uso para pedirlo, revisarlo y abrir ajustes
      data/              permission_handler y device_info_plus detrás de un data source
    camera_access/
      domain/            estado del permiso de cámara (concedido, negado, bloqueado), contrato y casos de uso para pedirlo, revisarlo y abrir ajustes
      data/              permission_handler detrás de un data source
    camera/ui/           CameraBloc (permiso, cámara trasera o delantera y fotos guardadas), pantalla de cámara, vista previa en vivo, CaptureLayer (captura y barrido), marco, barras y aviso de permiso negado
    photo_capture/
      domain/            foto capturada, contratos (galería, archivos y cola) y casos de uso para guardarla, subir la cola y sincronizar en segundo plano
      data/              photo_manager (solo agrega a la galería), copia y compresión con path_provider y flutter_image_compress, y la cola en shared_preferences
    memories/
      domain/            línea de tiempo (grupos por día), conteos y caso de uso para cargar las fotos analizadas por páginas
      data/              fotos analizadas de la tabla `foto` con miniaturas firmadas
      ui/                MemoriesBloc, pantalla Recuerdos con la cuadrícula, ventana propia de permiso y avisos de acceso negado y fotos nuevas
    photo_analysis/
      domain/            progreso, facturas (InvoiceDetails, Money) y casos de uso para analizar, reintentar y saber si hay análisis pendiente
      data/              llamada a la Edge Function analizar-fotos y a las funciones SQL de reintento
      ui/                PhotoAnalysisBloc: analiza por lotes, espera la conexión y respeta el límite de la IA
    photo_detail/
      domain/            detalle de una foto, corrección (PhotoEdit) y casos de uso para leerla, listar categorías y guardar
      data/              foto con su análisis, imagen grande firmada y guardar_correccion_foto
      ui/                PhotoDetailBloc y pantalla de detalle con el panel de análisis editable
    gallery_import/
      domain/            fotos del dispositivo, progreso y escaneo; contratos de repositorio; casos de uso para importar y para saber si hay una importación a medias
      data/              photo_manager (solo lectura) y Supabase (Storage, `foto`, `escaneo_galeria`), cada uno en su propio data source
      ui/                GalleryImportBloc: importa, espera la conexión y reintenta
    chat/
      domain/            conversaciones y mensajes, contratos (`ChatRepository`, y `PhotoSearchRepository` para la búsqueda) y casos de uso para preguntar, guardar, listar, abrir y eliminar
      data/              conversaciones y mensajes en Supabase (`guardar_mensaje_chat`), la búsqueda semántica (`buscar-fotos`) y la búsqueda por palabras de respaldo
      ui/                ChatBloc, pantalla del chat, burbujas, «Pensando…» y el panel Búsquedas
    tag_review/
      domain/            foto por revisar (ReviewPhoto, con su chip de categoría y factura), páginas y casos de uso para contar y listar las pendientes, y para corregir, agregar y eliminar etiquetas
      data/              fotos analizadas sin revisar con su categoría y etiquetas embebidas, miniaturas firmadas y las funciones que cambian, agregan y quitan etiquetas
      ui/                TagReviewBloc (con los guardados en orden), pantalla Revisar etiquetas, tarjetas con lápiz y +, y chips editables con x
    analyzing/ui/        pantalla Analizando (importando, esperando conexión, error y «Listo»)
    register/ui/         RegisterBloc y pantalla de registro con caracterización
    welcome/ui/          pantalla inicial con los botones a inicio de sesión y registro
    login/ui/            inicio de sesión
    profile/ui/          resumen del perfil
  injection_container.dart
  main.dart
```

`flutter test` comprueba la navegación de la pantalla inicial, las validaciones del formulario, que el registro guarda el perfil y los intereses, los mensajes de error y de falta de conexión, que los formularios conservan lo escrito tras un fallo, y el registro de errores con su pantalla y acción. También prueba el flujo de la galería: la ventana propia, que sin ella no se pide el permiso del sistema, el permiso negado y el bloqueado con **Abrir ajustes**, y que Recuerdos no muestra la invitación si ya hay fotos. Y prueba la importación: que sube todo con su fecha, que no resube las ya importadas, que guarda el total antes de subir, que continúa tras perder la conexión sin repetir subidas, que omite las fotos ilegibles, que Analizando muestra cada estado y que Recuerdos retoma una importación a medias. Un test revisa que el código del feature nunca llame a lo que escribe o borra en la galería.

Y prueba el chat de búsqueda: que la pregunta se envía con el botón y con Enter y no se envían textos vacíos, que *«Pensando…»* dura hasta la respuesta y bloquea un segundo envío, que cada mensaje se guarda en orden con sus fotos, también si se escribe otra pregunta o se toca **+** mientras se guarda la respuesta, y que si el guardado falla se conserva y se reintenta en su conversación, que una conversación nueva vacía no llega al historial, y que el panel lista, abre y elimina conversaciones (incluida la abierta).

Y prueba la cámara: que el botón de Recuerdos la abre y no tapa la cuadrícula, que el permiso negado muestra el mensaje sin **Abrir ajustes** y el bloqueado sí, que **Volver al inicio**, la **X** y el botón de volver regresan a Recuerdos, que al volver de los ajustes con el permiso activado aparece la vista previa, que arranca con la cámara trasera y alterna con la delantera, y que se ven el marco y las dos barras. Para la captura prueba que un toque toma la foto, que el barrido dura medio segundo, que el obturador se deshabilita mientras dura (y mientras siga la captura, aunque tarde más) y no toma dos fotos, que la cámara no cambia en medio de una captura, y que un fallo muestra el mensaje sin tapar el obturador y deja intentarlo de nuevo. Para el guardado prueba que la foto va a la galería y a la cola con su fecha, que sin galería igual se sube con un id propio, que se sube como foto de cámara y luego se analiza, que sin conexión queda en la cola y sube sola al reconectar, que un análisis cortado lo termina la siguiente pasada, que una foto tomada durante una pasada no se sube dos veces, que la detección de fotos nuevas no la duplica, y que al terminar aparece en Recuerdos bajo «Hoy».
