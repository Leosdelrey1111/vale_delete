import { useState } from 'react';
import { isSafeImageUrl } from '../domain/validators';
import { resolveBrandLogo } from '../data/catalogService';

interface Props {
  src?: string;
  name: string;
  code?: string;
  className?: string;
}

/** Imagen con soporte de logos SVG de marcas oficiales y fondo corporativo limpio. */
export function ProductImage({ src, name, code = '', className = '' }: Props) {
  const [failed, setFailed] = useState(false);
  const brandLogo = resolveBrandLogo(name, code);
  const effectiveSrc = !failed && isSafeImageUrl(src) ? src : brandLogo;

  return (
    <div className={`product-img-wrap ${className}`}>
      <img
        className="product-img-element"
        src={effectiveSrc}
        alt={name}
        loading="lazy"
        onError={() => {
          if (!failed && effectiveSrc !== brandLogo) {
            setFailed(true);
          }
        }}
      />
    </div>
  );
}
