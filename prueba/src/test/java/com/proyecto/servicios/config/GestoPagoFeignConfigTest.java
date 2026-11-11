package com.proyecto.servicios.config;

import com.proyecto.servicios.client.decoder.GestoPagoCustomErrorDecoder;
import feign.Logger;
import feign.Request;
import feign.codec.ErrorDecoder;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import static org.junit.jupiter.api.Assertions.*;

class GestoPagoFeignConfigTest {

    @Test
    @DisplayName("errorDecoder debe retornar instancia de GestoPagoCustomErrorDecoder")
    void testErrorDecoder() {
        GestoPagoFeignConfig config = new GestoPagoFeignConfig();

        ErrorDecoder decoder = config.errorDecoder();

        assertInstanceOf(GestoPagoCustomErrorDecoder.class, decoder);
    }

    @Test
    @DisplayName("feignLoggerLevel debe retornar NONE para proteger headers y payloads")
    void testFeignLoggerLevel() {
        GestoPagoFeignConfig config = new GestoPagoFeignConfig();

        Logger.Level level = config.feignLoggerLevel();

        assertEquals(Logger.Level.NONE, level);
    }

    @Test
    @DisplayName("requestOptions debe aplicar los timeouts configurados")
    void testRequestOptions() {
        GestoPagoFeignConfig config = new GestoPagoFeignConfig();
        ReflectionTestUtils.setField(config, "connectTimeoutMs", 4000);
        ReflectionTestUtils.setField(config, "readTimeoutMs", 9000);

        Request.Options options = config.requestOptions();

        assertEquals(4000, options.connectTimeoutMillis());
        assertEquals(9000, options.readTimeoutMillis());
        assertTrue(options.isFollowRedirects());
    }
}

