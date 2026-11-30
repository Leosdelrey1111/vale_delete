package com.proyecto.servicios.model.admin;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class AdminTransaccionDto implements Serializable {
    private static final long serialVersionUID = 1L;

    private Integer id;
    private String folio;
    private LocalDateTime fechaCreacion;
    private Integer clienteId;
    private String numeroCuenta;
    private Integer idProducto;
    private String telefonoReferencia;
    private BigDecimal precio;
    private BigDecimal comision;
    private String estatus;
    private String autorizacion;
    private String mensaje;
}
