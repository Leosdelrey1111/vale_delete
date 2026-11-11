package com.proyecto.servicios.util;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class AesEncryptionServiceTest {

    private static final String CLAVE_32_BYTES = "GestoPagoAESSecretKey2026Secure32";
    private static final String ALG_CBC = "AES/CBC/PKCS5Padding";
    private static final String ALG_ECB = "AES/ECB/PKCS5Padding";
    private static final String ALG_INVALIDO = "ALGORITMO_INEXISTENTE";
    private static final String TEXTO_REFERENCIA = "ReferenciaPago123456";

    @Test
    @DisplayName("cifrar en modo CBC debe generar IV aleatorio distinto por invocación")
    void testCifrar_ModoCbc_GeneraIvAleatorioDistinto() {
        AesEncryptionService service = new AesEncryptionService(CLAVE_32_BYTES, ALG_CBC);

        String cifrado1 = service.cifrar(TEXTO_REFERENCIA);
        String cifrado2 = service.cifrar(TEXTO_REFERENCIA);

        assertNotNull(cifrado1);
        assertNotNull(cifrado2);
        assertNotEquals(TEXTO_REFERENCIA, cifrado1);
        assertNotEquals(cifrado1, cifrado2, "Cada cifrado debe generar un IV aleatorio diferente");
    }

    @Test
    @DisplayName("cifrar con clave corta y modo ECB debe derivar clave SHA-256")
    void testCifrar_ClaveCortaYModoSinIv() {
        AesEncryptionService service = new AesEncryptionService("clave-corta", ALG_ECB);

        String cifrado = service.cifrar("MensajeSeguro2026");

        assertNotNull(cifrado);
        assertNotEquals("MensajeSeguro2026", cifrado);
    }

    @Test
    @DisplayName("cifrar con entrada null debe retornar null")
    void testCifrar_EntradaNula_RetornaNull() {
        AesEncryptionService service = new AesEncryptionService(CLAVE_32_BYTES, ALG_CBC);

        assertNull(service.cifrar(null));
    }

    @Test
    @DisplayName("cifrar sin clave configurada debe usar clave efímera sin fallar")
    void testCifrar_SinClave_UsaClaveEfimera() {
        AesEncryptionService service = new AesEncryptionService("", ALG_CBC);

        String cifrado = service.cifrar("dato-sensible");

        assertNotNull(cifrado);
        assertNotEquals("dato-sensible", cifrado);
    }

    @Test
    @DisplayName("cifrar con algoritmo inexistente debe lanzar IllegalStateException")
    void testCifrar_AlgoritmoInvalido_LanzaIllegalStateException() {
        AesEncryptionService invalidAlg = new AesEncryptionService(CLAVE_32_BYTES, ALG_INVALIDO);

        assertThrows(IllegalStateException.class, () -> invalidAlg.cifrar("texto"));
    }

    @Test
    @DisplayName("descifrar en modo CBC debe recuperar el texto original desde cifrados con IV dinámico")
    void testDescifrar_ModoCbc_RecuperaTextoOriginal() {
        AesEncryptionService service = new AesEncryptionService(CLAVE_32_BYTES, ALG_CBC);
        String cifrado = service.cifrar(TEXTO_REFERENCIA);

        String descifrado = service.descifrar(cifrado);

        assertEquals(TEXTO_REFERENCIA, descifrado);
    }

    @Test
    @DisplayName("descifrar en modo ECB con clave corta debe recuperar el texto original")
    void testDescifrar_ClaveCortaYModoSinIv_RecuperaTextoOriginal() {
        AesEncryptionService service = new AesEncryptionService("clave-corta", ALG_ECB);
        String cifrado = service.cifrar("MensajeSeguro2026");

        String descifrado = service.descifrar(cifrado);

        assertEquals("MensajeSeguro2026", descifrado);
    }

    @Test
    @DisplayName("descifrar con entrada null debe retornar null")
    void testDescifrar_EntradaNula_RetornaNull() {
        AesEncryptionService service = new AesEncryptionService(CLAVE_32_BYTES, ALG_CBC);

        assertNull(service.descifrar(null));
    }

    @Test
    @DisplayName("descifrar usando la misma instancia con clave efímera debe recuperar el texto original")
    void testDescifrar_ConClaveEfimera_RecuperaTextoOriginal() {
        AesEncryptionService service = new AesEncryptionService("", ALG_CBC);
        String cifrado = service.cifrar("dato-sensible");

        String descifrado = service.descifrar(cifrado);

        assertEquals("dato-sensible", descifrado);
    }

    @Test
    @DisplayName("descifrar payload Base64 inválido debe lanzar IllegalArgumentException")
    void testDescifrar_PayloadNoBase64_LanzaIllegalArgumentException() {
        AesEncryptionService service = new AesEncryptionService(CLAVE_32_BYTES, ALG_CBC);

        assertThrows(IllegalArgumentException.class, () -> service.descifrar("no-es-valido-base64-iv"));
    }

    @Test
    @DisplayName("descifrar payload menor o igual al tamaño del IV en modo CBC debe lanzar IllegalArgumentException")
    void testDescifrar_PayloadIncompletoCbc_LanzaIllegalArgumentException() {
        AesEncryptionService service = new AesEncryptionService(CLAVE_32_BYTES, ALG_CBC);

        assertThrows(IllegalArgumentException.class, () -> service.descifrar("AAAA"));
    }

    @Test
    @DisplayName("descifrar con algoritmo inexistente debe lanzar IllegalStateException")
    void testDescifrar_AlgoritmoInvalido_LanzaIllegalStateException() {
        AesEncryptionService cbcService = new AesEncryptionService(CLAVE_32_BYTES, ALG_CBC);
        String valido = cbcService.cifrar("texto");
        AesEncryptionService invalidAlg = new AesEncryptionService(CLAVE_32_BYTES, ALG_INVALIDO);

        assertThrows(IllegalStateException.class, () -> invalidAlg.descifrar(valido));
    }
}
