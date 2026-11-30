package com.proyecto.servicios.exception;

import org.springframework.http.HttpStatus;

public class OtpBloqueadoException extends ApiException {
    public OtpBloqueadoException() {
        super(HttpStatus.LOCKED, "OTP_BLOQUEADO",
                "Se superó el número máximo de intentos. Inicie sesión nuevamente para obtener un nuevo reto.", null);
    }
}
