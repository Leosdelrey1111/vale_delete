package com.proyecto.servicios.exception;

import org.springframework.http.HttpStatus;

public class ServicioCorreoException extends ApiException {
    public ServicioCorreoException() {
        super(HttpStatus.SERVICE_UNAVAILABLE, "CORREO_NO_DISPONIBLE",
                "No fue posible enviar el correo en este momento. Intente nuevamente más tarde.", null);
    }
}
