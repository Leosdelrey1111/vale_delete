package com.proyecto.servicios.exception;

import org.springframework.http.HttpStatus;

public class SesionActivaException extends ApiException {
    public SesionActivaException(String plataformaActiva) {
        super(HttpStatus.CONFLICT, "SESION_ACTIVA",
                "Ya existe una sesión activa para este usuario. Confirme el cierre de la otra sesión para continuar.",
                detalle("plataformaActiva", plataformaActiva));
    }
}
