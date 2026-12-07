# Manifiesto — de prototipo a sistema real (web + app Android)

Este documento resume la arquitectura recomendada, el esquema de base de datos y cómo organizar el desarrollo en paralelo de la web y la app Android, listo para usar como punto de partida en Claude Code. Todo lo que sigue nace directamente de lo que probamos en el prototipo HTML.

## Stack recomendado

| Capa | Elección | Por qué |
|---|---|---|
| Base de datos + backend | **Supabase** (Postgres) | Administrado, incluye autenticación, almacenamiento de archivos y actualizaciones en tiempo real sin que tengas que programar un servidor desde cero. |
| Frontend web (despachador + repartidor sin app instalada) | **Next.js (React) + Tailwind**, desplegado en **Vercel** | Combinación muy documentada, con la que las herramientas de IA (incluido Claude Code) trabajan muy bien. Despliegue gratis y prácticamente automático. |
| App Android (repartidor) | **React Native con Expo** | Misma familia de lenguaje que la web (JavaScript/React), pero con la fluidez de una app nativa de verdad para cámara, GPS y trabajo con conexión intermitente. |
| Fotos de evidencia | **Supabase Storage** | Guarda el archivo aparte y solo la URL en la base de datos — el mismo principio que aplicamos en el prototipo cuando separamos las fotos del bloque de paquetes. |

**Decisión de alcance:** se construyen los dos frontends desde el arranque, no de forma escalonada. Motivo: la prueba en navegador móvil mostró una fluidez notablemente peor que una app nativa, y el repartidor es quien más veces al día toca la pantalla (escaneo, fotos, mapa), así que ahí el costo de esa fricción es alto. El repartidor elige: usa la web si no quiere instalar nada, o instala la APK si prefiere la experiencia más fluida. Ambos hablan al mismo Supabase, así que no hay dos sistemas que mantener sincronizados — hay un backend y dos puertas de entrada.

### Por qué Supabase y no Firebase

Firebase (Firestore) es una base de datos de documentos sueltos. Tus datos son muy relacionales — un paquete pertenece a un repartidor, una evidencia pertenece a un paquete, filtras por estado y por repartidor todo el tiempo — y eso es exactamente para lo que está hecho Postgres (SQL con tablas y relaciones). Supabase te da Postgres real, más autenticación y almacenamiento de archivos incluidos, así que no pierdes velocidad de armado por elegir la opción más ordenada para tus datos.

## Esquema de base de datos

Esto se ejecuta directo en el editor SQL de Supabase (Project → SQL Editor) al crear el proyecto. Ver la carpeta `supabase/` del repositorio.

## Seguridad: lo que el prototipo no podía resolver bien

El prototipo HTML guardaba todo en un solo bloque de datos compartido — funcional para probar, pero sin verdadera seguridad. En el sistema real, estas tres cosas se resuelven bien:

1. **PIN de repartidores con hash real.** Nunca lo guardes en texto plano ni lo valides desde el navegador. Verifica el PIN dentro de una función de Supabase (Edge Function o RPC de Postgres) que compare el hash en el servidor y devuelva solo un token de sesión — el hash nunca llega al navegador.
2. **Row Level Security (RLS).** Actívalo en las tres tablas. Ejemplo de política para que un repartidor solo vea sus propios paquetes:
   ```sql
   alter table packages enable row level security;
   create policy "repartidor ve solo lo suyo"
   on packages for select
   using (driver_id = auth.uid() or exists (
     select 1 from dispatchers d where d.user_id = auth.uid()
   ));
   ```
   (Ajustas el detalle exacto según cómo definas la sesión del repartidor — el punto es que la restricción vive en la base de datos, no solo en el frontend.)
3. **Despachadores con autenticación real** vía Supabase Auth (correo/contraseña), en vez de un simple selector de rol como en el prototipo.

## Fotos de evidencia

Crea un bucket en Supabase Storage (ej. `evidencias`). Al confirmar una entrega, subes el archivo ahí y guardas solo la ruta en `evidence.photo_url`. Esto es el mismo principio que ya aplicamos al separar las fotos del bloque de paquetes en el prototipo, ahora hecho correctamente con almacenamiento de archivos real.

## Asistencia con IA para leer etiquetas

Como ahora sí tendrás backend propio, la llamada a la API de Claude debe hacerse **desde el servidor** (una Edge Function de Supabase o una ruta API de Next.js), nunca desde el navegador — así la clave de API nunca queda expuesta en el código del cliente. El flujo:

1. El navegador sube la foto de la etiqueta a tu backend.
2. Tu backend llama a la API de Claude con la imagen, pidiendo el código de rastreo, destinatario, dirección y teléfono en JSON.
3. Tu backend devuelve esos datos al frontend para pre-llenar el formulario (que el despachador revisa antes de guardar).

## Cómo organizar dos proyectos sin que se te compliquen

**Dos proyectos separados y simples, no uno solo "monorepo".** Existe la opción de unir web y app en un mismo repositorio compartiendo código (workspaces), pero para alguien construyendo esto solo con ayuda de IA, esa configuración agrega una capa de complejidad de herramientas que suele generar más dolores de cabeza que la que ahorra. Mejor: dos proyectos independientes y sencillos —

- `manifiesto-web` (Next.js)
- `manifiesto-app` (Expo)

— cada uno con su propia conexión a Supabase (son unas pocas líneas repetidas, no vale la pena evitarlas a costa de la simplicidad). Lo único que de verdad comparten y **debe mantenerse igual entre los dos** es este documento y el esquema SQL: es la fuente de verdad única de cómo se llaman las tablas, los estados y las columnas.

**Cómo se reparte el trabajo entre los dos:**

- El **despachador se queda solo en la web** — trabaja de escritorio, con la pistola lectora USB conectada, y ese flujo no tiene sentido llevarlo a una app de celular.
- El **repartidor existe en ambos**: la vista de repartidor ya planeada para la web (asignación, escaneo por cámara, evidencia, mapa) sirve tal cual para quien no quiera instalar nada — y es la misma funcionalidad que se construye de nuevo, con componentes nativos, en la app Expo.

**Alcance solo Android por ahora.** Como pediste la APK específicamente (no mencionaste iOS), Expo te permite construir y firmar solo para Android — te ahorras la cuenta de Apple Developer y la revisión de App Store, que no necesitas todavía.

**Distribución sin pasar por Play Store al inicio.** Con Expo (servicio EAS Build) generas la APK en la nube y se la pasas directo a tus repartidores para instalar manualmente (activando "orígenes desconocidos" una vez en el celular). Cuando quieras que se sienta más profesional o se actualice sola, ahí subes a Play Store — no es necesario para empezar a probarla con tu equipo real.

**Orden sugerido de trabajo (en paralelo, no en serie):**

1. Supabase primero (ya está definido arriba) — lo usan ambos proyectos desde el día uno.
2. Web: pantallas del despachador (captura rápida, importar CSV, asignación, mapa) — es lo que te deja empezar a cargar paquetes reales y generar datos para probar el resto.
3. En paralelo o justo después: app Expo con las pantallas del repartidor (login por PIN, lista de pedidos, escaneo, evidencia, "cómo llegar").
4. Web: vista de repartidor (como respaldo para quien no instale la app) — es la de menor prioridad de las tres, porque la app la cubre mejor.

## Funcionalidades del prototipo que hay que migrar — y a cuál proyecto

| Funcionalidad | Web (despachador) | Web (repartidor, respaldo) | App Android (repartidor) |
|---|---|---|---|
| Captura rápida / Importar CSV | Sí | — | — |
| Asignación (manual y por escaneo ambiente) | Sí | — | — |
| Pistola lectora USB (modo teclado) | Sí | — | No aplica (poco común en un celular de reparto) |
| Cuenta de repartidor con PIN | — | Sí | Sí |
| Escaneo por cámara para tomar pedido | — | Sí | Sí (más fluido) |
| Evidencia de entrega (foto + nota + ubicación) | — | Sí | Sí (más fluido) |
| Mapa / "Cómo llegar" | Sí (ajustar ubicación) | Sí | Sí |
| Exportar CSV | Sí | — | — |

## Cómo arrancar con Claude Code

1. Crea el proyecto en Supabase y corre los scripts de la carpeta `supabase/`. Esto no se repite: lo usan los dos proyectos.
2. Abre una conversación de Claude Code para `manifiesto-web`: pide un proyecto Next.js con Tailwind y el cliente de Supabase conectado, y arranca por las pantallas del despachador.
3. Abre una **conversación aparte** de Claude Code para `manifiesto-app`: pide un proyecto Expo (React Native) con el cliente de Supabase conectado, y arranca por login por PIN + lista de pedidos del repartidor. Mantenerlas separadas evita que el contexto de un proyecto contamine las decisiones del otro.
4. En ambas conversaciones, pega este documento al principio — es el contrato compartido de cómo se llaman las tablas y los estados, así los dos proyectos quedan hablando el mismo idioma con Supabase sin que tengas que estar recordándolo tú.
5. Migra función por función usando el prototipo HTML como referencia exacta de qué debe hacer cada pantalla — ya está probado y funcionando, solo hay que reconstruirlo sobre esta base real.
