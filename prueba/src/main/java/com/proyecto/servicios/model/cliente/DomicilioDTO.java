package com.proyecto.servicios.model.cliente;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import lombok.Builder;

import java.io.Serializable;

@Builder
@Schema(description = "Información del domicilio del cliente")
public record DomicilioDTO(
        @NotBlank(message = "La calle es obligatoria")
        @Schema(description = "Calle", example = "Av. Insurgentes Sur")
        String calle,

        @NotBlank(message = "El número exterior es obligatorio")
        @Schema(description = "Número exterior", example = "1200")
        String numeroExterior,

        @Schema(description = "Número interior", example = "Piso 4, Depto B")
        String numeroInterior,

        @NotBlank(message = "La colonia es obligatoria")
        @Schema(description = "Colonia", example = "Del Valle")
        String colonia,

        @NotBlank(message = "El municipio o alcaldía es obligatorio")
        @Schema(description = "Municipio o alcaldía", example = "Benito Juárez")
        String municipio,

        @NotBlank(message = "El estado es obligatorio")
        @Schema(description = "Estado", example = "Ciudad de México")
        String estado,

        @NotBlank(message = "El código postal es obligatorio")
        @Pattern(regexp = "^\\d{5}$", message = "El código postal debe contener exactamente 5 dígitos numéricos")
        @Schema(description = "Código postal de 5 dígitos", example = "03100")
        String codigoPostal,

        @Schema(description = "País", example = "México")
        String pais
) implements Serializable {

    public DomicilioDTO {
        if (calle == null || calle.trim().isEmpty()) {
            throw new IllegalArgumentException("La calle no puede estar vacía ni contener solo espacios");
        }
        if (numeroExterior == null || numeroExterior.trim().isEmpty()) {
            throw new IllegalArgumentException("El número exterior no puede estar vacío ni contener solo espacios");
        }
        if (colonia == null || colonia.trim().isEmpty()) {
            throw new IllegalArgumentException("La colonia no puede estar vacía ni contener solo espacios");
        }
        if (municipio == null || municipio.trim().isEmpty()) {
            throw new IllegalArgumentException("El municipio o alcaldía no puede estar vacío ni contener solo espacios");
        }
        if (estado == null || estado.trim().isEmpty()) {
            throw new IllegalArgumentException("El estado no puede estar vacío ni contener solo espacios");
        }
        if (codigoPostal == null || !codigoPostal.trim().matches("^\\d{5}$")) {
            throw new IllegalArgumentException("El código postal no puede contener solo espacios y debe contener exactamente 5 dígitos numéricos");
        }
        if (pais == null || pais.trim().isEmpty()) {
            pais = "México";
        }
    }

    public String getCalle() { return calle; }
    public String getNumeroExterior() { return numeroExterior; }
    public String getNumeroInterior() { return numeroInterior; }
    public String getColonia() { return colonia; }
    public String getMunicipio() { return municipio; }
    public String getEstado() { return estado; }
    public String getCodigoPostal() { return codigoPostal; }
    public String getPais() { return pais; }
}
