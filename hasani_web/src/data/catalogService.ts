import { apiClient } from '../core/apiClient';
import type { Product } from '../domain/types';

interface RawProduct {
  idProducto?: unknown;
  idServicio?: unknown;
  codigo?: unknown;
  descripcion?: unknown;
  categoria?: unknown;
  montoMinimo?: unknown;
  montoMaximo?: unknown;
  comision?: unknown;
  activo?: unknown;
  imagenUrl?: unknown;
}

const num = (v: unknown): number | undefined => {
  const n = typeof v === 'string' ? Number(v) : v;
  return typeof n === 'number' && Number.isFinite(n) ? n : undefined;
};

export function resolveBrandLogo(name: string, code: string): string {
  const n = `${name} ${code}`.toUpperCase();
  if (n.includes('NETFLIX')) return '/logos/netflix.svg';
  if (n.includes('SPOTIFY')) return '/logos/spotify.svg';
  if (n.includes('TELCEL')) return '/logos/telcel.svg';
  if (n.includes('ATT') || n.includes('AT&T')) return '/logos/att.svg';
  if (n.includes('MOVISTAR')) return '/logos/movistar.svg';
  if (n.includes('CFE')) return '/logos/cfe.svg';
  if (n.includes('TELMEX')) return '/logos/telmex.svg';
  if (n.includes('NATURGY')) return '/logos/naturgy.svg';
  if (n.includes('IZZI')) return '/logos/izzi.svg';
  if (n.includes('TOTALPLAY')) return '/logos/totalplay.svg';
  if (n.includes('HASANI')) return '/logos/hasani.svg';
  return '/logos/hasani.svg';
}

function sanitizar(s: string): string {
  let res = s;
  try {
    if (res.includes('Ã') || res.includes('Â')) {
      const bytes = new Uint8Array([...res].map((ch) => ch.charCodeAt(0) & 0xff));
      const dec = new TextDecoder('utf-8', { fatal: false }).decode(bytes);
      if (!dec.includes('�')) res = dec;
    }
  } catch {}
  return res
    .replaceAll('MÃ©todo', 'Método')
    .replaceAll('Ã¡', 'á')
    .replaceAll('Ã©', 'é')
    .replaceAll('Ã­', 'í')
    .replaceAll('Ã³', 'ó')
    .replaceAll('Ãº', 'ú')
    .replaceAll('Ã±', 'ñ')
    .replaceAll('Ã', 'Á')
    .replaceAll('Ã‰', 'É')
    .replaceAll('Ã', 'Í')
    .replaceAll('Ã“', 'Ó')
    .replaceAll('Ãš', 'Ú')
    .replaceAll('Ã‘', 'Ñ')
    .replaceAll('MÃ©todo', 'Método')
    .replaceAll('LÃ­mite', 'Límite')
    .replaceAll('DÃ­as', 'Días')
    .replaceAll('EstÃ¡ndar', 'Estándar')
    .replaceAll('Fibra Optica', 'Fibra Óptica')
    .replaceAll('Telefonia', 'Telefonía')
    .replaceAll('Suscripcion', 'Suscripción')
    .replaceAll('Ã', 'í');
}

export function normalizeProduct(r: RawProduct): Product | null {
  const id = num(r.idProducto);
  if (id === undefined) return null;
  const rawDesc = typeof r.descripcion === 'string' ? r.descripcion : `Producto ${id}`;
  const descripcion = sanitizar(rawDesc);
  const codigo = typeof r.codigo === 'string' ? r.codigo : String(id);
  const imagenUrl = typeof r.imagenUrl === 'string' && r.imagenUrl ? r.imagenUrl : resolveBrandLogo(descripcion, codigo);

  return {
    idProducto: id,
    idServicio: typeof r.idServicio === 'number' ? r.idServicio : undefined,
    codigo,
    descripcion,
    categoria: typeof r.categoria === 'string' && r.categoria ? sanitizar(r.categoria) : 'General',
    montoMinimo: num(r.montoMinimo),
    montoMaximo: num(r.montoMaximo),
    comision: num(r.comision),
    activo: r.activo !== false,
    imagenUrl,
  };
}

/**
 * GET /productos devuelve la lista completa (GestoPagoProductListResponse).
 * Limitación documentada: búsqueda, categorías y paginación se resuelven en el cliente.
 */
export const catalogService = {
  async list(): Promise<Product[]> {
    const data = await apiClient.get<{ productos?: RawProduct[] } | RawProduct[]>('/productos');
    const raw = Array.isArray(data) ? data : (data?.productos ?? []);
    return raw.map(normalizeProduct).filter((p): p is Product => p !== null);
  },
};
