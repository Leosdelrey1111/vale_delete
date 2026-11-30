package com.proyecto.servicios.config;

import io.swagger.v3.oas.models.OpenAPI;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import static org.junit.jupiter.api.Assertions.*;

class OpenApiTest {

    @Test
    @DisplayName("openAPI debe configurar información de API y servidores local y producción")
    void testOpenAPI() {
        OpenApi openApiConfig = new OpenApi();
        ReflectionTestUtils.setField(openApiConfig, "serverPort", "8088");

        OpenAPI openAPI = openApiConfig.openAPI();

        assertNotNull(openAPI);
        assertNotNull(openAPI.getInfo());
        assertEquals("API Hasani - Pagos y Servicios", openAPI.getInfo().getTitle());
        assertEquals(3, openAPI.getServers().size());
        assertTrue(openAPI.getServers().stream().anyMatch(s -> "http://localhost:8088".equals(s.getUrl())));
    }
}

