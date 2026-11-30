package com.proyecto.servicios.model.cliente;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class CodigoPostalInfoDTO {
    private String codigoPostal;
    private String estado;
    private String municipio;
    private List<String> colonias;
    private List<String> calles;
    private java.util.Map<String, List<String>> callesPorColonia;
}
