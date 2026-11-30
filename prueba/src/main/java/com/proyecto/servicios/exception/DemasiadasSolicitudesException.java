package com.proyecto.servicios.exception;

import org.springframework.http.HttpStatus;

public class DemasiadasSolicitudesException extends ApiException {
    private final long retryAfterSegundos;

    public DemasiadasSolicitudesException(long retryAfterSegundos) {
        super(HttpStatus.TOO_MANY_REQUESTS, "DEMASIADAS_SOLICITUDES",
                "Demasiadas solicitudes. Intente nuevamente más tarde.", detalle("retryAfterSegundos", retryAfterSegundos));
        this.retryAfterSegundos = retryAfterSegundos;
    }

    public long getRetryAfterSegundos() { return retryAfterSegundos; }
}
