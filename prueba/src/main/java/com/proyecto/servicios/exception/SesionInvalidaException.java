package com.proyecto.servicios.exception;

import org.springframework.http.HttpStatus;

public class SesionInvalidaException extends ApiException {
    public SesionInvalidaException(String mensaje, String plataformaActiva) {
        super(HttpStatus.UNAUTHORIZED, "SESION_INVALIDA", mensaje, detalle("plataformaActiva", plataformaActiva));
    }

    public SesionInvalidaException(String mensaje) {
        this(mensaje, null);
    }
}
