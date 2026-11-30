package com.proyecto.servicios.exception;

import org.springframework.http.HttpStatus;

import java.util.LinkedHashMap;
import java.util.Map;

/** Excepcion de API con estatus HTTP, codigo estable del contrato y detalles seguros. */
public class ApiException extends RuntimeException {

    private final HttpStatus status;
    private final String codigo;
    private final transient Map<String, Object> detalles;

    public ApiException(HttpStatus status, String codigo, String mensaje, Map<String, Object> detalles) {
        super(mensaje);
        this.status = status;
        this.codigo = codigo;
        this.detalles = detalles != null ? detalles : new LinkedHashMap<>();
    }

    public HttpStatus getStatus() { return status; }

    public String getCodigo() { return codigo; }

    public Map<String, Object> getDetalles() { return detalles; }

    protected static Map<String, Object> detalle(String clave, Object valor) {
        Map<String, Object> m = new LinkedHashMap<>();
        if (valor != null) m.put(clave, valor);
        return m;
    }
}
