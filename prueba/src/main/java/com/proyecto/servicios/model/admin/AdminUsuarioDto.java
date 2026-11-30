package com.proyecto.servicios.model.admin;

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
public class AdminUsuarioDto implements Serializable {
    private static final long serialVersionUID = 1L;

    private Integer id;
    private String correo;
    private Integer clienteId;
    private String nombreCliente;
    private String numCuenta;
    private BigDecimal saldo;
    private String rol;
    private Boolean activo;
    private String pinSeguridad;
}
