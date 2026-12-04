package com.proyecto.servicios.model.pago;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TicketResponse {
    private String titulo;
    private Integer idTransaccion;
    private String folio;
    private String upc;
    private String numeroAutorizacion;
    private String idTransaccionProveedor;
    private Integer codigoRespuesta;
    private Integer idServicio;
    private String servicio;
    private String producto;
    private String referencia;
    private BigDecimal monto;
    private String numeroCuenta;
    private BigDecimal saldoAnterior;
    private BigDecimal saldoRestante;
    private LocalDateTime fechaOperacion;
    private String estatus;
    private String leyenda;
    private String emisor;
}
