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
public class AdminDashboardDto implements Serializable {
    private static final long serialVersionUID = 1L;

    private long totalUsuarios;
    private BigDecimal saldoTotalSistema;
    private long totalTransacciones;
    private long transaccionesExitosas;
}
