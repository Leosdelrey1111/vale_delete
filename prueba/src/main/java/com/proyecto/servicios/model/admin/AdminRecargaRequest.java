package com.proyecto.servicios.model.admin;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;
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
public class AdminRecargaRequest implements Serializable {
    private static final long serialVersionUID = 1L;

    @NotNull(message = "El monto de recarga es obligatorio")
    @DecimalMin(value = "1.00", message = "El monto debe ser de al menos $1.00")
    @DecimalMax(value = "1000000.00", message = "El monto máximo de recarga es $1,000,000.00")
    @Digits(integer = 10, fraction = 2, message = "El monto debe tener máximo 10 enteros y 2 decimales")
    private BigDecimal monto;
}
