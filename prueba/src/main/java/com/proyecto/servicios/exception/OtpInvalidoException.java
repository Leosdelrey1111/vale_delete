package com.proyecto.servicios.exception;

import org.springframework.http.HttpStatus;

public class OtpInvalidoException extends ApiException {
    public OtpInvalidoException(String mensaje, Integer intentosRestantes) {
        super(HttpStatus.UNAUTHORIZED, "OTP_INVALIDO", mensaje, detalle("intentosRestantes", intentosRestantes));
    }
}
