package com.proyecto.servicios;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.boot.info.BuildProperties;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.Instant;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class AppTest {

    @Test
    @DisplayName("run debe ejecutarse sin arrojar excepciones")
    void testRun() {
        App app = new App();

        assertDoesNotThrow(() -> app.run("--spring.profiles.active=test"));
    }

    @Test
    @DisplayName("displayInfo debe formatear la información de compilación sin errores")
    void testDisplayInfo() {
        BuildProperties buildProperties = mock(BuildProperties.class);
        when(buildProperties.getTime()).thenReturn(Instant.now());
        when(buildProperties.getName()).thenReturn("prueba");
        when(buildProperties.getVersion()).thenReturn("1.0");
        when(buildProperties.getArtifact()).thenReturn("prueba");
        when(buildProperties.getGroup()).thenReturn("com.proyecto.servicio.empresa");

        assertDoesNotThrow(() -> ReflectionTestUtils.invokeMethod(App.class, "displayInfo", buildProperties));
    }
}

