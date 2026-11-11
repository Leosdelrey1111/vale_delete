package com.proyecto.servicios.config;

import com.auth0.jwt.exceptions.JWTVerificationException;
import com.auth0.jwt.interfaces.DecodedJWT;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.util.ReflectionTestUtils;

import static org.junit.jupiter.api.Assertions.*;

class SecurityConfigTest {

    @Test
    @DisplayName("passwordEncoder debe devolver un codificador BCrypt capaz de verificar hashes")
    void testPasswordEncoder_CodificaYVerificaPassword() {
        SecurityConfig config = new SecurityConfig();
        PasswordEncoder encoder = config.passwordEncoder();

        String encoded = encoder.encode("Segura123!");

        assertNotNull(encoded);
        assertTrue(encoder.matches("Segura123!", encoded));
        assertFalse(encoder.matches("Incorrecta1!", encoded));
    }

    @Test
    @DisplayName("generarToken debe construir un JWT firmado con claims de correo, clienteId y usuarioId")
    void testGenerarToken_ConSecretoConfigurado() {
        SecurityConfig config = new SecurityConfig();
        ReflectionTestUtils.setField(config, "jwtSecret", "ClaveJwtSecretaDePrueba2026SuperSegura");
        ReflectionTestUtils.setField(config, "jwtExpirationMs", 3600000L);

        String token = config.generarToken("mariana@example.com", 10, 20);

        assertNotNull(token);
        assertEquals(3, token.split("\\.").length);
    }

    @Test
    @DisplayName("validarYDecodificarToken debe verificar JWT válido con clave efímera de respaldo")
    void testValidarYDecodificarToken_ConClaveEfimeraYValido() {
        SecurityConfig config = new SecurityConfig();
        ReflectionTestUtils.setField(config, "jwtSecret", "");
        ReflectionTestUtils.setField(config, "jwtExpirationMs", 3600000L);

        String token = config.generarToken("mariana@example.com", 15, 30);
        DecodedJWT decoded = config.validarYDecodificarToken(token);

        assertEquals("mariana@example.com", decoded.getSubject());
        assertEquals(15, decoded.getClaim("clienteId").asInt());
        assertEquals(30, decoded.getClaim("usuarioId").asInt());
    }

    @Test
    @DisplayName("validarYDecodificarToken debe rechazar tokens manipulados o con firma inválida")
    void testValidarYDecodificarToken_TokenInvalido() {
        SecurityConfig config = new SecurityConfig();
        ReflectionTestUtils.setField(config, "jwtSecret", "ClaveJwtSecretaDePrueba2026SuperSegura");
        ReflectionTestUtils.setField(config, "jwtExpirationMs", 3600000L);

        assertThrows(JWTVerificationException.class, () -> config.validarYDecodificarToken("token.invalido.firma"));
    }
}

