'use client';

import { useEffect, useRef } from 'react';
import { loadGoogleMaps } from '../../lib/googleMapsLoader';

const DEFAULT_CENTER = { lat: -9.19, lng: -75.02 };

// Mini mapa con un marcador arrastrable, para elegir el punto exacto de entrega.
// Usado por "Nuevo paquete" y por "Ajustar ubicación". Renderiza con Google Maps
// (no OpenStreetMap) para que coincida con lo que usan los repartidores para navegar.
export default function PinPickerMap({ lat, lon, onChange }) {
  const containerRef = useRef(null);
  const mapRef = useRef(null);
  const mapsApiRef = useRef(null);
  const markerRef = useRef(null);
  const onChangeRef = useRef(onChange);
  onChangeRef.current = onChange;

  function placeMarker(maps, map, position) {
    if (markerRef.current) { markerRef.current.setPosition(position); return; }
    markerRef.current = new maps.Marker({ position, map, draggable: true });
    markerRef.current.addListener('dragend', () => {
      const p = markerRef.current.getPosition();
      onChangeRef.current(p.lat(), p.lng());
    });
  }

  useEffect(() => {
    let cancelled = false;
    loadGoogleMaps().then((maps) => {
      if (cancelled || !containerRef.current || mapRef.current) return;
      const center = (lat && lon) ? { lat, lng: lon } : DEFAULT_CENTER;
      const zoom = (lat && lon) ? 17 : 6;
      const map = new maps.Map(containerRef.current, {
        center, zoom, mapTypeControl: false, streetViewControl: false, fullscreenControl: false,
      });
      mapRef.current = map;
      mapsApiRef.current = maps;

      if (lat && lon) placeMarker(maps, map, center);
      map.addListener('click', (e) => {
        const position = { lat: e.latLng.lat(), lng: e.latLng.lng() };
        onChangeRef.current(position.lat, position.lng);
        placeMarker(maps, map, position);
      });
    }).catch((err) => {
      console.error('Google Maps no se pudo cargar:', err);
    });
    return () => { cancelled = true; };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Si el padre "vuela" a una nueva ubicación (ej. tras geocodificar una dirección escrita).
  useEffect(() => {
    const map = mapRef.current;
    const maps = mapsApiRef.current;
    if (!map || !maps || !lat || !lon) return;
    const position = { lat, lng: lon };
    map.setCenter(position);
    map.setZoom(Math.max(map.getZoom(), 16));
    placeMarker(maps, map, position);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [lat, lon]);

  return <div ref={containerRef} className="mini-map" />;
}
