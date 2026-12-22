/**
 * VoyageMind Route & Real Places Proxy (Vercel Serverless Function)
 * Resolves geocoding (Nominatim), real road routes (OSRM), and real attractions along
 * the route / around a point (Wikipedia GeoSearch + Overpass API) without Web CORS blocks.
 */

async function fetchJson(url, options = {}, timeoutMs = 9000) {
  const controller = new AbortController();
  const id = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const res = await fetch(url, {
      ...options,
      signal: controller.signal,
      headers: {
        'User-Agent': 'VoyageMindTravelApp/2.0 (https://voyagemind-rho.vercel.app)',
        ...(options.headers || {}),
      },
    });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    return await res.json();
  } finally {
    clearTimeout(id);
  }
}

async function geocodePlace(query) {
  const url = `https://nominatim.openstreetmap.org/search?format=json&q=${encodeURIComponent(query)}&limit=1&addressdetails=1`;
  const list = await fetchJson(url);
  if (!Array.isArray(list) || list.length === 0) return null;
  const item = list[0];
  return {
    name: item.name || String(item.display_name || query).split(',')[0].trim(),
    displayName: item.display_name || query,
    lat: parseFloat(item.lat),
    lng: parseFloat(item.lon),
    placeId: `osm:${item.osm_type || 'n'}:${item.osm_id || ''}`,
  };
}

async function fetchOsrmRoute(src, dst, profile = 'driving') {
  const url = `https://router.project-osrm.org/route/v1/${profile}/${src.lng},${src.lat};${dst.lng},${dst.lat}?overview=full&geometries=geojson&steps=true`;
  const data = await fetchJson(url);
  const route = data?.routes?.[0];
  if (!route) return null;
  const rawSteps = route.legs?.[0]?.steps || [];
  const steps = rawSteps
    .map((s) => {
      const m = s.maneuver || {};
      const loc = Array.isArray(m.location) && m.location.length >= 2 ? m.location : null;
      return {
        name: s.name || '',
        type: m.type || 'continue',
        modifier: m.modifier || '',
        distanceMeters: Math.round(s.distance || 0),
        durationSeconds: Math.round(s.duration || 0),
        lng: loc ? loc[0] : null,
        lat: loc ? loc[1] : null,
      };
    })
    .filter((s) => s.lat !== null && s.lng !== null);
  return {
    distanceKm: Math.round((route.distance / 1000) * 10) / 10,
    durationMinutes: Math.round(route.duration / 60),
    coordinates: route.geometry?.coordinates || [], // [[lng, lat], ...]
    steps,
  };
}

async function fetchWikiNearby(lat, lng, radiusMeters = 10000, limit = 15) {
  const clampedRadius = Math.min(Math.max(radiusMeters, 500), 10000);
  const url = `https://en.wikipedia.org/w/api.php?action=query&list=geosearch&gscoord=${lat}|${lng}&gsradius=${clampedRadius}&gslimit=${limit}&format=json&origin=*`;
  const data = await fetchJson(url);
  const items = data?.query?.geosearch || [];
  return items.map((it) => ({
    placeId: `wiki:${it.pageid}`,
    name: it.title,
    lat: it.lat,
    lng: it.lon,
    distMeters: it.dist,
    source: 'Wikipedia GeoSearch',
  }));
}

async function fetchOverpassNearby(lat, lng, radiusMeters = 4000) {
  const query = `[out:json][timeout:8];(node["tourism"~"attraction|museum|viewpoint|theme_park|zoo"](around:${radiusMeters},${lat},${lng});node["historic"~"monument|fort|castle|ruins|memorial"](around:${radiusMeters},${lat},${lng});node["amenity"~"restaurant|cafe|place_of_worship|fuel"](around:${radiusMeters},${lat},${lng});node["leisure"~"park|garden|nature_reserve"](around:${radiusMeters},${lat},${lng}););out body 30;`;
  const data = await fetchJson(
    'https://overpass-api.de/api/interpreter',
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: `data=${encodeURIComponent(query)}`,
    },
    9000
  );
  const elements = data?.elements || [];
  return elements
    .filter((el) => el.tags && el.tags.name)
    .map((el) => ({
      placeId: `osm:node:${el.id}`,
      name: el.tags.name,
      lat: el.lat,
      lng: el.lon,
      category:
        el.tags.tourism ||
        el.tags.historic ||
        el.tags.amenity ||
        el.tags.leisure ||
        'attraction',
      openingHours: el.tags.opening_hours || null,
      fee: el.tags.fee || null,
      wheelchair: el.tags.wheelchair || null,
      address: el.tags['addr:street'] || el.tags['addr:city'] || null,
      source: 'OpenStreetMap Overpass',
    }));
}

function sampleRoutePoints(coords, count = 3) {
  if (!Array.isArray(coords) || coords.length < 3) return [];
  const points = [];
  for (let i = 1; i <= count; i++) {
    const idx = Math.floor((coords.length * i) / (count + 1));
    const pt = coords[idx];
    if (pt && pt.length >= 2) {
      points.push({ lng: pt[0], lat: pt[1] });
    }
  }
  return points;
}

module.exports = async (req, res) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
  if (req.method === 'OPTIONS') return res.status(200).end();

  try {
    const body =
      req.method === 'POST'
        ? typeof req.body === 'string'
          ? JSON.parse(req.body)
          : req.body || {}
        : req.query || {};

    const action = body.action || 'route';

    if (action === 'nearby') {
      const lat = parseFloat(body.lat);
      const lng = parseFloat(body.lng);
      const radius = parseInt(body.radius || '4000', 10);
      if (Number.isNaN(lat) || Number.isNaN(lng)) {
        return res.status(400).json({ error: 'Invalid lat/lng' });
      }
      const [osm, wiki] = await Promise.allSettled([
        fetchOverpassNearby(lat, lng, radius),
        fetchWikiNearby(lat, lng, radius, 20),
      ]);
      return res.status(200).json({
        checkedAt: new Date().toISOString(),
        osmPlaces: osm.status === 'fulfilled' ? osm.value : [],
        wikiPlaces: wiki.status === 'fulfilled' ? wiki.value : [],
      });
    }

    const { source, destination, mode = 'Car' } = body;
    if (!source || !destination) {
      return res.status(400).json({ error: 'Missing source or destination' });
    }

    const [srcGeo, dstGeo] = await Promise.all([
      geocodePlace(source),
      geocodePlace(destination),
    ]);

    if (!srcGeo || !dstGeo) {
      return res.status(404).json({
        error: 'Could not geocode source or destination.',
        srcFound: Boolean(srcGeo),
        dstFound: Boolean(dstGeo),
      });
    }

    const isRoad = ['car', 'bike', 'bus'].includes(String(mode).toLowerCase());
    let route = null;
    if (isRoad) {
      try {
        route = await fetchOsrmRoute(srcGeo, dstGeo, 'driving');
      } catch (_) {}
    }

    const samplePts = route ? sampleRoutePoints(route.coordinates, 3) : [];
    const midwayQueries = samplePts.map((pt) =>
      fetchWikiNearby(pt.lat, pt.lng, 10000, 6).catch(() => [])
    );
    const destQueries = [
      fetchWikiNearby(dstGeo.lat, dstGeo.lng, 10000, 14).catch(() => []),
      fetchOverpassNearby(dstGeo.lat, dstGeo.lng, 6000).catch(() => []),
    ];

    const [destWiki, destOsm, ...midwayResults] = await Promise.all([
      ...destQueries,
      ...midwayQueries,
    ]);

    const enRouteStops = [];
    const seen = new Set();
    for (const list of midwayResults) {
      for (const item of list) {
        const key = item.name.toLowerCase();
        if (!seen.has(key)) {
          seen.add(key);
          enRouteStops.push(item);
        }
      }
    }

    const destinationPlaces = [];
    for (const item of [...destOsm, ...destWiki]) {
      const key = item.name.toLowerCase();
      if (!seen.has(key)) {
        seen.add(key);
        destinationPlaces.push(item);
      }
    }

    return res.status(200).json({
      checkedAt: new Date().toISOString(),
      source: srcGeo,
      destination: dstGeo,
      route: route
        ? {
            distanceKm: route.distanceKm,
            durationMinutes: route.durationMinutes,
            coordinates: route.coordinates.slice(0, 120),
          }
        : null,
      enRouteStops: enRouteStops.slice(0, 12),
      destinationPlaces: destinationPlaces.slice(0, 20),
    });
  } catch (err) {
    return res.status(500).json({ error: 'Route lookup failed' });
  }
};
