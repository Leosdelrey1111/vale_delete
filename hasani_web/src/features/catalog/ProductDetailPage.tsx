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
      <div className="detail-topbar">
        <Link to="/" className="back-pill">
          ← Volver al catálogo
        </Link>
      </div>
      <div className="detail-grid">
        <div className="card detail-summary">
          <ProductImage src={product.imagenUrl} name={product.descripcion} code={product.codigo} className="large" />
          <div className="detail-badges">
            <span className="product-badge">{product.categoria === 'METODO_PAGO' ? 'MÉTODO DE PAGO' : product.categoria}</span>
            <span className="detail-code">Código {product.codigo}</span>
          </div>
          <h1 className="detail-title">{product.descripcion}</h1>

          <dl className="spec-list">
            {product.montoMinimo !== undefined && product.montoMaximo !== undefined && (
              <div className="spec-row">
                <dt>Rango permitido</dt>
                <dd>{formatMoney(product.montoMinimo)} – {formatMoney(product.montoMaximo)}</dd>
              </div>
            )}
            <div className="spec-row">
              <dt>Comisión Hasani</dt>
              <dd className="spec-ok">{product.comision !== undefined ? formatMoney(product.comision) : '$0.00 MXN'}</dd>
            </div>
            <div className="spec-row">
              <dt>Proveedor</dt>
              <dd>GestoPago · En línea</dd>
            </div>
            <div className="spec-row">
              <dt>Comprobante</dt>
              <dd>Ticket oficial + correo</dd>
            </div>
          </dl>
        </div>
        <PurchasePanel product={product} />
      </div>
    </section>
  );
}
