package com.proyecto.servicios.security;

import com.proyecto.servicios.exception.SesionInvalidaException;
import jakarta.servlet.http.HttpServletRequest;

/** Identidad autenticada extraída del JWT por {@link JwtAuthFilter}. */
public record AuthContext(Integer usuarioId, Integer clienteId, String correo, String sessionId, String plataforma) {

    public static final String ATTRIBUTE = "hasani.auth.context";

    public static AuthContext require(HttpServletRequest request) {
        Object attr = request.getAttribute(ATTRIBUTE);
        if (attr instanceof AuthContext ctx) {
            return ctx;
        }
        throw new SesionInvalidaException("Sesión no autenticada");
    }
}
