package com.proyecto.servicios.security;

import com.auth0.jwt.exceptions.JWTVerificationException;
import com.auth0.jwt.exceptions.TokenExpiredException;
import com.auth0.jwt.interfaces.DecodedJWT;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.proyecto.servicios.config.SecurityConfig;
import com.proyecto.servicios.model.ErrorResponse;
import com.proyecto.servicios.service.SessionManagerService;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.extern.slf4j.Slf4j;
import org.apache.commons.lang3.StringUtils;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Valida firma + expiración del JWT y que su sessionId sea la sesión activa en servidor
 * para las rutas protegidas. No registra tokens en logs.
 */
@Slf4j
@Component
@Order(Ordered.HIGHEST_PRECEDENCE + 20)
public class JwtAuthFilter extends OncePerRequestFilter {

    /** Prefijos protegidos (coincide con el prefijo o con prefijo + "/..."). */
    static final List<String> RUTAS_PROTEGIDAS = List.of("/pagos", "/productos", "/auth/logout", "/admin");

    private final SecurityConfig securityConfig;
    private final SessionManagerService sessionManagerService;
    private final ObjectMapper objectMapper;

    public JwtAuthFilter(SecurityConfig securityConfig, SessionManagerService sessionManagerService, ObjectMapper objectMapper) {
        this.securityConfig = securityConfig;
        this.sessionManagerService = sessionManagerService;
        this.objectMapper = objectMapper;
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        if ("OPTIONS".equalsIgnoreCase(request.getMethod())) {
            return true;
        }
        String path = request.getRequestURI();
        String ctx = request.getContextPath();
        if (StringUtils.isNotEmpty(ctx) && path.startsWith(ctx)) {
            path = path.substring(ctx.length());
        }
        final String p = path;
        return RUTAS_PROTEGIDAS.stream().noneMatch(r -> p.equals(r) || p.startsWith(r + "/"));
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
            throws ServletException, IOException {
        String header = request.getHeader(HttpHeaders.AUTHORIZATION);
        if (header == null || !header.regionMatches(true, 0, "Bearer ", 0, 7) || header.length() <= 7) {
            escribirError(response, HttpStatus.UNAUTHORIZED, "SESION_INVALIDA", "Se requiere autenticación", null);
            return;
        }

        DecodedJWT jwt;
        try {
            jwt = securityConfig.validarYDecodificarToken(header.substring(7).trim());
        } catch (TokenExpiredException e) {
            escribirError(response, HttpStatus.UNAUTHORIZED, "TOKEN_EXPIRADO", "El token ha expirado. Inicie sesión nuevamente.", null);
            return;
        } catch (JWTVerificationException | IllegalArgumentException e) {
            escribirError(response, HttpStatus.UNAUTHORIZED, "SESION_INVALIDA", "Token inválido", null);
            return;
        }

        Integer usuarioId = jwt.getClaim("usuarioId").asInt();
        String sessionId = jwt.getClaim("sessionId").asString();
        if (usuarioId == null || StringUtils.isBlank(sessionId)) {
            escribirError(response, HttpStatus.UNAUTHORIZED, "SESION_INVALIDA", "Token inválido", null);
            return;
        }
        if (!sessionManagerService.esSesionValida(usuarioId, sessionId)) {
            Map<String, Object> detalles = new LinkedHashMap<>();
            detalles.put("plataformaActiva", sessionManagerService.obtenerPlataformaActiva(usuarioId));
            escribirError(response, HttpStatus.UNAUTHORIZED, "SESION_INVALIDA",
                    "La sesión ya no es válida: se inició sesión en otro dispositivo o se cerró.", detalles);
            return;
        }

        String rol = jwt.getClaim("rol").asString();
        String reqPath = request.getRequestURI();
        String ctxPath = request.getContextPath();
        if (StringUtils.isNotEmpty(ctxPath) && reqPath.startsWith(ctxPath)) {
            reqPath = reqPath.substring(ctxPath.length());
        }
        boolean requiereAdmin = reqPath.startsWith("/admin")
                || reqPath.equals("/pagos/deposito")
                || (reqPath.startsWith("/pagos/") && reqPath.endsWith("/deposito"));
        if (requiereAdmin && !"ADMIN".equalsIgnoreCase(rol)) {
            escribirError(response, HttpStatus.FORBIDDEN, "PROHIBIDO",
                    "Acceso denegado: Se requieren privilegios de Administrador para esta operación.", null);
            return;
        }

        request.setAttribute(AuthContext.ATTRIBUTE, new AuthContext(
                usuarioId,
                jwt.getClaim("clienteId").asInt(),
                jwt.getSubject(),
                sessionId,
                jwt.getClaim("plataforma").asString()));
        chain.doFilter(request, response);
    }

    private void escribirError(HttpServletResponse response, HttpStatus status, String codigo, String mensaje,
                               Map<String, Object> detalles) throws IOException {
        response.setStatus(status.value());
        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        response.setCharacterEncoding(StandardCharsets.UTF_8.name());
        response.getWriter().write(objectMapper.writeValueAsString(ErrorResponse.of(codigo, mensaje, detalles)));
    }
}
