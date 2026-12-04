package com.proyecto.servicios.exception;

import com.proyecto.servicios.model.ErrorResponse;
import feign.FeignException;
import feign.RetryableException;
import jakarta.validation.ConstraintViolation;
import jakarta.validation.ConstraintViolationException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.CannotAcquireLockException;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.dao.PessimisticLockingFailureException;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.orm.ObjectOptimisticLockingFailureException;
import org.springframework.web.HttpMediaTypeNotSupportedException;
import org.springframework.web.HttpRequestMethodNotSupportedException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.MissingRequestHeaderException;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.servlet.resource.NoResourceFoundException;

/**
 * Manejo centralizado de errores con el cuerpo estandar
 * {codigo, mensaje, timestamp, detalles}. Nunca expone stack traces, SQL ni secretos.
 */
@Slf4j
@RestControllerAdvice
public class GlobalExceptionHandler {

    @ExceptionHandler(ApiException.class)
    public ResponseEntity<ErrorResponse> handleApi(ApiException ex) {
        log.warn("Error de API {} ({}): {}", ex.getCodigo(), ex.getStatus().value(), sanitizar(ex.getMessage()));
        ResponseEntity.BodyBuilder builder = ResponseEntity.status(ex.getStatus());
        if (ex instanceof DemasiadasSolicitudesException d) {
            builder.header(HttpHeaders.RETRY_AFTER, String.valueOf(d.getRetryAfterSegundos()));
        }
        return builder.body(ErrorResponse.of(ex.getCodigo(), sanitizar(ex.getMessage()), ex.getDetalles()));
    }

    @ExceptionHandler(TransaccionPendienteConciliacionException.class)
    public ResponseEntity<ErrorResponse> handlePendienteConciliacion(TransaccionPendienteConciliacionException ex) {
        log.error("Transacción PENDIENTE_CONCILIACION (Folio={}): {}", ex.getFolioInterno(), sanitizar(ex.getMessage()));
        return build(HttpStatus.GATEWAY_TIMEOUT, "PENDIENTE_CONCILIACION", ex.getMessage());
    }

    @ExceptionHandler(GestoPagoAuthException.class)
    public ResponseEntity<ErrorResponse> handleGestoPagoAuth(GestoPagoAuthException ex) {
        log.error("Error de autenticación en servicio externo: {}", sanitizar(ex.getMessage()));
        // 502 (no 401) para que los clientes no lo confundan con una sesión expirada del usuario
        return build(HttpStatus.BAD_GATEWAY, "ERROR_UPSTREAM", ex.getMessage());
    }

    @ExceptionHandler({GestoPagoTimeoutException.class, RetryableException.class})
    public ResponseEntity<ErrorResponse> handleTimeouts(Exception ex) {
        log.error("Timeout al comunicar con servicio externo: {}", sanitizar(ex.getMessage()));
        return build(HttpStatus.GATEWAY_TIMEOUT, "ERROR_UPSTREAM", "Tiempo de espera agotado al conectar con el servicio externo");
    }

    @ExceptionHandler(GestoPagoIntegrationException.class)
    public ResponseEntity<ErrorResponse> handleGestoPagoIntegration(GestoPagoIntegrationException ex) {
        log.error("Error de integración externa (código={}): {}", ex.getCodigo(), sanitizar(ex.getMessage()));
        return build(HttpStatus.BAD_GATEWAY, "ERROR_UPSTREAM", ex.getMessage());
    }

    @ExceptionHandler(FeignException.Unauthorized.class)
    public ResponseEntity<ErrorResponse> handleFeignUnauthorized(FeignException.Unauthorized ex) {
        log.error("Error 401 Unauthorized desde servicio externo");
        return build(HttpStatus.BAD_GATEWAY, "ERROR_UPSTREAM", "Credenciales o Bearer Token no autorizados para el servicio externo");
    }

    @ExceptionHandler(FeignException.class)
    public ResponseEntity<ErrorResponse> handleFeignException(FeignException ex) {
        log.error("Error en invocación Feign: status={}", ex.status());
        return build(HttpStatus.BAD_GATEWAY, "ERROR_UPSTREAM", "Error al procesar la respuesta del servicio externo: " + ex.status());
    }

    @ExceptionHandler({
            CurpDuplicadaException.class,
            RfcDuplicadoException.class,
            CorreoDuplicadoException.class,
            TransaccionDuplicadaException.class
    })
    public ResponseEntity<ErrorResponse> handleDuplicados(RuntimeException ex) {
        log.warn("Conflicto por duplicidad: {}", sanitizar(ex.getMessage()));
        return build(HttpStatus.CONFLICT, "CONFLICTO", ex.getMessage());
    }

    @ExceptionHandler({
            PessimisticLockingFailureException.class,
            CannotAcquireLockException.class,
            ObjectOptimisticLockingFailureException.class,
            DataIntegrityViolationException.class
    })
    public ResponseEntity<ErrorResponse> handleConcurrencyAndIntegrity(Exception ex) {
        log.warn("Conflicto de concurrencia o unicidad: {}", ex.getClass().getSimpleName());
        return build(HttpStatus.CONFLICT, "CONFLICTO", "Operación simultánea o duplicada detectada sobre la cuenta. Intente nuevamente.");
    }

    @ExceptionHandler({
            ClienteNotFoundException.class,
            CuentaNotFoundException.class,
            UsuarioNotFoundException.class,
            ProductoNoEncontradoException.class,
            RecursoNoEncontradoException.class
    })
    public ResponseEntity<ErrorResponse> handleNotFound(RuntimeException ex) {
        log.warn("Recurso no encontrado: {}", sanitizar(ex.getMessage()));
        return build(HttpStatus.NOT_FOUND, "NO_ENCONTRADO", ex.getMessage());
    }

    @ExceptionHandler(NoResourceFoundException.class)
    public ResponseEntity<ErrorResponse> handleNoResource(NoResourceFoundException ex) {
        return build(HttpStatus.NOT_FOUND, "NO_ENCONTRADO", "Recurso no encontrado");
    }

    @ExceptionHandler({UsuarioInactivoException.class, OperacionNoAutorizadaException.class})
    public ResponseEntity<ErrorResponse> handleForbidden(RuntimeException ex) {
        log.warn("Acceso denegado: {}", sanitizar(ex.getMessage()));
        return build(HttpStatus.FORBIDDEN, "PROHIBIDO", ex.getMessage());
    }

    @ExceptionHandler(CredencialesInvalidasException.class)
    public ResponseEntity<ErrorResponse> handleCredencialesInvalidas(CredencialesInvalidasException ex) {
        log.warn("Credenciales inválidas");
        return build(HttpStatus.UNAUTHORIZED, "CREDENCIALES_INVALIDAS", ex.getMessage());
    }

    @ExceptionHandler(NumberFormatException.class)
    public ResponseEntity<ErrorResponse> handleNumberFormat(NumberFormatException ex) {
        log.warn("Formato numérico inválido: {}", sanitizar(ex.getMessage()));
        return build(HttpStatus.BAD_REQUEST, "VALIDACION", "El formato numérico proporcionado es inválido");
    }

    @ExceptionHandler({
            ContrasenaInvalidaException.class,
            MontoInvalidoException.class,
            SaldoInsuficienteException.class,
            ClienteBusinessException.class,
            IllegalArgumentException.class,
            IllegalStateException.class
    })
    public ResponseEntity<ErrorResponse> handleBadRequest(RuntimeException ex) {
        log.warn("Validación o regla de negocio no cumplida: {}", sanitizar(ex.getMessage()));
        return build(HttpStatus.BAD_REQUEST, "VALIDACION", ex.getMessage());
    }

    @ExceptionHandler(ConstraintViolationException.class)
    public ResponseEntity<ErrorResponse> handleConstraintViolation(ConstraintViolationException ex) {
        java.util.Map<String, Object> detalles = new java.util.LinkedHashMap<>();
        ex.getConstraintViolations().forEach(v -> {
            String path = v.getPropertyPath().toString();
            String field = path.contains(".") ? path.substring(path.lastIndexOf('.') + 1) : path;
            detalles.put(field, v.getMessage());
        });
        String msg = ex.getConstraintViolations().stream()
                .findFirst().map(ConstraintViolation::getMessage).orElse("Parámetros de entrada inválidos");
        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(ErrorResponse.of("VALIDACION", sanitizar(msg), detalles));
    }

    @ExceptionHandler(HttpMessageNotReadableException.class)
    public ResponseEntity<ErrorResponse> handleNotReadable(HttpMessageNotReadableException ex) {
        log.warn("Cuerpo de solicitud ilegible: {}", ex.getClass().getSimpleName());
        return build(HttpStatus.BAD_REQUEST, "VALIDACION", "Formato o datos de petición inválidos");
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ErrorResponse> handleValidation(MethodArgumentNotValidException ex) {
        java.util.Map<String, Object> detalles = new java.util.LinkedHashMap<>();
        ex.getBindingResult().getFieldErrors().forEach(e -> detalles.put(e.getField(), e.getDefaultMessage()));
        String msg = ex.getBindingResult().getFieldErrors().stream()
                .findFirst().map(e -> e.getField() + ": " + e.getDefaultMessage())
                .orElse("Parámetros de entrada inválidos");
        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(ErrorResponse.of("VALIDACION", sanitizar(msg), detalles));
    }

    @ExceptionHandler(MissingRequestHeaderException.class)
    public ResponseEntity<ErrorResponse> handleMissingHeader(MissingRequestHeaderException ex) {
        return build(HttpStatus.BAD_REQUEST, "VALIDACION", "Falta la cabecera obligatoria: " + ex.getHeaderName());
    }

    @ExceptionHandler({MissingServletRequestParameterException.class, MethodArgumentTypeMismatchException.class})
    public ResponseEntity<ErrorResponse> handleParametros(Exception ex) {
        return build(HttpStatus.BAD_REQUEST, "VALIDACION", "Parámetros de la solicitud inválidos");
    }

    @ExceptionHandler(HttpRequestMethodNotSupportedException.class)
    public ResponseEntity<ErrorResponse> handleMetodo(HttpRequestMethodNotSupportedException ex) {
        return build(HttpStatus.METHOD_NOT_ALLOWED, "METODO_NO_PERMITIDO", "Método HTTP no soportado");
    }

    @ExceptionHandler(HttpMediaTypeNotSupportedException.class)
    public ResponseEntity<ErrorResponse> handleMediaType(HttpMediaTypeNotSupportedException ex) {
        return build(HttpStatus.UNSUPPORTED_MEDIA_TYPE, "MEDIA_TYPE_NO_SOPORTADO", "Tipo de contenido no soportado; use application/json");
    }

    @ExceptionHandler(Exception.class)
    public ResponseEntity<ErrorResponse> handleGeneric(Exception ex) {
        log.error("Error no controlado ({}): {}", ex.getClass().getSimpleName(), sanitizar(ex.getMessage()));
        return build(HttpStatus.INTERNAL_SERVER_ERROR, "ERROR_INTERNO", "Ocurrió un error interno al procesar la solicitud");
    }

    private ResponseEntity<ErrorResponse> build(HttpStatus status, String codigo, String mensaje) {
        return ResponseEntity.status(status).body(ErrorResponse.of(codigo, sanitizar(mensaje)));
    }

    private String sanitizar(String mensaje) {
        if (mensaje == null) return "Error en el procesamiento de la solicitud";
        return mensaje
                .replaceAll("(?i)Bearer\\s+[A-Z0-9\\-._~+/]+=*", "Bearer [REDACTED]")
                .replaceAll("(?i)GP-JWT-[A-Z0-9\\-]+", "[REDACTED_TOKEN]")
                .replaceAll("(?i)(password|pin|token|secret|otp)=([^,\\s&]+)", "$1=[REDACTED]");
    }
}
