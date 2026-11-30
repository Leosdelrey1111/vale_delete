package com.proyecto.servicios.util;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Component;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.time.Clock;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.regex.Pattern;

/**
 * TOTP (RFC 6238) con HMAC-SHA1, 6 digitos y paso de 30 s, sin dependencias externas.
 * El secreto se persiste cifrado con {@link AesEncryptionService}.
 */
@Component
public class TotpService {

    public static final int NO_COINCIDE = -1;
    public static final int REPLAY = -2;

    static final int PERIODO_SEGUNDOS = 30;
    static final int DIGITOS = 6;
    static final int VENTANA = 1;
    static final int NUM_CODIGOS_RESPALDO = 8;

    private static final String BASE32 = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";
    private static final String ALFABETO_RESPALDO = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    private static final Pattern PATRON_TOTP = Pattern.compile("^\\d{6}$");
    private static final Pattern PATRON_RESPALDO = Pattern.compile("^[A-Z0-9]{4}-?[A-Z0-9]{4}$");
    private static final SecureRandom RANDOM = new SecureRandom();

    private final AesEncryptionService aes;
    private final Clock clock;
    private final BCryptPasswordEncoder respaldoEncoder = new BCryptPasswordEncoder(10);

    @Autowired
    public TotpService(AesEncryptionService aes) {
        this(aes, Clock.systemUTC());
    }

    public TotpService(AesEncryptionService aes, Clock clock) {
        this.aes = aes;
        this.clock = clock;
    }

    // ---------------------------------------------------------------- secreto

    public String nuevoSecretoBase32() {
        byte[] bytes = new byte[20];
        RANDOM.nextBytes(bytes);
        return base32Encode(bytes);
    }

    public String cifrarSecreto(String secretoBase32) {
        return aes.cifrar(secretoBase32);
    }

    public String descifrarSecreto(String cifrado) {
        return aes.descifrar(cifrado);
    }

    public String otpauthUri(String issuer, String cuenta, String secretoBase32) {
        String iss = enc(issuer);
        return "otpauth://totp/" + iss + ":" + enc(cuenta)
                + "?secret=" + secretoBase32 + "&issuer=" + iss
                + "&algorithm=SHA1&digits=" + DIGITOS + "&period=" + PERIODO_SEGUNDOS;
    }

    // ------------------------------------------------------------------- TOTP

    public long pasoActual() {
        return clock.millis() / 1000L / PERIODO_SEGUNDOS;
    }

    public static boolean pareceCodigoTotp(String codigo) {
        return codigo != null && PATRON_TOTP.matcher(codigo.trim()).matches();
    }

    public String generarCodigo(String secretoBase32, long paso) {
        try {
            byte[] key = base32Decode(secretoBase32);
            byte[] msg = new byte[8];
            long c = paso;
            for (int i = 7; i >= 0; i--) {
                msg[i] = (byte) (c & 0xFF);
                c >>= 8;
            }
            Mac mac = Mac.getInstance("HmacSHA1");
            mac.init(new SecretKeySpec(key, "HmacSHA1"));
            byte[] h = mac.doFinal(msg);
            int off = h[h.length - 1] & 0x0F;
            int bin = ((h[off] & 0x7F) << 24) | ((h[off + 1] & 0xFF) << 16)
                    | ((h[off + 2] & 0xFF) << 8) | (h[off + 3] & 0xFF);
            int otp = bin % 1_000_000;
            return String.format("%06d", otp);
        } catch (GeneralSecurityException e) {
            throw new IllegalStateException("No fue posible calcular el TOTP", e);
        }
    }

    /**
     * Verifica el codigo con ventana +-1 paso.
     *
     * @return paso de tiempo que coincidio (&gt;= 0), {@link #REPLAY} si coincide con un paso ya
     * utilizado (paso &lt;= ultimoPasoUsado) o {@link #NO_COINCIDE}.
     */
    public long verificar(String secretoBase32, String codigo, Long ultimoPasoUsado) {
        if (!pareceCodigoTotp(codigo) || secretoBase32 == null) {
            return NO_COINCIDE;
        }
        byte[] ingresado = codigo.trim().getBytes(StandardCharsets.US_ASCII);
        long actual = pasoActual();
        long coincidencia = NO_COINCIDE;
        for (long paso = actual - VENTANA; paso <= actual + VENTANA; paso++) {
            byte[] esperado = generarCodigo(secretoBase32, paso).getBytes(StandardCharsets.US_ASCII);
            if (MessageDigest.isEqual(esperado, ingresado)) {
                coincidencia = paso;
            }
        }
        if (coincidencia == NO_COINCIDE) {
            return NO_COINCIDE;
        }
        if (ultimoPasoUsado != null && coincidencia <= ultimoPasoUsado) {
            return REPLAY;
        }
        return coincidencia;
    }

    // -------------------------------------------------------- codigos respaldo

    public List<String> generarCodigosRespaldo() {
        List<String> codigos = new ArrayList<>();
        for (int i = 0; i < NUM_CODIGOS_RESPALDO; i++) {
            StringBuilder sb = new StringBuilder();
            for (int j = 0; j < 8; j++) {
                if (j == 4) sb.append('-');
                sb.append(ALFABETO_RESPALDO.charAt(RANDOM.nextInt(ALFABETO_RESPALDO.length())));
            }
            codigos.add(sb.toString());
        }
        return codigos;
    }

    public String hashearCodigosRespaldo(List<String> codigos) {
        return String.join(",", codigos.stream().map(c -> respaldoEncoder.encode(normalizarRespaldo(c))).toList());
    }

    public static boolean pareceCodigoRespaldo(String codigo) {
        return codigo != null && PATRON_RESPALDO.matcher(codigo.trim().toUpperCase()).matches();
    }

    /**
     * Si el codigo coincide con alguno de los hashes, devuelve los hashes restantes (CSV, posiblemente
     * vacio) consumiendo el codigo (un solo uso); si no coincide devuelve null.
     */
    public String consumirCodigoRespaldo(String codigo, String hashesCsv) {
        if (!pareceCodigoRespaldo(codigo) || hashesCsv == null || hashesCsv.isBlank()) {
            return null;
        }
        String normal = normalizarRespaldo(codigo);
        List<String> hashes = new ArrayList<>(Arrays.asList(hashesCsv.split(",")));
        for (int i = 0; i < hashes.size(); i++) {
            if (respaldoEncoder.matches(normal, hashes.get(i))) {
                hashes.remove(i);
                return String.join(",", hashes);
            }
        }
        return null;
    }

    public static int contarRespaldo(String hashesCsv) {
        return (hashesCsv == null || hashesCsv.isBlank()) ? 0 : hashesCsv.split(",").length;
    }

    private static String normalizarRespaldo(String c) {
        String s = c.trim().toUpperCase().replace("-", "");
        return s.substring(0, 4) + "-" + s.substring(4);
    }

    // ----------------------------------------------------------------- base32

    static String base32Encode(byte[] data) {
        StringBuilder sb = new StringBuilder();
        int buffer = 0, bits = 0;
        for (byte b : data) {
            buffer = (buffer << 8) | (b & 0xFF);
            bits += 8;
            while (bits >= 5) {
                sb.append(BASE32.charAt((buffer >> (bits - 5)) & 31));
                bits -= 5;
            }
        }
        if (bits > 0) {
            sb.append(BASE32.charAt((buffer << (5 - bits)) & 31));
        }
        return sb.toString();
    }

    static byte[] base32Decode(String s) {
        String clean = s.trim().replace("=", "").replace(" ", "").toUpperCase();
        byte[] out = new byte[clean.length() * 5 / 8];
        int buffer = 0, bits = 0, idx = 0;
        for (char ch : clean.toCharArray()) {
            int val = BASE32.indexOf(ch);
            if (val < 0) throw new IllegalArgumentException("Base32 invalido");
            buffer = (buffer << 5) | val;
            bits += 5;
            if (bits >= 8) {
                out[idx++] = (byte) ((buffer >> (bits - 8)) & 0xFF);
                bits -= 8;
            }
        }
        return out;
    }

    private static String enc(String v) {
        return URLEncoder.encode(v, StandardCharsets.UTF_8).replace("+", "%20");
    }
}
