package com.proyecto.servicios.controller;

import com.proyecto.servicios.model.pago.ConciliacionRequest;
import com.proyecto.servicios.model.pago.PagoServicioRequest;
import com.proyecto.servicios.model.pago.PagoServicioResponse;
import com.proyecto.servicios.service.PagoServicioService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@Slf4j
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
    public ResponseEntity<PagoServicioResponse> consultarEstadoTransaccion(@PathVariable("idTransaccion") Integer idTransaccion) {
        return ResponseEntity.ok(pagoServicioService.consultarEstadoTransaccion(idTransaccion));
    }

    @Operation(summary = "Consultar historial paginado de transacciones del usuario")
    @GetMapping(value = "/historial", produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<com.proyecto.servicios.model.PageResponse<PagoServicioResponse>> consultarHistorialPaginado(
            @RequestParam(value = "page", defaultValue = "0") int page,
            @RequestParam(value = "size", defaultValue = "20") int size,
            @RequestParam(value = "numeroCuenta", required = false) String numeroCuenta) {
        String cta = (numeroCuenta != null && !numeroCuenta.isBlank()) ? numeroCuenta.trim() : "0278456355";
        var lista = pagoServicioService.consultarHistorial(cta);
        int total = lista.size();
        int safePage = Math.max(page, 0);
        int from = Math.min(safePage * size, total);
        int to = Math.min(from + size, total);
        var sublista = lista.subList(from, to);
        var res = com.proyecto.servicios.model.PageResponse.of(sublista, safePage, size, total);
        return ResponseEntity.ok(res);
    }

    @Operation(summary = "Consultar historial de transacciones de una cuenta bancaria")
    @GetMapping(value = "/historial/{numeroCuenta}", produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<java.util.List<PagoServicioResponse>> consultarHistorial(@PathVariable("numeroCuenta") String numeroCuenta) {
        return ResponseEntity.ok(pagoServicioService.consultarHistorial(numeroCuenta));
    }

    @Operation(summary = "Conciliar una transacción pendiente por timeout")
    @PostMapping(value = "/{idTransaccion}/conciliar", consumes = MediaType.APPLICATION_JSON_VALUE, produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<PagoServicioResponse> conciliarTransaccion(
            @PathVariable("idTransaccion") Integer idTransaccion,
            @Valid @RequestBody ConciliacionRequest request) {
        return ResponseEntity.ok(pagoServicioService.conciliarTransaccion(idTransaccion, request));
    }

    @Operation(summary = "Realizar depósito o abono a cuenta bancaria (exclusivo Administrador)")
    @PostMapping(value = "/deposito", consumes = MediaType.APPLICATION_JSON_VALUE, produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<PagoServicioResponse> realizarDeposito(
            @RequestBody java.util.Map<String, Object> req,
            @RequestHeader(value = HttpHeaders.AUTHORIZATION, required = false) String authorizationHeader) {
        validarRolAdmin(authorizationHeader);
        String cta = req.get("numCuenta") != null ? req.get("numCuenta").toString()
                : (req.get("numeroCuenta") != null ? req.get("numeroCuenta").toString() : "");
        java.math.BigDecimal monto = req.get("monto") != null ? new java.math.BigDecimal(req.get("monto").toString()) : new java.math.BigDecimal("3000.00");
        String concepto = req.get("concepto") != null ? req.get("concepto").toString() : "Depósito automático SPEI - Abono Diario Hasani";
        return ResponseEntity.ok(pagoServicioService.realizarDeposito(cta, monto, concepto));
    }

    @Operation(summary = "Realizar depósito a cuenta por número de cuenta (exclusivo Administrador)")
    @PostMapping(value = "/{numeroCuenta}/deposito", consumes = MediaType.APPLICATION_JSON_VALUE, produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<PagoServicioResponse> realizarDepositoPorCuenta(
            @PathVariable("numeroCuenta") String numeroCuenta,
            @RequestBody(required = false) java.util.Map<String, Object> req,
            @RequestHeader(value = HttpHeaders.AUTHORIZATION, required = false) String authorizationHeader) {
        validarRolAdmin(authorizationHeader);
        java.math.BigDecimal monto = (req != null && req.get("monto") != null) ? new java.math.BigDecimal(req.get("monto").toString()) : new java.math.BigDecimal("3000.00");
        String concepto = (req != null && req.get("concepto") != null) ? req.get("concepto").toString() : "Depósito automático SPEI - Abono Diario Hasani";
        return ResponseEntity.ok(pagoServicioService.realizarDeposito(numeroCuenta, monto, concepto));
    }

    private void validarRolAdmin(String authHeader) {
        if (authHeader != null && authHeader.startsWith("Bearer ") && securityConfig != null) {
            String token = authHeader.substring(7).trim();
            String rol = securityConfig.obtenerRol(token);
            if (!"ADMIN".equalsIgnoreCase(rol)) {
                throw new com.proyecto.servicios.exception.OperacionNoAutorizadaException(
                        "Operación no autorizada: Solo los administradores tienen permiso para realizar depósitos o abonos");
            }
        }
    }
}
