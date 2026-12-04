package com.proyecto.servicios.controller;

import com.proyecto.servicios.entity.gestopago.GestoPagoToken;
import com.proyecto.servicios.service.GestoPagoTokenService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.extern.slf4j.Slf4j;
import org.apache.commons.lang3.StringUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;

@Slf4j
@RestController
@RequestMapping("/gestopago")
@Tag(name = "GestoPago Logos", description = "Proxy y caché en memoria para logos oficiales de servicios GestoPago")
public class GestoPagoLogoController {

    private static final MediaType IMAGE_PNG = MediaType.IMAGE_PNG;
    private static final Map<Integer, Integer> FALLBACK_SERVICE_LOGO_IDS = Map.of(
            3571, 133,
            3584, 133,
            159, 133,
            160, 133,
            734, 133,
            917, 133
    );

    private final GestoPagoTokenService gestoPagoTokenService;
    private final Map<Integer, byte[]> logoCache = new ConcurrentHashMap<>();
    private final HttpClient httpClient = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(5))
            .followRedirects(HttpClient.Redirect.NORMAL)
            .build();

    @Value("${gestopago.logo.base-url:https://gestopago.portalventas.net/sistema/images/gestopago/servicios}")
    private String logoBaseUrl;

    @Value("${gestopago.api-key:YSX1HpAFum4TpCecyFBxs4eIjAlbhKqK6fpcSQp8}")
    private String apiKey;

    @Value("${gestopago.product.token:}")
    private String configuredProductToken;

    @Value("${gestopago.transaction.token:}")
    private String configuredTransactionToken;

    @Value("${gestopago.auth.id-distribuidor:1001}")
    private Integer idDistribuidor;

    @Value("${gestopago.auth.codigo-dispositivo:DEV_TEST_001}")
    private String codigoDispositivo;

    @Autowired
    public GestoPagoLogoController(@Autowired(required = false) GestoPagoTokenService gestoPagoTokenService) {
        this.gestoPagoTokenService = gestoPagoTokenService;
    }

    @Operation(summary = "Obtener logo PNG de servicio GestoPago", description = "Descarga y cachea el logo oficial desde GestoPago usando Authorization Bearer y X-API-Key, con respaldo 79.png")
    @GetMapping(value = {"/logo/{idServicio}", "//logo/{idServicio}"}, produces = MediaType.IMAGE_PNG_VALUE)
    public ResponseEntity<byte[]> obtenerLogoServicio(@PathVariable("idServicio") Integer idServicio) {
        if (idServicio == null || idServicio <= 0) {
            return ResponseEntity.badRequest().build();
        }

        byte[] cached = logoCache.get(idServicio);
        if (cached != null && cached.length > 0) {
            return pngResponse(cached);
        }

        byte[] bytes = fetchLogoBytes(idServicio);
        if (bytes == null) {
            Integer fallbackId = FALLBACK_SERVICE_LOGO_IDS.getOrDefault(idServicio, 79);
            bytes = logoCache.get(fallbackId);
            if (bytes == null) {
                bytes = fetchLogoBytes(fallbackId);
                if (bytes != null && bytes.length > 0) {
                    logoCache.put(fallbackId, bytes);
                }
            }
            if (bytes == null && fallbackId != 79) {
                bytes = logoCache.get(79);
                if (bytes == null) {
                    bytes = fetchLogoBytes(79);
                    if (bytes != null && bytes.length > 0) {
                        logoCache.put(79, bytes);
                    }
                }
            }
        }
        if (bytes != null && bytes.length > 0) {
            logoCache.put(idServicio, bytes);
            return pngResponse(bytes);
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).build();
    }

    private byte[] fetchLogoBytes(Integer idServicio) {
        String base = StringUtils.removeEnd(StringUtils.trimToEmpty(logoBaseUrl), "/");
        String targetUrl = base + "/" + idServicio + ".png";

        try {
            HttpRequest.Builder reqBuilder = HttpRequest.newBuilder()
                    .uri(URI.create(targetUrl))
                    .timeout(Duration.ofSeconds(6))
                    .GET();

            String bearer = resolverBearerHeader();
            if (StringUtils.isNotBlank(bearer)) {
                reqBuilder.header(HttpHeaders.AUTHORIZATION, bearer);
            }
            if (StringUtils.isNotBlank(apiKey)) {
                reqBuilder.header("X-API-Key", apiKey.trim());
            }

            HttpResponse<byte[]> resp = httpClient.send(reqBuilder.build(), HttpResponse.BodyHandlers.ofByteArray());
            if (resp.statusCode() >= 200 && resp.statusCode() < 300 && resp.body() != null && resp.body().length > 0) {
                return resp.body();
            }
            log.debug("GestoPago logo {} respondió HTTP {}", idServicio, resp.statusCode());
            return null;
        } catch (Exception ex) {
            log.debug("No se pudo descargar logo GestoPago {}: {}", idServicio, ex.getMessage());
            return null;
        }
    }

    private ResponseEntity<byte[]> pngResponse(byte[] bytes) {
        return ResponseEntity.ok()
                .contentType(IMAGE_PNG)
                .cacheControl(CacheControl.maxAge(24, TimeUnit.HOURS).cachePublic())
                .body(bytes);
    }

    private String resolverBearerHeader() {
        String token = null;
        if (gestoPagoTokenService != null && idDistribuidor != null && StringUtils.isNotBlank(codigoDispositivo)) {
            try {
                Optional<GestoPagoToken> active = gestoPagoTokenService.obtenerTokenActivo(idDistribuidor, codigoDispositivo);
                if (active.isPresent() && StringUtils.isNotBlank(active.get().getToken())) {
                    token = active.get().getToken();
                }
            } catch (Exception ignored) {
            }
        }
        if (StringUtils.isBlank(token)) {
            token = StringUtils.firstNonBlank(configuredProductToken, configuredTransactionToken);
        }
        if (StringUtils.isBlank(token)) {
            return null;
        }
        String clean = token.trim();
        return clean.toLowerCase().startsWith("bearer ") ? clean : "Bearer " + clean;
    }
}
