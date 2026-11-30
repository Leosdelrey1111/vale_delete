import { useEffect } from 'react';
import { Link, useParams } from 'react-router-dom';
import { ErrorState, Loading } from '../../components/States';
import { ProductImage } from '../../components/ProductImage';
import { formatMoney } from '../../components/format';
import { PurchasePanel } from '../purchase/PurchasePanel';
import { useCatalogStore } from './catalogStore';

export function ProductDetailPage() {
  const { id } = useParams();
  const { items, status, error, load } = useCatalogStore();

  useEffect(() => {
    void load();
  }, [load]);

  const product = items.find((p) => String(p.idProducto) === id);

  if (status === 'loading' || status === 'idle') return <Loading />;
  if (status === 'error') return <ErrorState message={error ?? 'Error'} onRetry={() => void load(true)} />;
  if (!product)
    return (
      <div className="state">
        <p>Producto no encontrado.</p>
        <Link to="/">Volver al catálogo</Link>
      </div>
    );

  return (
    <section className="detail">
      <Link to="/">← Catálogo</Link>
      <div className="detail-grid">
        <div className="card">
          <ProductImage src={product.imagenUrl} name={product.descripcion} code={product.codigo} className="large" />
          <h1>{product.descripcion}</h1>
          <p className="muted">
            {product.categoria} · Código {product.codigo}
          </p>
          {product.montoMinimo !== undefined && product.montoMaximo !== undefined && (
            <p>
              Rango: {formatMoney(product.montoMinimo)} – {formatMoney(product.montoMaximo)}
            </p>
          )}
          {product.comision !== undefined && <p>Comisión: {formatMoney(product.comision)}</p>}
        </div>
        <PurchasePanel product={product} />
      </div>
    </section>
  );
}
