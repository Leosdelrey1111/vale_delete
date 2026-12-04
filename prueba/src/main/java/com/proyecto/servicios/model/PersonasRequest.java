package com.proyecto.servicios.model;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.Builder;

import java.io.Serializable;

@Builder
public record PersonasRequest(
        @NotBlank(message = "El nombre es obligatorio")
        @Size(min = 2, max = 50, message = "El nombre debe tener entre 2 y 50 caracteres")
        @Pattern(regexp = "^[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ\\s]+$", message = "El nombre solo puede contener letras y espacios")
        String nombre,

        @NotBlank(message = "El apellido paterno es obligatorio")
        @Size(min = 2, max = 50, message = "El apellido paterno debe tener entre 2 y 50 caracteres")
        @Pattern(regexp = "^[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ\\s]+$", message = "El apellido paterno solo puede contener letras y espacios")
        String apellidoP,

        @Size(max = 50, message = "El apellido materno no puede exceder 50 caracteres")
        @Pattern(regexp = "^$|^[a-zA-ZáéíóúÁÉÍÓÚüÜñÑ\\s]+$", message = "El apellido materno solo puede contener letras y espacios")
        String apellidoMaterno
) implements Serializable {

    public PersonasRequest {
        if (nombre == null || nombre.isBlank()) {
            throw new IllegalArgumentException("El nombre es obligatorio");
        }
    }

    public String getNombre() { return nombre; }
    public String getApellidoP() { return apellidoP; }
    public String getApellidoMaterno() { return apellidoMaterno; }
}
