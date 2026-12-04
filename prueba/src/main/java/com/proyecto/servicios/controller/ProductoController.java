package com.proyecto.servicios.controller;

import com.proyecto.servicios.model.gestopago.GestoPagoProductListResponse;
import com.proyecto.servicios.service.ProductoService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@Slf4j
@RestController
@RequestMapping("/productos")
@Tag(name = "Productos", description = "Operaciones de consulta de catálogo de productos externos")
public class ProductoController {

    private final ProductoService productoService;

    @Autowired
    public ProductoController(ProductoService productoService) {
        this.productoService = productoService;
    }

    @Operation(summary = "Obtener lista de productos", description = "Consulta el catálogo de productos desde el servicio externo GestoPago (opcionalmente filtrado por categoría)")
    @ApiResponses(value = {
            @ApiResponse(responseCode = "200", description = "Catálogo de productos obtenido exitosamente"),
            @ApiResponse(responseCode = "401", description = "Error de autenticación o token inválido"),
            @ApiResponse(responseCode = "502", description = "Error en el servicio externo"),
            @ApiResponse(responseCode = "504", description = "Tiempo de espera agotado al consultar el servicio externo")
    })
    @GetMapping(
            produces = MediaType.APPLICATION_JSON_VALUE
    )
    public ResponseEntity<GestoPagoProductListResponse> obtenerListaProductos(
            @org.springframework.web.bind.annotation.RequestParam(value = "categoria", required = false) String categoria) {
        log.info("Petición recibida en GET /productos (categoria={})", categoria);
        GestoPagoProductListResponse response = productoService.obtenerListaProductos();
        if (categoria != null && !categoria.isBlank() && response != null && response.getProductos() != null) {
            String catFiltro = categoria.trim().toUpperCase();
            var filtrados = response.getProductos().stream()
                    .filter(p -> catFiltro.equalsIgnoreCase(p.getCategoria()))
                    .toList();
            return ResponseEntity.ok(GestoPagoProductListResponse.builder()
                    .codigo(response.getCodigo())
                    .mensaje(response.getMensaje())
                    .productos(filtrados)
                    .build());
        }
        return ResponseEntity.ok(response);
    }

    @Operation(summary = "Obtener catálogos divididos por categoría GestoPago", description = "Devuelve los productos agrupados por catálogo (TELEFONIA, PAQUETES, SERVICIOS, ENTRETENIMIENTO, OTROS)")
    @GetMapping(value = "/catalogos", produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<java.util.Map<String, java.util.List<com.proyecto.servicios.model.gestopago.GestoPagoProductResponse>>> obtenerCatalogosAgrupados() {
        return ResponseEntity.ok(productoService.obtenerCatalogosAgrupados());
    }

    @Operation(summary = "Limpiar caché de productos en Redis", description = "Invalida la caché de productos almacenada en Redis")
    @org.springframework.web.bind.annotation.DeleteMapping("/cache")
    public ResponseEntity<Void> limpiarCache() {
        log.info("Petición recibida en DELETE /productos/cache");
        productoService.limpiarCacheProductos();
        return ResponseEntity.noContent().build();
    }
}
