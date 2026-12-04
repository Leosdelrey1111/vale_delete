package com.proyecto.servicios.model.usuario;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Builder;

import java.io.Serializable;

@Builder
@Schema(description = "Credenciales requeridas para inicio de sesión")
public record LoginRequest(
        @NotBlank(message = "El correo electrónico es obligatorio")
        @Email(message = "El correo debe tener un formato válido")
        @Size(max = 120, message = "El correo no puede exceder 120 caracteres")
        @Schema(description = "Correo electrónico registrado", example = "mariana.hernandez@example.com")
        String correo,

        @NotBlank(message = "La contraseña es obligatoria")
        @Size(max = 128, message = "La contraseña no puede exceder 128 caracteres")
        @Schema(description = "Contraseña de acceso", example = "Segura123!")
        String password,

        @Schema(description = "Plataforma de acceso: WEB o MOBILE", example = "WEB")
        String plataforma,

        @Schema(description = "Confirma el cierre de la sesión activa en otra plataforma")
        Boolean forzarCierreSesion
) implements Serializable {

    public LoginRequest(String correo, String password) {
        this(correo, password, "WEB", false);
    }

    public LoginRequest(String correo, String password, String plataforma) {
        this(correo, password, plataforma, false);
    }

    public boolean forzar() {
        return Boolean.TRUE.equals(forzarCierreSesion);
    }

    public LoginRequest {
        if (correo == null || correo.trim().isEmpty() || !correo.trim().matches("^[A-Za-z0-9+_.-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$")) {
            throw new IllegalArgumentException("El correo no puede estar vacío ni contener solo espacios y debe tener un formato válido");
        }
        if (password == null || password.trim().isEmpty()) {
            throw new IllegalArgumentException("La contraseña no puede estar vacía ni contener solo espacios");
        }
        plataforma = (plataforma != null && !plataforma.trim().isEmpty()) ? plataforma.trim().toUpperCase() : "WEB";
    }

    public String getCorreo() { return correo; }
    public String getPassword() { return password; }
    public String getPlataforma() { return plataforma; }
}
