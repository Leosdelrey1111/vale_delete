package com.proyecto.servicios.model.usuario;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.*;

import java.io.Serializable;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "Respuesta de autenticación exitosa con Token JWT")
public class LoginResponse implements Serializable {

    private static final long serialVersionUID = 1L;

    @Schema(description = "Token de autenticación JWT generado", example = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...")
    private String token;

    @Schema(description = "Tipo de esquema de autorización", example = "Bearer")
    @Builder.Default
    private String tipoToken = "Bearer";

    @Schema(description = "Correo del usuario autenticado", example = "mariana.hernandez@example.com")
    private String correo;

    @Schema(description = "Identificador del cliente asociado", example = "1")
    private Integer clienteId;

    @Schema(description = "Número de cuenta bancaria o tarjeta activa del cliente")
    private String numCuenta;

    @Schema(description = "Saldo disponible en la cuenta")
    private java.math.BigDecimal saldo;

    @Schema(description = "Tiempo de validez del token en milisegundos", example = "86400000")
    private Long expiraEnMs;

    @Schema(description = "Indica si se requiere segundo factor de autenticación (2FA)")
    private Boolean requiere2fa;

    @Schema(description = "Identificador del desafío 2FA generado")
    private String challengeId;

    @Schema(description = "Identificador único de la sesión exclusiva activa en el servidor")
    private String sessionId;

    @Schema(description = "Plataforma de inicio de sesión (WEB o MOBILE)")
    private String plataforma;

    @Schema(description = "PIN transaccional aleatorio de seguridad asignado a la sesión para compras")
    private String pinSeguridad;

    @Schema(description = "Rol del usuario en la plataforma: USER o ADMIN", example = "ADMIN")
    private String rol;

    @Schema(description = "Mensaje informativo sobre el estado del inicio de sesión o código de prueba 2FA")
    private String mensaje;
}
