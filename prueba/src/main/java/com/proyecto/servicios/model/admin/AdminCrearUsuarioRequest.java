package com.proyecto.servicios.model.admin;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import lombok.ToString;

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
    @Size(min = 2, max = 50, message = "El nombre debe tener entre 2 y 50 caracteres")
    @Pattern(regexp = "^[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ\\s]+$", message = "El nombre solo puede contener letras y espacios")
    @Schema(description = "Nombre(s) del usuario/cliente", example = "Carlos")
    private String nombre;

    @NotBlank(message = "El apellido paterno es obligatorio")
    @Size(min = 2, max = 50, message = "El apellido paterno debe tener entre 2 y 50 caracteres")
    @Pattern(regexp = "^[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ\\s]+$", message = "El apellido paterno solo puede contener letras y espacios")
    @Schema(description = "Apellido paterno", example = "Hernández")
    private String apellidoPaterno;

    @Size(max = 50, message = "El apellido materno no puede exceder 50 caracteres")
    @Pattern(regexp = "^$|^[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ\\s]+$", message = "El apellido materno solo puede contener letras y espacios")
    @Schema(description = "Apellido materno", example = "López")
    private String apellidoMaterno;

    @NotBlank(message = "El correo electrónico es obligatorio")
    @Email(message = "El formato de correo no es válido")
    @Size(max = 120, message = "El correo no puede exceder 120 caracteres")
    @Schema(description = "Correo electrónico institucional o personal", example = "carlos.hernandez@hasanipay.com")
    private String correo;

    @ToString.Exclude
    @NotBlank(message = "La contraseña de acceso es obligatoria")
    @Size(min = 8, max = 72, message = "La contraseña debe tener entre 8 y 72 caracteres")
    @Pattern(regexp = "^(?=.*[a-z])(?=.*[A-Z])(?=.*\\d)(?=.*[@$!%*?&._#-])[A-Za-z\\d@$!%*?&._#-]{8,72}$",
            message = "La contraseña debe incluir mayúscula, minúscula, número y carácter especial (@$!%*?&._#-)")
    @Schema(description = "Contraseña inicial de acceso", example = "Pass1234!")
    private String password;

    @Pattern(regexp = "^$|^\\d{10}$", message = "El teléfono debe tener exactamente 10 dígitos")
    @Schema(description = "Teléfono móvil (10 dígitos)", example = "5512345678")
    private String telefono;

    @DecimalMin(value = "0.00", message = "El saldo inicial no puede ser negativo")
    @DecimalMax(value = "1000000.00", message = "El saldo inicial no puede exceder $1,000,000.00")
    @Digits(integer = 10, fraction = 2, message = "El saldo inicial debe tener máximo 10 enteros y 2 decimales")
    @Schema(description = "Saldo inicial de apertura en la tarjeta", example = "3000.00")
    @Builder.Default
    private BigDecimal saldoInicial = new BigDecimal("1000.00");

    @Pattern(regexp = "^(?i)(USER|ADMIN)$", message = "El rol debe ser USER o ADMIN")
    @Schema(description = "Rol del usuario: USER o ADMIN", example = "USER")
    @Builder.Default
    private String rol = "USER";

    @Pattern(regexp = "^$|^[A-Z]{4}\\d{6}[HM][A-Z]{5}[0-9A-Z]\\d$", message = "Formato de CURP inválido")
    @Schema(description = "CURP (opcional, se auto-genera si no se proporciona)", example = "HELC950520HDFRNN01")
    private String curp;

    @Pattern(regexp = "^$|^[A-ZÑ&]{3,4}\\d{6}[A-Z0-9]{3}$", message = "Formato de RFC inválido")
    @Schema(description = "RFC (opcional, se auto-genera si no se proporciona)", example = "HELC9505208K1")
    private String rfc;
}
