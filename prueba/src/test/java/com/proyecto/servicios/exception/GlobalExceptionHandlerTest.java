package com.proyecto.servicios.exception;

import com.proyecto.servicios.model.GenericResponse;
import feign.FeignException;
import jakarta.validation.ConstraintViolation;
import jakarta.validation.ConstraintViolationException;
import jakarta.validation.Path;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.core.MethodParameter;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.validation.BeanPropertyBindingResult;
import org.springframework.validation.FieldError;
import org.springframework.web.bind.MethodArgumentNotValidException;

import java.util.Set;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class GlobalExceptionHandlerTest {

    private final GlobalExceptionHandler handler = new GlobalExceptionHandler();

    @Test
    @DisplayName("handlePendienteConciliacion debe retornar 504 GATEWAY_TIMEOUT")
    void testHandlePendienteConciliacion() {
        ResponseEntity<GenericResponse> response = handler.handlePendienteConciliacion(
                new TransaccionPendienteConciliacionException("Pendiente", "FOLIO-1"));

        assertEquals(HttpStatus.GATEWAY_TIMEOUT, response.getStatusCode());
    }

    @Test
    @DisplayName("handleGestoPagoAuth debe retornar 401 UNAUTHORIZED")
    void testHandleGestoPagoAuth() {
        ResponseEntity<GenericResponse> response = handler.handleGestoPagoAuth(
                new GestoPagoAuthException("Auth error"));

        assertEquals(HttpStatus.UNAUTHORIZED, response.getStatusCode());
    }

    @Test
    @DisplayName("handleTimeouts debe retornar 504 GATEWAY_TIMEOUT")
    void testHandleTimeouts() {
        ResponseEntity<GenericResponse> response = handler.handleTimeouts(
                new GestoPagoTimeoutException("Timeout"));

        assertEquals(HttpStatus.GATEWAY_TIMEOUT, response.getStatusCode());
    }

    @Test
    @DisplayName("handleGestoPagoIntegration debe mapear todos los constructores a 502 BAD_GATEWAY")
    void testHandleGestoPagoIntegration() {
        assertEquals(HttpStatus.BAD_GATEWAY, handler.handleGestoPagoIntegration(
                new GestoPagoIntegrationException("Fallo externo", 502)).getStatusCode());
        assertEquals(HttpStatus.BAD_GATEWAY, handler.handleGestoPagoIntegration(
                new GestoPagoIntegrationException("Sin codigo")).getStatusCode());
        assertEquals(HttpStatus.BAD_GATEWAY, handler.handleGestoPagoIntegration(
                new GestoPagoIntegrationException("Con causa", new RuntimeException("io"))).getStatusCode());
    }

    @Test
    @DisplayName("handleFeignUnauthorized debe retornar 401 UNAUTHORIZED")
    void testHandleFeignUnauthorized() {
        FeignException.Unauthorized feignUnauth = mock(FeignException.Unauthorized.class);

        ResponseEntity<GenericResponse> response = handler.handleFeignUnauthorized(feignUnauth);

        assertEquals(HttpStatus.UNAUTHORIZED, response.getStatusCode());
    }

    @Test
    @DisplayName("handleFeignException debe retornar 502 BAD_GATEWAY")
    void testHandleFeignException() {
        FeignException feignErr = mock(FeignException.class);
        when(feignErr.status()).thenReturn(502);

        ResponseEntity<GenericResponse> response = handler.handleFeignException(feignErr);

        assertEquals(HttpStatus.BAD_GATEWAY, response.getStatusCode());
    }

    @Test
    @DisplayName("handleDuplicados debe retornar 409 CONFLICT")
    void testHandleDuplicados() {
        ResponseEntity<GenericResponse> response = handler.handleDuplicados(
                new CurpDuplicadaException("CURP dup"));

        assertEquals(HttpStatus.CONFLICT, response.getStatusCode());
    }

    @Test
    @DisplayName("handleConcurrencyAndIntegrity debe retornar 409 CONFLICT")
    void testHandleConcurrencyAndIntegrity() {
        ResponseEntity<GenericResponse> response = handler.handleConcurrencyAndIntegrity(
                new DataIntegrityViolationException("unique"));

        assertEquals(HttpStatus.CONFLICT, response.getStatusCode());
    }

    @Test
    @DisplayName("handleNotFound debe retornar 404 NOT_FOUND")
    void testHandleNotFound() {
        ResponseEntity<GenericResponse> response = handler.handleNotFound(
                new CuentaNotFoundException("No existe"));

        assertEquals(HttpStatus.NOT_FOUND, response.getStatusCode());
    }

    @Test
    @DisplayName("handleForbidden debe retornar 403 FORBIDDEN")
    void testHandleForbidden() {
        ResponseEntity<GenericResponse> response = handler.handleForbidden(
                new UsuarioInactivoException("Inactivo"));

        assertEquals(HttpStatus.FORBIDDEN, response.getStatusCode());
    }

    @Test
    @DisplayName("handleCredencialesInvalidas debe retornar 401 UNAUTHORIZED")
    void testHandleCredencialesInvalidas() {
        ResponseEntity<GenericResponse> response = handler.handleCredencialesInvalidas(
                new CredencialesInvalidasException("Creds"));

        assertEquals(HttpStatus.UNAUTHORIZED, response.getStatusCode());
    }

    @Test
    @DisplayName("handleBadRequest debe retornar 400 BAD_REQUEST y sanitizar mensajes o tolerar null")
    void testHandleBadRequest() {
        assertEquals(HttpStatus.BAD_REQUEST, handler.handleBadRequest(
                new ContrasenaInvalidaException("PIN inválido")).getStatusCode());
        assertEquals(HttpStatus.BAD_REQUEST, handler.handleBadRequest(
                new IllegalArgumentException((String) null)).getStatusCode());
        assertEquals(HttpStatus.BAD_REQUEST, handler.handleBadRequest(
                new SaldoInsuficienteException("Saldo insuficiente <alert>")).getStatusCode());
    }

    @Test
    @DisplayName("handleConstraintViolation debe retornar 400 BAD_REQUEST")
    void testHandleConstraintViolation() {
        @SuppressWarnings("unchecked")
        ConstraintViolation<Object> violation = mock(ConstraintViolation.class);
        Path path = mock(Path.class);
        when(path.toString()).thenReturn("monto");
        when(violation.getPropertyPath()).thenReturn(path);
        when(violation.getMessage()).thenReturn("debe ser positivo");
        ConstraintViolationException cve = new ConstraintViolationException(Set.of(violation));

        ResponseEntity<GenericResponse> response = handler.handleConstraintViolation(cve);

        assertEquals(HttpStatus.BAD_REQUEST, response.getStatusCode());
    }

    @Test
    @DisplayName("handleNotReadable debe retornar 400 BAD_REQUEST")
    void testHandleNotReadable() {
        HttpMessageNotReadableException notReadable = new HttpMessageNotReadableException(
                "JSON malformado", new RuntimeException("unexpected char"), null);

        ResponseEntity<GenericResponse> response = handler.handleNotReadable(notReadable);

        assertEquals(HttpStatus.BAD_REQUEST, response.getStatusCode());
    }

    @Test
    @DisplayName("handleValidation debe retornar 400 BAD_REQUEST con errores de campo")
    void testHandleValidation() throws NoSuchMethodException {
        BeanPropertyBindingResult bindingResult = new BeanPropertyBindingResult(new Object(), "req");
        bindingResult.addError(new FieldError("req", "precio", "es obligatorio"));
        MethodArgumentNotValidException manve = new MethodArgumentNotValidException(
                new MethodParameter(String.class.getMethod("toString"), -1),
                bindingResult);

        ResponseEntity<GenericResponse> response = handler.handleValidation(manve);

        assertEquals(HttpStatus.BAD_REQUEST, response.getStatusCode());
    }

    @Test
    @DisplayName("handleGeneric debe retornar 500 INTERNAL_SERVER_ERROR")
    void testHandleGeneric() {
        ResponseEntity<GenericResponse> response = handler.handleGeneric(new RuntimeException("boom"));

        assertEquals(HttpStatus.INTERNAL_SERVER_ERROR, response.getStatusCode());
    }
}
