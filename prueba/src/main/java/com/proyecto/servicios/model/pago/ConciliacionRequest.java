package com.proyecto.servicios.model.pago;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.*;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ConciliacionRequest {

    @NotNull(message = "Debe especificar si la operación fue confirmada o rechazada por el proveedor")
    private Boolean confirmadaPorProveedor;

    @Size(max = 64, message = "El folio del proveedor no debe exceder 64 caracteres")
    private String folioProveedor;

    @Size(max = 250, message = "El motivo no debe exceder 250 caracteres")
    private String motivo;
}
