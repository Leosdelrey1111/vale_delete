package com.proyecto.servicios.model;

import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.Map;

/** Cuerpo de error estandar del contrato: {codigo, mensaje, timestamp, detalles}. */
public record ErrorResponse(String codigo, String mensaje, String timestamp, Map<String, Object> detalles) {

    public static ErrorResponse of(String codigo, String mensaje, Map<String, Object> detalles) {
        return new ErrorResponse(codigo, mensaje, Instant.now().toString(),
                detalles != null ? detalles : new LinkedHashMap<>());
    }

    public static ErrorResponse of(String codigo, String mensaje) {
        return of(codigo, mensaje, null);
    }
}
