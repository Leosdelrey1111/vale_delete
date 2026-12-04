package com.proyecto.servicios.entity.gestopago;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

import java.math.BigDecimal;

/**
 * Documento MongoDB para la colección catalogo_productos en la base de datos gestopago.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Document(collection = "catalogo_productos")
public class CatalogoProducto {

    @Id
    private String id;

    private String servicio;

    private String nombreProducto;

    private Integer idServicio;

    private Integer idProducto;

    private Integer idCatTipoServicio;

    private Integer tipoFront;

    private Boolean hasDigitoVerificador;

    private BigDecimal precio;

    private Boolean showAyuda;

    private String tipoReferencia;

    private String legend;

    private String urlLogo;
}
