// Carga perezosa y única del script de Google Maps JavaScript API en el
// navegador. Varios componentes de mapa pueden llamar a loadGoogleMaps() —
// el script solo se inserta una vez, los demás reciben la misma promesa.
let loadPromise = null;

export function loadGoogleMaps() {
  if (typeof window === 'undefined') {
    return Promise.reject(new Error('Google Maps solo puede cargarse en el navegador.'));
  }
  if (window.google?.maps) return Promise.resolve(window.google.maps);
  if (loadPromise) return loadPromise;

  loadPromise = new Promise((resolve, reject) => {
    const key = process.env.NEXT_PUBLIC_GOOGLE_MAPS_API_KEY;
    if (!key) {
      reject(new Error('Falta NEXT_PUBLIC_GOOGLE_MAPS_API_KEY en el entorno del navegador.'));
      loadPromise = null;
      return;
    }
    const script = document.createElement('script');
    script.src = `https://maps.googleapis.com/maps/api/js?key=${encodeURIComponent(key)}&loading=async&language=es&region=PE`;
    script.async = true;
    script.onload = () => resolve(window.google.maps);
    script.onerror = () => { loadPromise = null; reject(new Error('No se pudo cargar Google Maps.')); };
    document.head.appendChild(script);
  });
  return loadPromise;
}
