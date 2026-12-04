package com.proyecto.servicios.model.usuario;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;
import lombok.Builder;

import java.io.Serializable;

@Builder
@Schema(description = "Datos para alta manual o adición de usuario de acceso")
public record UsuarioCreacionRequest(
        @NotNull(message = "El clienteId es obligatorio")
        @Positive(message = "El clienteId debe ser positivo")
        @Schema(description = "Identificador del cliente asociado", example = "1")
        Integer clienteId,

        @NotBlank(message = "El correo electrónico es obligatorio")
        @Email(message = "El correo debe tener un formato válido")
        @Size(max = 100, message = "El correo no puede exceder 100 caracteres")
        @Schema(description = "Correo electrónico del usuario", example = "mariana.hernandez@example.com")
        String correo,

        @NotBlank(message = "La contraseña es obligatoria")
        @Size(min = 8, max = 72, message = "La contraseña debe tener entre 8 y 72 caracteres")
        @Pattern(
                regexp = "^(?=.*[a-z])(?=.*[A-Z])(?=.*\\d)(?=.*[@$!%*?&._#\\-])[A-Za-z\\d@$!%*?&._#\\-]{8,72}$",
                message = "La contraseña debe contener mínimo 8 caracteres, al menos una mayúscula, una minúscula, un número y un carácter especial"
        )
        @Schema(description = "Contraseña segura", example = "Segura123!")
        String password
) implements Serializable {

    public UsuarioCreacionRequest {
        if (clienteId == null || clienteId <= 0) {
            throw new IllegalArgumentException("El clienteId es obligatorio y debe ser positivo");
        }
        if (correo == null || !correo.trim().matches("^[A-Za-z0-9+_.-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$")) {
            throw new IllegalArgumentException("El correo debe tener un formato válido");
        }
        if (password == null || password.length() < 8 || password.length() > 72) {
            throw new IllegalArgumentException("La contraseña debe tener entre 8 y 72 caracteres");
        }
    }

    public Integer getClienteId() { return clienteId; }
    public String getCorreo() { return correo; }
    public String getPassword() { return password; }
}
