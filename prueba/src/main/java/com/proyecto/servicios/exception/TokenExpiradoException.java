package com.proyecto.servicios.exception;

import org.springframework.http.HttpStatus;

public class TokenExpiradoException extends ApiException {
    public TokenExpiradoException() {
        super(HttpStatus.UNAUTHORIZED, "TOKEN_EXPIRADO", "El token ha expirado. Inicie sesión nuevamente.", null);
    }
}
