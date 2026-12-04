package com.proyecto.servicios.controller;

import com.proyecto.servicios.model.pago.ConciliacionRequest;
import com.proyecto.servicios.model.pago.DepositoRequest;
import com.proyecto.servicios.model.pago.PagoServicioRequest;
import com.proyecto.servicios.model.pago.PagoServicioResponse;
import com.proyecto.servicios.security.SecurityValidationUtils;
import com.proyecto.servicios.service.PagoServicioService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Positive;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.apache.commons.lang3.StringUtils;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

@Slf4j
@Validated
@RestController
@RequestMapping("/pagos")
@CrossOrigin(originPatterns = "*", allowedHeaders = "*", methods = {RequestMethod.GET, RequestMethod.POST, RequestMethod.OPTIONS, RequestMethod.PUT, RequestMethod.DELETE})
@RequiredArgsConstructor
@Tag(name = "Métodos de Pago Hasani (SendTx)", description = "Procesamiento seguro de métodos de pago Hasani / GestoPago (SendTx), idempotencia y conciliación")
public class PagoController {

    private final PagoServicioService pagoServicioService;
    private final com.proyecto.servicios.config.SecurityConfig securityConfig;

    @Operation(summary = "Procesar pago de servicio (Flujo SendTx)")
    @PostMapping(consumes = MediaType.APPLICATION_JSON_VALUE, produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<PagoServicioResponse> procesarPago(
            @Valid @RequestBody PagoServicioRequest request,
            @RequestHeader(value = HttpHeaders.AUTHORIZATION, required = false) String authorizationHeader,
            @RequestHeader(value = "X-Idempotency-Key", required = false) String idempotencyKey) {
        return ResponseEntity.ok(pagoServicioService.procesarPagoServicio(request, authorizationHeader, idempotencyKey));
    }

    @Operation(summary = "Consultar estado de una transacción de pago")
    @GetMapping(value = "/{idTransaccion:\\d+}", produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<PagoServicioResponse> consultarEstadoTransaccion(
            @PathVariable("idTransaccion") @Positive(message = "El idTransaccion debe ser positivo") Integer idTransaccion) {
        return ResponseEntity.ok(pagoServicioService.consultarEstadoTransaccion(idTransaccion));
    }

    @Operation(summary = "Generar ticket oficial (aprobado o rechazado) de una transacción")
    @GetMapping(value = "/{idTransaccion:\\d+}/ticket", produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<com.proyecto.servicios.model.pago.TicketResponse> obtenerTicket(
            @PathVariable("idTransaccion") @Positive(message = "El idTransaccion debe ser positivo") Integer idTransaccion) {
        return ResponseEntity.ok(pagoServicioService.generarTicket(idTransaccion));
    }

    @Operation(summary = "Consultar historial paginado de transacciones del usuario")
    @GetMapping(value = "/historial", produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<com.proyecto.servicios.model.PageResponse<PagoServicioResponse>> consultarHistorialPaginado(
            @RequestParam(value = "page", defaultValue = "0") @Min(value = 0, message = "La página no puede ser negativa") int page,
            @RequestParam(value = "size", defaultValue = "20") @Min(value = 1, message = "El tamaño de página mínimo es 1") @Max(value = 100, message = "El tamaño de página máximo es 100") int size,
            @RequestParam(value = "numeroCuenta", required = false) @Pattern(regexp = "^\\d{10}$", message = "El número de cuenta debe tener 10 dígitos") String numeroCuenta) {
        if (StringUtils.isBlank(numeroCuenta)) {
            throw new IllegalArgumentException("El número de cuenta es obligatorio para consultar el historial");
        }
        var lista = pagoServicioService.consultarHistorial(numeroCuenta.trim());
        int total = lista.size();
        int safePage = Math.max(page, 0);
        int safeSize = Math.min(Math.max(size, 1), 100);
        int from = Math.min(safePage * safeSize, total);
        int to = Math.min(from + safeSize, total);
        var sublista = lista.subList(from, to);
        var res = com.proyecto.servicios.model.PageResponse.of(sublista, safePage, safeSize, total);
        return ResponseEntity.ok(res);
    }

    @Operation(summary = "Consultar historial de transacciones de una cuenta bancaria")
    @GetMapping(value = "/historial/{numeroCuenta}", produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<java.util.List<PagoServicioResponse>> consultarHistorial(
            @PathVariable("numeroCuenta") @Pattern(regexp = "^\\d{10}$", message = "El número de cuenta debe tener 10 dígitos") String numeroCuenta) {
        return ResponseEntity.ok(pagoServicioService.consultarHistorial(numeroCuenta));
    }

    @Operation(summary = "Conciliar una transacción pendiente por timeout")
    @PostMapping(value = "/{idTransaccion}/conciliar", consumes = MediaType.APPLICATION_JSON_VALUE, produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<PagoServicioResponse> conciliarTransaccion(
            @PathVariable("idTransaccion") @Positive(message = "El idTransaccion debe ser positivo") Integer idTransaccion,
            @Valid @RequestBody ConciliacionRequest request) {
        return ResponseEntity.ok(pagoServicioService.conciliarTransaccion(idTransaccion, request));
    }

    @Operation(summary = "Realizar depósito o abono a cuenta bancaria (exclusivo Administrador)")
    @PostMapping(value = "/deposito", consumes = MediaType.APPLICATION_JSON_VALUE, produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<PagoServicioResponse> realizarDeposito(
            @Valid @RequestBody DepositoRequest req,
            @RequestHeader(value = HttpHeaders.AUTHORIZATION, required = false) String authorizationHeader) {
        validarRolAdmin(authorizationHeader);
        if (StringUtils.isBlank(req.getNumeroCuenta())) {
            throw new IllegalArgumentException("El número de cuenta es obligatorio para el depósito");
        }
        String concepto = StringUtils.isNotBlank(req.getConcepto())
                ? SecurityValidationUtils.sanitizarTexto(req.getConcepto())
                : "Depósito automático SPEI - Abono Diario Hasani";
        return ResponseEntity.ok(pagoServicioService.realizarDeposito(req.getNumeroCuenta().trim(), req.getMonto(), concepto));
    }

    @Operation(summary = "Realizar depósito a cuenta por número de cuenta (exclusivo Administrador)")
    @PostMapping(value = "/{numeroCuenta}/deposito", consumes = MediaType.APPLICATION_JSON_VALUE, produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<PagoServicioResponse> realizarDepositoPorCuenta(
            @PathVariable("numeroCuenta") @Pattern(regexp = "^\\d{10}$", message = "El número de cuenta debe tener 10 dígitos") String numeroCuenta,
            @Valid @RequestBody DepositoRequest req,
            @RequestHeader(value = HttpHeaders.AUTHORIZATION, required = false) String authorizationHeader) {
        validarRolAdmin(authorizationHeader);
        String concepto = StringUtils.isNotBlank(req.getConcepto())
                ? SecurityValidationUtils.sanitizarTexto(req.getConcepto())
                : "Depósito automático SPEI - Abono Diario Hasani";
        return ResponseEntity.ok(pagoServicioService.realizarDeposito(numeroCuenta.trim(), req.getMonto(), concepto));
    }

    private void validarRolAdmin(String authHeader) {
        if (StringUtils.isBlank(authHeader) || !authHeader.regionMatches(true, 0, "Bearer ", 0, 7) || securityConfig == null) {
            throw new com.proyecto.servicios.exception.OperacionNoAutorizadaException(
                    "Operación no autorizada: Se requiere autenticación de administrador");
        }
        String token = authHeader.substring(7).trim();
        if (token.isEmpty()) {
            throw new com.proyecto.servicios.exception.OperacionNoAutorizadaException(
                    "Operación no autorizada: Token de administrador vacío");
        }
        String rol = securityConfig.obtenerRol(token);
        if (!"ADMIN".equalsIgnoreCase(rol)) {
            throw new com.proyecto.servicios.exception.OperacionNoAutorizadaException(
                    "Operación no autorizada: Solo los administradores tienen permiso para realizar depósitos o abonos");
        }
    }
}
