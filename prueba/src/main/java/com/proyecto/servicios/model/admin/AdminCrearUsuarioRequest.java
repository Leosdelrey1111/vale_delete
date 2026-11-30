package com.proyecto.servicios.model.admin;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.math.BigDecimal;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "Datos para crear y dar de alta un usuario desde el panel de administración")
public class AdminCrearUsuarioRequest implements Serializable {
    private static final long serialVersionUID = 1L;

    @NotBlank(message = "El nombre es obligatorio")
    @Schema(description = "Nombre(s) del usuario/cliente", example = "Carlos")
    private String nombre;

    @NotBlank(message = "El apellido paterno es obligatorio")
    @Schema(description = "Apellido paterno", example = "Hernández")
    private String apellidoPaterno;

    @Schema(description = "Apellido materno", example = "López")
    private String apellidoMaterno;

    @NotBlank(message = "El correo electrónico es obligatorio")
    @Email(message = "El formato de correo no es válido")
    @Schema(description = "Correo electrónico institucional o personal", example = "carlos.hernandez@hasanipay.com")
    private String correo;

    @NotBlank(message = "La contraseña de acceso es obligatoria")
    @Schema(description = "Contraseña inicial de acceso", example = "Pass1234!")
    private String password;

    @Schema(description = "Teléfono móvil (10 dígitos)", example = "5512345678")
    private String telefono;

    @Schema(description = "Saldo inicial de apertura en la tarjeta", example = "3000.00")
    @Builder.Default
    private BigDecimal saldoInicial = new BigDecimal("1000.00");

    @Schema(description = "Rol del usuario: USER o ADMIN", example = "USER")
    @Builder.Default
    private String rol = "USER";

    @Schema(description = "CURP (opcional, se auto-genera si no se proporciona)", example = "HELC950520HDFRNN01")
    private String curp;

    @Schema(description = "RFC (opcional, se auto-genera si no se proporciona)", example = "HELC9505208K1")
    private String rfc;
}
