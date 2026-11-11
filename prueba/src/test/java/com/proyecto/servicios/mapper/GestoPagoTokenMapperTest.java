package com.proyecto.servicios.mapper;

import com.proyecto.servicios.entity.gestopago.GestoPagoToken;
import com.proyecto.servicios.model.gestopago.GestoPagoAuthResponse;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.mapstruct.factory.Mappers;

import static org.junit.jupiter.api.Assertions.*;

class GestoPagoTokenMapperTest {

    private final GestoPagoTokenMapper mapper = Mappers.getMapper(GestoPagoTokenMapper.class);

    @Test
    @DisplayName("toEntity debe mapear token, tokenType y expiresIn desde GestoPagoAuthResponse")
    void testToEntity_MapeaCampos() {
        GestoPagoAuthResponse response = new GestoPagoAuthResponse();
        response.setToken("jwt-token-123");
        response.setTokenType("Bearer");
        response.setExpiresIn(7200L);

        GestoPagoToken entity = mapper.toEntity(response);

        assertNotNull(entity);
        assertEquals("jwt-token-123", entity.getToken());
        assertEquals("Bearer", entity.getTokenType());
        assertEquals(7200L, entity.getExpiresIn());
    }

    @Test
    @DisplayName("toEntity debe retornar null cuando GestoPagoAuthResponse es null")
    void testToEntity_Null_RetornaNull() {
        assertNull(mapper.toEntity(null));
    }

    @Test
    @DisplayName("updateEntity debe actualizar campos presentes e ignorar propiedades nulas")
    void testUpdateEntity_ActualizaSoloCamposNoNulos() {
        GestoPagoToken entity = new GestoPagoToken();
        entity.setToken("jwt-token-123");
        entity.setTokenType("Bearer");
        entity.setExpiresIn(7200L);

        GestoPagoAuthResponse update = new GestoPagoAuthResponse();
        update.setToken("jwt-token-456");

        mapper.updateEntity(update, entity);

        assertEquals("jwt-token-456", entity.getToken());
        assertEquals("Bearer", entity.getTokenType());
        assertEquals(7200L, entity.getExpiresIn());
    }

    @Test
    @DisplayName("updateEntity no debe modificar la entidad cuando GestoPagoAuthResponse es null")
    void testUpdateEntity_Null_NoModificaEntidad() {
        GestoPagoToken entity = new GestoPagoToken();
        entity.setToken("jwt-token-123");
        entity.setTokenType("Bearer");

        mapper.updateEntity(null, entity);

        assertEquals("jwt-token-123", entity.getToken());
        assertEquals("Bearer", entity.getTokenType());
    }
}
