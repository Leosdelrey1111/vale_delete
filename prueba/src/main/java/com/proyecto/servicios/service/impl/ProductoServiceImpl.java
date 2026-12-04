package com.proyecto.servicios.service.impl;

import com.proyecto.servicios.client.GestoPagoProductClient;
import com.proyecto.servicios.entity.gestopago.CatalogoProducto;
import com.proyecto.servicios.entity.gestopago.GestoPagoProductoEntity;
import com.proyecto.servicios.entity.gestopago.GestoPagoToken;
import com.proyecto.servicios.exception.GestoPagoAuthException;
import com.proyecto.servicios.exception.GestoPagoIntegrationException;
import com.proyecto.servicios.exception.GestoPagoTimeoutException;
import com.proyecto.servicios.model.gestopago.GestoPagoProductListResponse;
import com.proyecto.servicios.model.gestopago.GestoPagoProductResponse;
import com.proyecto.servicios.repositorys.gestopago.GestoPagoProductoRepository;
import com.proyecto.servicios.repositorys.mongo.CatalogoProductoRepository;
import com.proyecto.servicios.service.GestoPagoTokenService;
import com.proyecto.servicios.service.ProductoService;
import feign.FeignException;
import feign.RetryableException;
import lombok.extern.slf4j.Slf4j;
import org.apache.commons.lang3.StringUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

/**
 * Implementación del servicio de catálogo de productos con resiliencia, contingencia y caché Redis.
 */
@Slf4j
@Service
public class ProductoServiceImpl implements ProductoService {

    private final GestoPagoProductClient gestoPagoProductClient;
    private final GestoPagoTokenService gestoPagoTokenService;
    private final GestoPagoProductoRepository gestoPagoProductoRepository;

    @Autowired(required = false)
    private CatalogoProductoRepository catalogoProductoRepository;

    @Value("${gestopago.product.token:}")
    private String configuredToken;

    @Value("${gestopago.auth.id-distribuidor:1001}")
    private Integer idDistribuidor;

    @Value("${gestopago.auth.codigo-dispositivo:DEV_TEST_001}")
    private String codigoDispositivo;

    @Autowired
    public ProductoServiceImpl(
            GestoPagoProductClient gestoPagoProductClient,
            @Autowired(required = false) GestoPagoTokenService gestoPagoTokenService,
            @Autowired(required = false) GestoPagoProductoRepository gestoPagoProductoRepository) {
        this.gestoPagoProductClient = gestoPagoProductClient;
        this.gestoPagoTokenService = gestoPagoTokenService;
        this.gestoPagoProductoRepository = gestoPagoProductoRepository;
    }

    @Override
    @Cacheable(value = "productosCache", key = "'catalogo'", unless = "#result == null || #result.productos == null || #result.productos.isEmpty()")
    public GestoPagoProductListResponse obtenerListaProductos() {
        GestoPagoProductListResponse mongoCatalog = cargarCatalogoDesdeMongo();
        if (mongoCatalog != null && mongoCatalog.getProductos() != null && !mongoCatalog.getProductos().isEmpty()) {
            log.info("Catálogo obtenido exitosamente desde MongoDB (catalogo_productos): {} productos",
                    mongoCatalog.getProductos().size());
            return mongoCatalog;
        }

        log.info("Iniciando invocación a servicio externo GestoPago: GET /sistema/service/getProductList.do");
        long startTime = System.currentTimeMillis();

        try {
            String token = resolverBearerToken();
            String authorizationHeader = formatearBearerHeader(token);

            GestoPagoProductListResponse response = gestoPagoProductClient.getProductList(authorizationHeader);

            long duration = System.currentTimeMillis() - startTime;
            int totalProductos = (response != null && response.getProductos() != null) ? response.getProductos().size() : 0;
            log.info("Invocación a servicio externo finalizada exitosamente en {} ms. Total de productos obtenidos: {}",
                    duration, totalProductos);

            if (response != null && response.getProductos() != null && !response.getProductos().isEmpty()) {
                // Garantizar asignación de imágenes y texto limpio sin mojibake
                for (GestoPagoProductResponse p : response.getProductos()) {
                    p.setDescripcion(corregirTexto(p.getDescripcion()));
                    p.setCategoria(normalizarCategoria(corregirTexto(p.getCategoria()), p.getDescripcion()));
                    if (StringUtils.isBlank(p.getImagenUrl())) {
                        p.setImagenUrl(p.getIdServicio() != null
                                ? "/gestopago/logo/" + p.getIdServicio()
                                : resolverImagenUrl(p.getDescripcion(), p.getCodigo()));
                    }
                }
                sincronizarConPostgreSQL(response);
            }

            return response;

        } catch (Exception e) {
            long duration = System.currentTimeMillis() - startTime;
            log.warn("Servicio externo no disponible tras {} ms ({}: {}). Utilizando catálogo oficial GestoPago CSV...",
                    duration, e.getClass().getSimpleName(), e.getMessage());
            GestoPagoProductListResponse csvCatalog = cargarCatalogoGestoPagoCsv();
            if (csvCatalog != null && csvCatalog.getProductos() != null && !csvCatalog.getProductos().isEmpty()) {
                log.info("Catálogo oficial GestoPago CSV cargado exitosamente con {} productos", csvCatalog.getProductos().size());
                return csvCatalog;
            }
            GestoPagoProductListResponse local = obtenerCatalogoLocal();
            if (local != null && local.getProductos() != null && !local.getProductos().isEmpty()) {
                log.info("Catálogo local de contingencia servido exitosamente con {} productos", local.getProductos().size());
                return local;
            }
            log.info("Catálogo estático de contingencia servido directamente");
            return catalogoEstaticoFallback();
        }
    }

    /**
     * Carga el catálogo oficial de productos GestoPago desde MongoDB (colección catalogo_productos).
     */
    private GestoPagoProductListResponse cargarCatalogoDesdeMongo() {
        if (catalogoProductoRepository == null) {
            return null;
        }
        try {
            List<CatalogoProducto> docs = catalogoProductoRepository.findAllByOrderByServicioAscNombreProductoAsc();
            if (docs == null || docs.isEmpty()) {
                return null;
            }
            List<GestoPagoProductResponse> list = new ArrayList<>(docs.size());
            for (CatalogoProducto doc : docs) {
                GestoPagoProductResponse mapped = mapearProductoCatalogo(
                        doc.getServicio(),
                        doc.getNombreProducto(),
                        doc.getIdServicio(),
                        doc.getIdProducto(),
                        doc.getIdCatTipoServicio(),
                        doc.getTipoFront(),
                        doc.getPrecio(),
                        doc.getTipoReferencia(),
                        doc.getLegend(),
                        doc.getUrlLogo()
                );
                if (mapped != null) {
                    list.add(mapped);
                }
            }
            if (list.isEmpty()) {
                return null;
            }
            return GestoPagoProductListResponse.builder()
                    .codigo(0)
                    .mensaje("Catálogo oficial GestoPago obtenido desde MongoDB")
                    .productos(list)
                    .build();
        } catch (Exception ex) {
            log.warn("No fue posible consultar catálogo en MongoDB ({}), continuando con fallback: {}",
                    ex.getClass().getSimpleName(), ex.getMessage());
            return null;
        }
    }

    /**
     * Carga el catálogo oficial de productos GestoPago desde resources/gestopago/catalogo_productos.csv.
     */
    private GestoPagoProductListResponse cargarCatalogoGestoPagoCsv() {
        try (var is = getClass().getClassLoader().getResourceAsStream("gestopago/catalogo_productos.csv")) {
            if (is == null) {
                return null;
            }
            List<GestoPagoProductResponse> list = new ArrayList<>();
            try (BufferedReader reader = new BufferedReader(new InputStreamReader(is, StandardCharsets.UTF_8))) {
                String header = reader.readLine();
                if (header == null) {
                    return null;
                }
                String line;
                while ((line = reader.readLine()) != null) {
                    if (StringUtils.isBlank(line)) {
                        continue;
                    }
                    List<String> cols = parseCsvLine(line);
                    if (cols.size() < 13) {
                        continue;
                    }
                    GestoPagoProductResponse mapped = mapearProductoCatalogo(
                            cols.get(1),
                            cols.get(2),
                            parseIntOrNull(cols.get(3)),
                            parseIntOrNull(cols.get(4)),
                            parseIntOrNull(cols.get(5)),
                            parseIntOrNull(cols.get(6)),
                            parseBigDecimalOrDefault(cols.get(8), BigDecimal.ZERO),
                            cols.get(10),
                            cols.get(11),
                            cols.get(12)
                    );
                    if (mapped != null) {
                        list.add(mapped);
                    }
                }
            }
            if (list.isEmpty()) {
                return null;
            }
            return GestoPagoProductListResponse.builder()
                    .codigo(0)
                    .mensaje("Catálogo oficial GestoPago cargado exitosamente")
                    .productos(list)
                    .build();
        } catch (Exception ex) {
            log.warn("No fue posible cargar catálogo CSV de GestoPago: {}", ex.getMessage());
            return null;
        }
    }

    private GestoPagoProductResponse mapearProductoCatalogo(
            String rawServicio,
            String rawNombreProducto,
            Integer idServicio,
            Integer idProducto,
            Integer idCatTipoServicio,
            Integer tipoFront,
            BigDecimal rawPrecio,
            String rawTipoReferencia,
            String rawLegend,
            String rawUrlLogo) {
        if (idProducto == null) {
            return null;
        }
        String servicio = StringUtils.trimToEmpty(rawServicio);
        String nombreProducto = StringUtils.trimToEmpty(rawNombreProducto);
        BigDecimal precio = rawPrecio != null ? rawPrecio : BigDecimal.ZERO;
        String tipoReferencia = StringUtils.trimToNull(rawTipoReferencia);
        String legend = StringUtils.trimToNull(rawLegend);
        String urlLogo = StringUtils.trimToEmpty(rawUrlLogo);

        String descripcion;
        if (nombreProducto.isEmpty()) {
            descripcion = servicio;
        } else if (servicio.isEmpty() || nombreProducto.toLowerCase().startsWith(servicio.toLowerCase())) {
            descripcion = nombreProducto;
        } else {
            descripcion = servicio + " - " + nombreProducto;
        }

        BigDecimal montoMin = precio.compareTo(BigDecimal.ZERO) > 0 ? precio : new BigDecimal("10.00");
        BigDecimal montoMax = (tipoFront != null && tipoFront == 1 && precio.compareTo(BigDecimal.ZERO) > 0)
                ? precio
                : new BigDecimal("10000.00");

        String imagenUrl = !urlLogo.isEmpty()
                ? urlLogo
                : (idServicio != null ? "/gestopago/logo/" + idServicio : resolverImagenUrl(descripcion, "GP-" + idProducto));

        return GestoPagoProductResponse.builder()
                .idProducto(idProducto)
                .idServicio(idServicio)
                .servicio(servicio)
                .codigo("GP-" + idProducto)
                .descripcion(corregirTexto(descripcion))
                .categoria(mapearCategoriaGestoPago(idCatTipoServicio, servicio, descripcion))
                .montoMinimo(montoMin)
                .montoMaximo(montoMax)
                .comision(BigDecimal.ZERO)
                .activo(true)
                .imagenUrl(imagenUrl)
                .tipoReferencia(tipoReferencia)
                .legend(corregirTexto(legend))
                .build();
    }

    private static String mapearCategoriaGestoPago(Integer idCat, String servicio, String descripcion) {
        if (idCat != null) {
            switch (idCat) {
                case 2, 3, 4, 12, 13 -> { return "TELEFONIA"; }
                case 19 -> { return "PAQUETES"; }
                case 10, 11, 16 -> { return "ENTRETENIMIENTO"; }
                case 1, 5, 7, 8, 9, 15, 18, 50, 60 -> { return "SERVICIOS"; }
                default -> { }
            }
        }
        return normalizarCategoria("", servicio + " " + descripcion);
    }

    private static List<String> parseCsvLine(String line) {
        List<String> fields = new ArrayList<>();
        StringBuilder current = new StringBuilder();
        boolean inQuotes = false;
        for (int i = 0; i < line.length(); i++) {
            char ch = line.charAt(i);
            if (ch == '"') {
                if (inQuotes && i + 1 < line.length() && line.charAt(i + 1) == '"') {
                    current.append('"');
                    i++;
                } else {
                    inQuotes = !inQuotes;
                }
            } else if (ch == ',' && !inQuotes) {
                fields.add(current.toString());
                current.setLength(0);
            } else {
                current.append(ch);
            }
        }
        fields.add(current.toString());
        return fields;
    }

    private static Integer parseIntOrNull(String value) {
        try {
            return StringUtils.isBlank(value) ? null : Integer.parseInt(value.trim());
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private static BigDecimal parseBigDecimalOrDefault(String value, BigDecimal fallback) {
        try {
            return StringUtils.isBlank(value) ? fallback : new BigDecimal(value.trim());
        } catch (NumberFormatException e) {
            return fallback;
        }
    }

    private GestoPagoProductListResponse catalogoEstaticoFallback() {
        List<GestoPagoProductResponse> list = List.of(
                GestoPagoProductResponse.builder().idProducto(1).codigo("PROD-NETFLIX").descripcion("Tarjeta de Regalo / Pago Netflix").categoria("ENTRETENIMIENTO").montoMinimo(new java.math.BigDecimal("100.00")).montoMaximo(new java.math.BigDecimal("1000.00")).comision(java.math.BigDecimal.ZERO).activo(true).imagenUrl("/logos/netflix.svg").build(),
                GestoPagoProductResponse.builder().idProducto(2).codigo("PROD-SPOTIFY").descripcion("Spotify Premium / Recarga").categoria("ENTRETENIMIENTO").montoMinimo(new java.math.BigDecimal("50.00")).montoMaximo(new java.math.BigDecimal("500.00")).comision(java.math.BigDecimal.ZERO).activo(true).imagenUrl("/logos/spotify.svg").build(),
                GestoPagoProductResponse.builder().idProducto(3).codigo("PROD-TELCEL").descripcion("Recarga Saldo Telcel").categoria("TELEFONIA").montoMinimo(new java.math.BigDecimal("20.00")).montoMaximo(new java.math.BigDecimal("500.00")).comision(java.math.BigDecimal.ZERO).activo(true).imagenUrl("/logos/telcel.svg").build(),
                GestoPagoProductResponse.builder().idProducto(4).codigo("PROD-ATT").descripcion("Recarga AT&T Tiempo Aire").categoria("TELEFONIA").montoMinimo(new java.math.BigDecimal("30.00")).montoMaximo(new java.math.BigDecimal("500.00")).comision(java.math.BigDecimal.ZERO).activo(true).imagenUrl("/logos/att.svg").build(),
                GestoPagoProductResponse.builder().idProducto(5).codigo("PROD-MOVISTAR").descripcion("Recarga Movistar Saldo").categoria("TELEFONIA").montoMinimo(new java.math.BigDecimal("20.00")).montoMaximo(new java.math.BigDecimal("500.00")).comision(java.math.BigDecimal.ZERO).activo(true).imagenUrl("/logos/movistar.svg").build(),
                GestoPagoProductResponse.builder().idProducto(6).codigo("PROD-CFE").descripcion("Pago de Luz CFE").categoria("SERVICIOS").montoMinimo(new java.math.BigDecimal("50.00")).montoMaximo(new java.math.BigDecimal("10000.00")).comision(new java.math.BigDecimal("12.00")).activo(true).imagenUrl("/logos/cfe.svg").build(),
                GestoPagoProductResponse.builder().idProducto(7).codigo("PROD-TELMEX").descripcion("Pago de Recibo Telmex").categoria("SERVICIOS").montoMinimo(new java.math.BigDecimal("100.00")).montoMaximo(new java.math.BigDecimal("5000.00")).comision(new java.math.BigDecimal("10.00")).activo(true).imagenUrl("/logos/telmex.svg").build(),
                GestoPagoProductResponse.builder().idProducto(8).codigo("PROD-NATURGY").descripcion("Pago de Gas Naturgy").categoria("SERVICIOS").montoMinimo(new java.math.BigDecimal("50.00")).montoMaximo(new java.math.BigDecimal("5000.00")).comision(new java.math.BigDecimal("12.00")).activo(true).imagenUrl("/logos/naturgy.svg").build(),
                GestoPagoProductResponse.builder().idProducto(9).codigo("PROD-IZZI").descripcion("Pago de Servicio izzi Telecom").categoria("SERVICIOS").montoMinimo(new java.math.BigDecimal("100.00")).montoMaximo(new java.math.BigDecimal("5000.00")).comision(new java.math.BigDecimal("10.00")).activo(true).imagenUrl("/logos/izzi.svg").build(),
                GestoPagoProductResponse.builder().idProducto(10).codigo("PROD-TOTALPLAY").descripcion("Pago de Totalplay Internet").categoria("SERVICIOS").montoMinimo(new java.math.BigDecimal("100.00")).montoMaximo(new java.math.BigDecimal("5000.00")).comision(new java.math.BigDecimal("10.00")).activo(true).imagenUrl("/logos/totalplay.svg").build(),
                GestoPagoProductResponse.builder().idProducto(101).codigo("PROD-HASANI").descripcion("Hasani Pay Demo Service").categoria("SERVICIOS").montoMinimo(new java.math.BigDecimal("10.00")).montoMaximo(new java.math.BigDecimal("1000.00")).comision(java.math.BigDecimal.ZERO).activo(true).imagenUrl("/logos/hasani.svg").build()
        );
        return GestoPagoProductListResponse.builder()
                .codigo(0)
                .mensaje("Catálogo local de contingencia servido exitosamente")
                .productos(list)
                .build();
    }

    private GestoPagoProductListResponse obtenerCatalogoLocal() {
        if (gestoPagoProductoRepository == null) return catalogoEstaticoFallback();
        try {
            var entities = gestoPagoProductoRepository.findAll();
            if (entities.isEmpty()) return catalogoEstaticoFallback();
            List<GestoPagoProductResponse> list = entities.stream()
                    .filter(e -> Boolean.TRUE.equals(e.getActivo()))
                    .map(e -> GestoPagoProductResponse.builder()
                            .idProducto(e.getIdProducto())
                            .codigo(e.getCodigo())
                            .descripcion(corregirTexto(e.getDescripcion()))
                            .categoria(normalizarCategoria(corregirTexto(e.getCategoria()), e.getDescripcion()))
                            .montoMinimo(e.getMontoMinimo())
                            .montoMaximo(e.getMontoMaximo())
                            .comision(e.getComision())
                            .activo(e.getActivo())
                            .imagenUrl(resolverImagenUrl(e.getDescripcion(), e.getCodigo()))
                            .build())
                    .toList();
            if (list.isEmpty()) return catalogoEstaticoFallback();
            return GestoPagoProductListResponse.builder()
                    .codigo(0)
                    .mensaje("Catálogo obtenido exitosamente")
                    .productos(list)
                    .build();
        } catch (Exception ex) {
            log.error("Error al leer catálogo local: {}", ex.getMessage());
            return catalogoEstaticoFallback();
        }
    }

    /**
     * Resuelve el token de autenticación:
     * 1. Consulta si existe un token activo persistido en base de datos.
     * 2. En caso de no existir o no estar configurado el servicio de BD, utiliza el token provisto en application.properties.
     */
    private String resolverBearerToken() {
        if (gestoPagoTokenService != null && idDistribuidor != null && StringUtils.isNotBlank(codigoDispositivo)) {
            try {
                Optional<GestoPagoToken> tokenActivo = gestoPagoTokenService.obtenerTokenActivo(idDistribuidor, codigoDispositivo);
                if (tokenActivo.isPresent() && StringUtils.isNotBlank(tokenActivo.get().getToken())) {
                    log.debug("Utilizando token activo obtenido desde base de datos");
                    return tokenActivo.get().getToken();
                }
            } catch (Exception e) {
                log.warn("No fue posible obtener token desde base de datos, usando fallback de configuración: {}", e.getMessage());
            }
        }

        if (StringUtils.isNotBlank(configuredToken)) {
            log.debug("Utilizando token configurado en application.properties");
            return configuredToken;
        }

        throw new GestoPagoAuthException("No se encontró ningún Bearer Token configurado o disponible para la integración");
    }

    @Override
    public java.util.Map<String, List<GestoPagoProductResponse>> obtenerCatalogosAgrupados() {
        GestoPagoProductListResponse lista = obtenerListaProductos();
        java.util.Map<String, List<GestoPagoProductResponse>> agrupados = new java.util.LinkedHashMap<>();
        agrupados.put("TELEFONIA", new java.util.ArrayList<>());
        agrupados.put("PAQUETES", new java.util.ArrayList<>());
        agrupados.put("SERVICIOS", new java.util.ArrayList<>());
        agrupados.put("ENTRETENIMIENTO", new java.util.ArrayList<>());
        agrupados.put("OTROS", new java.util.ArrayList<>());

        if (lista != null && lista.getProductos() != null) {
            for (GestoPagoProductResponse p : lista.getProductos()) {
                String cat = normalizarCategoria(p.getCategoria(), p.getDescripcion());
                p.setCategoria(cat);
                agrupados.computeIfAbsent(cat, k -> new java.util.ArrayList<>()).add(p);
            }
        }
        agrupados.entrySet().removeIf(e -> e.getValue().isEmpty());
        return agrupados;
    }

    public static String normalizarCategoria(String categoria, String descripcion) {
        String c = (categoria != null ? categoria : "").trim().toUpperCase();
        String d = (descripcion != null ? descripcion : "").trim().toUpperCase();
        if (c.contains("PAQUETE") || c.contains("INTERNET") || d.contains("PAQUETE") || d.contains("AMIGO SIN LIMITE")) {
            return "PAQUETES";
        }
        if (c.contains("TELEFON") || c.contains("RECARGA") || c.contains("TIEMPO AIRE") || c.contains("TAE")
                || d.contains("TELCEL") || d.contains("MOVISTAR") || d.contains("AT&T") || d.contains("ATT") || d.contains("UNEFON") || d.contains("BAIT")) {
            return "TELEFONIA";
        }
        if (c.contains("ENTRETENIMIENTO") || c.contains("PIN") || c.contains("JUEGO") || c.contains("GIFT") || c.contains("STREAM")
                || d.contains("NETFLIX") || d.contains("SPOTIFY") || d.contains("XBOX") || d.contains("PLAYSTATION") || d.contains("AMAZON") || d.contains("GOOGLE PLAY")) {
            return "ENTRETENIMIENTO";
        }
        if (c.contains("SERVICIO") || c.contains("LUZ") || c.contains("AGUA") || c.contains("GAS") || c.contains("TV")
                || d.contains("CFE") || d.contains("TELMEX") || d.contains("IZZI") || d.contains("TOTALPLAY") || d.contains("NATURGY")) {
            return "SERVICIOS";
        }
        return c.isEmpty() ? "OTROS" : c;
    }

    @Override
    @CacheEvict(value = "productosCache", allEntries = true)
    public void limpiarCacheProductos() {
        log.info("Caché de productos en Redis invalidada exitosamente.");
    }

    /**
     * Tarea programada diaria a las 06:00 AM para sincronizar automáticamente el catálogo externo con PostgreSQL.
     */
    @Scheduled(cron = "${app.catalogo.cron-sincronizacion:0 0 6 * * ?}")
    public void tareaProgramadaSincronizacion() {
        log.info("Iniciando tarea programada de sincronización de catálogo de productos GestoPago...");
        try {
            limpiarCacheProductos();
            obtenerListaProductos();
            log.info("Tarea programada de sincronización de catálogo completada exitosamente.");
        } catch (Exception e) {
            log.error("Error en tarea programada de sincronización de catálogo: {}", e.getMessage());
        }
    }

    public void sincronizarCatalogoProductosCron() {
        tareaProgramadaSincronizacion();
    }

    /**
     * Sincroniza los productos obtenidos de la API externa con la base de datos PostgreSQL local.
     */
    private void sincronizarConPostgreSQL(GestoPagoProductListResponse response) {
        if (gestoPagoProductoRepository == null) {
            log.debug("GestoPagoProductoRepository no disponible, se omite sincronización en BD.");
            return;
        }

        try {
            List<GestoPagoProductResponse> productos = response.getProductos();
            for (GestoPagoProductResponse prod : productos) {
                if (prod.getCodigo() == null) continue;

                GestoPagoProductoEntity entity = gestoPagoProductoRepository.findByCodigo(prod.getCodigo())
                        .orElse(GestoPagoProductoEntity.builder()
                                .codigo(prod.getCodigo())
                                .build());

                entity.setIdProducto(prod.getIdProducto());
                entity.setDescripcion(prod.getDescripcion());
                entity.setCategoria(prod.getCategoria());
                entity.setMontoMinimo(prod.getMontoMinimo());
                entity.setMontoMaximo(prod.getMontoMaximo());
                entity.setComision(prod.getComision());
                entity.setActivo(!Boolean.FALSE.equals(prod.getActivo()));
                entity.setFechaSincronizacion(LocalDateTime.now());

                gestoPagoProductoRepository.save(entity);
            }
            log.info("Catálogo de productos sincronizado exitosamente en PostgreSQL");
        } catch (Exception e) {
            log.warn("No fue posible guardar en PostgreSQL: {}", e.getMessage());
        }
    }

    /**
     * Resuelve el logo vectorial de la compañía de acuerdo al nombre o código del producto.
     */
    public static String resolverImagenUrl(String descripcion, String codigo) {
        String n = ((descripcion != null ? descripcion : "") + " " + (codigo != null ? codigo : "")).toUpperCase();
        if (n.contains("NETFLIX")) return "/logos/netflix.svg";
        if (n.contains("SPOTIFY")) return "/logos/spotify.svg";
        if (n.contains("TELCEL")) return "/logos/telcel.svg";
        if (n.contains("ATT") || n.contains("AT&T")) return "/logos/att.svg";
        if (n.contains("MOVISTAR")) return "/logos/movistar.svg";
        if (n.contains("CFE")) return "/logos/cfe.svg";
        if (n.contains("TELMEX")) return "/logos/telmex.svg";
        if (n.contains("NATURGY")) return "/logos/naturgy.svg";
        if (n.contains("IZZI")) return "/logos/izzi.svg";
        if (n.contains("TOTALPLAY")) return "/logos/totalplay.svg";
        if (n.contains("HASANI")) return "/logos/hasani.svg";
        return "/logos/hasani.svg";
    }

    public static String corregirTexto(String texto) {
        if (texto == null) return null;
        String s = texto;
        if (s.contains("\u00C3") || s.contains("Ã") || s.contains("\u00C2") || s.contains("Â")) {
            try {
                byte[] bytes = s.getBytes(java.nio.charset.StandardCharsets.ISO_8859_1);
                String recovered = new String(bytes, java.nio.charset.StandardCharsets.UTF_8);
                if (!recovered.contains("\uFFFD")) {
                    s = recovered;
                }
            } catch (Exception ignored) {}
        }
        return s
                .replace("MÃ©todo", "Método")
                .replace("MÃ\u00A9todo", "Método")
                .replace("LÃ­mite", "Límite")
                .replace("DÃ­as", "Días")
                .replace("EstÃ¡ndar", "Estándar")
                .replace("Fibra Optica", "Fibra Óptica")
                .replace("Telefonia", "Telefonía")
                .replace("Suscripcion", "Suscripción")
                .replace("Ã©", "é")
                .replace("Ã¡", "á")
                .replace("Ã­", "í")
                .replace("Ã³", "ó")
                .replace("Ãº", "ú")
                .replace("Ã±", "ñ")
                .replace("Ã‰", "É")
                .replace("Ã“", "Ó")
                .replace("Ãš", "Ú")
                .replace("Ã‘", "Ñ");
    }

    /**
     * Formatea el header de autorización agregando el prefijo Bearer si no está presente.
     */
    private String formatearBearerHeader(String token) {
        if (token == null) {
            throw new GestoPagoAuthException("El token de autenticación no puede ser nulo");
        }
        String cleanToken = token.trim();
        if (cleanToken.toLowerCase().startsWith("bearer ")) {
            return cleanToken;
        }
        return "Bearer " + cleanToken;
    }
}
