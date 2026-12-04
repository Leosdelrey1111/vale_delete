package com.proyecto.servicios.model.usuario;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record RestablecerPasswordRequest(
        @NotBlank(message = "El correo electrónico es obligatorio")
        @Email(message = "El correo debe tener un formato válido")
        @Size(max = 120, message = "El correo no puede exceder 120 caracteres")
        String correo,

        @NotBlank(message = "El código es obligatorio")
        @Pattern(regexp = "^[A-Za-z0-9]{4,10}$", message = "El código o PIN debe contener entre 4 y 10 caracteres alfanuméricos")
        String codigo,

        @NotBlank(message = "La nueva contraseña es obligatoria")
        @Size(min = 8, max = 72, message = "La nueva contraseña debe tener entre 8 y 72 caracteres")
        @Pattern(regexp = "^(?=.*[a-z])(?=.*[A-Z])(?=.*\\d)(?=.*[@$!%*?&._#-])[A-Za-z\\d@$!%*?&._#-]{8,72}$",
                message = "La contraseña debe incluir mayúscula, minúscula, número y carácter especial (@$!%*?&._#-)")
        String nuevaPassword) {

    public RestablecerPasswordRequest {
        if (correo == null || correo.trim().isEmpty()) {
            throw new IllegalArgumentException("El correo no puede estar vacío ni contener solo espacios");
        }
        if (codigo == null || codigo.trim().isEmpty()) {
            throw new IllegalArgumentException("El código no puede estar vacío ni contener solo espacios");
        }
        if (nuevaPassword == null || nuevaPassword.trim().isEmpty()) {
            throw new IllegalArgumentException("La nueva contraseña no puede estar vacía ni contener solo espacios");
        }
        if (nuevaPassword.length() < 8) {
            throw new IllegalArgumentException("La nueva contraseña debe contener al menos 8 caracteres");
        }
        correo = correo.trim().toLowerCase();
        codigo = codigo.trim().toUpperCase();
    }

    @Override
    public String toString() {
        return "RestablecerPasswordRequest[correo=" + correo + "]";
    }
}
