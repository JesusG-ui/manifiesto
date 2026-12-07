# 🛵 Manifiesto de Reparto

Sistema web para registrar pedidos y seguir su entrega con repartidores en moto. El despachador carga y asigna los paquetes desde la oficina, y cada repartidor arma su ruta, marca el estado de cada entrega y deja evidencia con foto y ubicación.

Hecho con **Next.js 14**, **Supabase** (Postgres, Auth y Storage), **Tailwind CSS**, **Leaflet** y **Google Maps**, más la **API de Claude** para leer etiquetas a partir de fotos.

## Qué hace

### Panel del despachador (`/despachador`)
- **Inicio de sesión real** con usuario y PIN (Supabase Auth). Desde el mismo panel se dan de alta y de baja otros despachadores.
- **Carga de paquetes** de cuatro formas: captura rápida, formulario con autocompletado de direcciones, importación desde CSV y **lectura de etiquetas por foto**, donde Claude extrae destinatario, teléfono, dirección y código de rastreo.
- **Asignación** manual o escaneando el código de barras de cada paquete, también con pistola lectora USB.
- **Mapa** con todos los paquetes y ajuste de la ubicación arrastrando el pin.
- **Seguimiento por estado**: pendiente, asignado, en camino, entregado o con incidencia. Incluye un resumen de avance por repartidor.
- Gestión de repartidores, revisión de las evidencias de entrega y exportación a CSV.

### Vista del repartidor (`/repartidor`)
- Toma sus pedidos escaneándolos o buscándolos. Primero los selecciona y luego confirma, para poder corregir errores antes de asignarlos.
- **Arma su ruta** ordenando las paradas sobre un mapa en vivo.
- Marca cada entrega o reporta una incidencia, con **foto de evidencia**, nota y ubicación GPS.
- **Corrige la ubicación** de una dirección parado en el lugar real. Esa corrección se guarda y se reutiliza la próxima vez que llegue la misma dirección.

### Geocodificación pensada para direcciones informales
En Perú muchas direcciones son del tipo *Mz. C Lt. 5, Urb. …, referencia: frente al colegio*. El endpoint `/api/geocode` normaliza el texto y consulta varias fuentes a la vez: Google (Geocoding y Places), Mapbox, Geodir, Nominatim, ubicaciones ya confirmadas por los repartidores y referencias de manzanas cargadas a mano. Luego puntúa los resultados y se queda con el más confiable. Actualmente está calibrado para **Arequipa**; para otra ciudad hay que cambiar los límites y el centro en `app/api/geocode/route.js` y `app/api/places-autocomplete/route.js`.

## Puesta en marcha

1. **Instalar dependencias**
   ```bash
   npm install
   ```
2. **Crear la base de datos.** Crea un proyecto en [supabase.com](https://supabase.com) y ejecuta en el *SQL Editor* los scripts de la carpeta [`supabase/`](supabase), en orden del `01` al `08`.
3. **Configurar variables.** Copia `.env.example` a `.env.local` y completa las claves. Solo las de Supabase son obligatorias para arrancar; Google Maps, Mapbox, Geodir y Anthropic activan funciones extra.
4. **Levantar el servidor**
   ```bash
   npm run dev
   ```
   y abre http://localhost:3000.

## Estructura

```
app/
  despachador/      Panel del despachador y sus modales
  repartidor/       Vista del repartidor (lista, ruta, evidencia)
  api/              Rutas de servidor: geocodificación, autocompletado,
                    lectura de etiquetas con Claude, gestión de despachadores
components/         Componentes compartidos y mapas (Leaflet / Google Maps)
lib/                Capa de datos (Supabase), CSV, formato, utilidades
supabase/           Scripts SQL de la base de datos, en orden
docs/               Arquitectura y decisiones de diseño
```

Las claves secretas (service role de Supabase, Anthropic, Google en servidor) solo se usan en las rutas de `app/api/` y nunca llegan al navegador.

## Estado y limitaciones

Es un proyecto en desarrollo. Antes de usarlo con datos reales hay que resolver esto:

- Las políticas de seguridad (RLS) de los scripts `02`, `03`, `06` y `08` son **de desarrollo**: dejan las tablas abiertas con la *anon key*.
- El PIN de los repartidores todavía se guarda y se compara sin hash.
- El bucket de evidencias es público.

En [`docs/arquitectura.md`](docs/arquitectura.md) se explica cómo cerrar cada punto, además de las decisiones de stack y el plan para la app Android (Expo).

## Licencia

[MIT](LICENSE)
