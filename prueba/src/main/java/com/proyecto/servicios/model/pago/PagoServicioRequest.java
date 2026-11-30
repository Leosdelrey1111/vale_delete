package com.proyecto.servicios.model.pago;

import com.fasterxml.jackson.annotation.JsonAlias;
import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.*;
import lombok.*;

import java.math.BigDecimal;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class PagoServicioRequest {

    @JsonProperty("numCuenta")
    @JsonAlias({"numeroCuenta", "numCuenta", "cuenta"})
    @Builder.Default
    private String numCuenta = "0075875798";

    private Integer clienteId;

    @JsonProperty("idServicio")
    @JsonAlias({"idServicio", "servicioId"})
    private Integer idServicio;

    @NotNull(message = "El idProducto es obligatorio")
    @Positive(message = "El idProducto debe ser un número entero positivo")
    private Integer idProducto;

    @NotNull(message = "El precio es obligatorio")
    @DecimalMin(value = "0.01", message = "El precio o monto a pagar debe ser mayor a cero")
    @Digits(integer = 10, fraction = 2, message = "El precio debe tener máximo 10 dígitos enteros y 2 decimales")
    private BigDecimal precio;

    @JsonProperty("distribuidor")
    @JsonAlias({"distribuidor", "idDistribuidor"})
    private Integer distribuidor;

    @NotBlank(message = "El teléfono o referencia es obligatorio")
    @Pattern(regexp = "^[0-9A-Za-z\\-]{6,30}$", message = "El teléfono o referencia debe tener entre 6 y 30 caracteres alfanuméricos")
    private String telefonoReferencia;

    @Builder.Default
    private String bandera = "0";

    @Size(max = 100, message = "La clave de idempotencia no puede exceder 100 caracteres")
    private String idempotencyKey;

    @ToString.Exclude
    @NotBlank(message = "El PIN o pass seguro es obligatorio")
    private String pin;

    public void setNumeroCuenta(String numeroCuenta) {
        if (numeroCuenta != null && !numeroCuenta.isBlank()) {
            this.numCuenta = numeroCuenta.trim();
        }
    }

    public void setCuenta(String cuenta) {
        if (cuenta != null && !cuenta.isBlank()) {
            this.numCuenta = cuenta.trim();
        }
    }

    public String getNumCuenta() {
        if (this.numCuenta == null || this.numCuenta.isBlank()) {
            return "0075875798";
        }
        return this.numCuenta.trim();
    }
}
