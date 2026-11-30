package com.proyecto.servicios.model.admin;

import jakarta.validation.constraints.DecimalMin;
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
    private BigDecimal monto;
}
