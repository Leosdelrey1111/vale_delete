import { useEffect, useState } from 'react';
import { isSafeImageUrl } from '../domain/validators';

interface Props {
  src?: string;
  name: string;
  code?: string;
  className?: string;
}

const SERVICE_COLORS = [
  '#1d4ed8', '#0f766e', '#7c3aed', '#b45309', '#be123c', '#0369a1', '#4338ca', '#15803d',
];

function extractServiceTitle(name: string): string {
  const clean = name.trim();
  if (!clean) return 'Servicio';
  const sep = clean.indexOf(' - ');
  return (sep > 0 ? clean.slice(0, sep) : clean).trim();
}

function pickServiceColor(title: string): string {
  let hash = 0;
  for (let i = 0; i < title.length; i++) {
    hash = (hash * 31 + title.charCodeAt(i)) | 0;
  }
  return SERVICE_COLORS[Math.abs(hash) % SERVICE_COLORS.length];
}

function getInitials(title: string): string {
  const words = title.split(/\s+/).filter(Boolean);
  if (words.length >= 2) {
    return `${words[0][0]}${words[1][0]}`.toUpperCase();
  }
  return title.slice(0, 2).toUpperCase();
}

/** Imagen con logos oficiales de GestoPago y badge limpio del propio servicio si GestoPago no tiene PNG. */
export function ProductImage({ src, name, className = '' }: Props) {
  const [failed, setFailed] = useState(false);
  useEffect(() => {
    setFailed(false);
  }, [src]);

  const isLegacyLocalSvg = typeof src === 'string' && src.startsWith('/logos/');
  const useRemoteSrc = !failed && !isLegacyLocalSvg && isSafeImageUrl(src);

  if (!useRemoteSrc) {
    const title = extractServiceTitle(name);
    const color = pickServiceColor(title);
    const initials = getInitials(title);

    return (
      <div className={`product-img-wrap ${className}`}>
        <div className="service-brand-badge" style={{ borderColor: `${color}33`, background: `${color}0d` }}>
          <span className="service-brand-avatar" style={{ background: color }}>
            {initials}
          </span>
          <span className="service-brand-title" style={{ color }}>
            {title}
          </span>
        </div>
      </div>
    );
  }

  return (
    <div className={`product-img-wrap ${className}`}>
      <img
        className="product-img-element"
        src={src}
        alt={name}
        loading="lazy"
        onError={() => {
          if (!failed) {
            setFailed(true);
          }
        }}
      />
    </div>
  );
}
