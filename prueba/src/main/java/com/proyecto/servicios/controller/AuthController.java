package com.proyecto.servicios.controller;

import com.proyecto.servicios.model.usuario.LoginRequest;
import com.proyecto.servicios.model.usuario.LoginResponse;
import com.proyecto.servicios.service.UsuarioService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import jakarta.servlet.http.HttpServletRequest;
import com.proyecto.servicios.service.RateLimiterService;
import com.proyecto.servicios.model.usuario.RecuperarPasswordRequest;
import com.proyecto.servicios.model.usuario.RestablecerPasswordRequest;

@Slf4j
@RestController
@RequestMapping("/auth")
@Tag(name = "Autenticación", description = "Inicio de sesión y generación de token de seguridad JWT")
public class AuthController {

    private final UsuarioService usuarioService;
    private final RateLimiterService rateLimiterService;

    @Autowired
    public AuthController(UsuarioService usuarioService, RateLimiterService rateLimiterService) {
        this.usuarioService = usuarioService;
        this.rateLimiterService = rateLimiterService;
    }

    @Operation(summary = "Iniciar sesión y obtener reto 2FA")
    @ApiResponses(value = {
            @ApiResponse(responseCode = "200", description = "Credenciales válidas y reto 2FA generado"),
            @ApiResponse(responseCode = "400", description = "Formato de credenciales inválido"),
            @ApiResponse(responseCode = "401", description = "Credenciales incorrectas"),
            @ApiResponse(responseCode = "403", description = "Usuario inactivo"),
            @ApiResponse(responseCode = "404", description = "Usuario no encontrado")
    })
    @PostMapping(
            value = "/login",
            consumes = MediaType.APPLICATION_JSON_VALUE,
            produces = MediaType.APPLICATION_JSON_VALUE
    )
    public ResponseEntity<LoginResponse> login(@Valid @RequestBody LoginRequest request, HttpServletRequest http) {
        rateLimiterService.verificarLogin(http.getRemoteAddr(), request.getCorreo());
        log.info("Petición recibida en POST /auth/login para: {} desde {}", request.getCorreo(), request.getPlataforma());
        LoginResponse response = usuarioService.login(request);
        return ResponseEntity.ok(response);
    }

    @Operation(summary = "Verificar código de autenticación multifactor (2FA) y activar sesión exclusiva")
    @PostMapping(
            value = "/2fa/verify",
            consumes = MediaType.APPLICATION_JSON_VALUE,
            produces = MediaType.APPLICATION_JSON_VALUE
    )
    public ResponseEntity<LoginResponse> verify2FA(@Valid @RequestBody com.proyecto.servicios.model.usuario.Verify2FARequest request, HttpServletRequest http) {
        rateLimiterService.verificar2fa(http.getRemoteAddr());
        log.info("Petición recibida en POST /auth/2fa/verify para challengeId: {} desde {}", request.getChallengeId(), request.getPlataforma());
        LoginResponse response = usuarioService.verificar2FA(request);
        return ResponseEntity.ok(response);
    }

    @Operation(summary = "Consultar estado de la sesión activa (Valida exclusividad de sesión en servidor)")
    @org.springframework.web.bind.annotation.GetMapping(
            value = "/session-status",
            produces = MediaType.APPLICATION_JSON_VALUE
    )
    public ResponseEntity<?> verificarEstadoSesion(
            @org.springframework.web.bind.annotation.RequestHeader(value = org.springframework.http.HttpHeaders.AUTHORIZATION, required = false) String authHeader) {
        boolean activa = usuarioService.verificarSesionActiva(authHeader);
        return ResponseEntity.ok(java.util.Map.of(
                "activa", activa,
                "mensaje", activa ? "Sesión activa y válida" : "Sesión invalidada: Se ha iniciado sesión desde otro dispositivo"
        ));
    }

    @Operation(summary = "Cerrar sesión actual")
    @PostMapping("/logout")
    public ResponseEntity<Void> logout(
            @org.springframework.web.bind.annotation.RequestHeader(value = org.springframework.http.HttpHeaders.AUTHORIZATION, required = false) String authHeader) {
        usuarioService.cerrarSesion(authHeader);
        return ResponseEntity.noContent().build();
    }

    @Operation(summary = "Solicitar código de recuperación de contraseña por correo")
    @PostMapping(value = "/password/forgot", consumes = MediaType.APPLICATION_JSON_VALUE, produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<java.util.Map<String, String>> solicitarRecuperacion(
            @Valid @RequestBody RecuperarPasswordRequest request, HttpServletRequest http) {
        rateLimiterService.verificarPasswordReset(http.getRemoteAddr(), request.correo());
        usuarioService.solicitarRecuperacionPassword(request.correo());
        return ResponseEntity.ok(java.util.Map.of("mensaje",
                "Te hemos enviado un código de seguridad a tu correo electrónico. Revisa tu bandeja de entrada o carpeta de spam."));
    }

    @Operation(summary = "Restablecer contraseña con el código recibido por correo")
    @PostMapping(value = "/password/reset", consumes = MediaType.APPLICATION_JSON_VALUE, produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<java.util.Map<String, String>> restablecerPassword(
            @Valid @RequestBody RestablecerPasswordRequest request, HttpServletRequest http) {
        rateLimiterService.verificarPasswordReset(http.getRemoteAddr(), request.correo());
        log.info("Petición recibida en POST /auth/password/reset para correo: {} con código: {}", request.correo(), request.codigo());
        usuarioService.restablecerPassword(request.correo(), request.codigo(), request.nuevaPassword());
        return ResponseEntity.ok(java.util.Map.of("mensaje", "Contraseña actualizada. Inicia sesión con tu nueva contraseña."));
    }
}
