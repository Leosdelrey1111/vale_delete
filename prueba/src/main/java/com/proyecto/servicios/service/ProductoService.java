package com.proyecto.servicios.service;

import com.proyecto.servicios.model.gestopago.GestoPagoProductListResponse;
import com.proyecto.servicios.model.gestopago.GestoPagoProductResponse;

import java.util.List;
import java.util.Map;

public interface ProductoService {

    /**
     * Consulta el catálogo de productos desde el servicio externo GestoPago.
     * Utiliza autenticación Bearer Token obtenida desde la configuración y almacena en caché Redis.
     *
     * @return Respuesta estructurada con la lista de productos y metadatos.
     */
    GestoPagoProductListResponse obtenerListaProductos();

    /**
     * Devuelve el catálogo dividido por categorías oficiales de GestoPago
     * (TELEFONIA, PAQUETES, SERVICIOS, ENTRETENIMIENTO, OTROS).
     */
    Map<String, List<GestoPagoProductResponse>> obtenerCatalogosAgrupados();

    /**
     * Desaloja el catálogo de productos almacenado en caché Redis.
     */
    void limpiarCacheProductos();
}
