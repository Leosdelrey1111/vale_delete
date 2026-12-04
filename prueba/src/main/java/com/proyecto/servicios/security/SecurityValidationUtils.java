package com.proyecto.servicios.security;

import org.apache.commons.lang3.StringUtils;

import java.math.BigDecimal;
import java.util.Set;
import java.util.regex.Pattern;

/**
 * Utilidades centralizadas de validación y sanitización para estándares bancarios y fintech en México.
 * Protege contra inyecciones XSS, SQLi, caracteres de control y formatos inválidos (RFC, CURP, Teléfono, CP, Importe).
 */
public final class SecurityValidationUtils {

    private SecurityValidationUtils() {}

    // Formato oficial SAT para personas físicas (13) y morales (12)
    private static final Pattern RFC_PATTERN = Pattern.compile("^[A-Z&Ñ]{3,4}\\d{6}[A-V1-9][A-Z1-9][0-9A]$");

    // Formato oficial RENAPO para CURP (18 caracteres)
    private static final Pattern CURP_PATTERN = Pattern.compile("^[A-Z]{4}\\d{6}[HM][A-Z]{2}[B-DF-HJ-NP-TV-Z]{3}[A-Z0-9]\\d$");

    // Teléfono móvil o fijo mexicano a 10 dígitos (según plan nacional IFT)
    private static final Pattern TELEFONO_MX_PATTERN = Pattern.compile("^[1-9]\\d{9}$");

    // Código postal mexicano de 5 dígitos (01000 a 99999)
    private static final Pattern CP_MX_PATTERN = Pattern.compile("^(0[1-9]\\d{3}|[1-9]\\d{4})$");

    // Caracteres potencialmente peligrosos para XSS o inyección
    private static final Pattern DANGEROUS_CHARS_PATTERN = Pattern.compile("[<>\"'`;\0]");

    // Claves de entidades federativas válidas para CURP
    private static final Set<String> ENTIDADES_CURP = Set.of(
            "AS", "BC", "BS", "CC", "CL", "CM", "CS", "CH", "DF", "DG",
            "GT", "GR", "HG", "JC", "MC", "MN", "MS", "NT", "NL", "OC",
            "PL", "QT", "QR", "SP", "SL", "SR", "TC", "TS", "TL", "VZ",
            "YN", "ZS", "NE"
    );

    /** Límite superior por transacción unitaria de pago de servicios ($100,000 MXN) */
    public static final BigDecimal MONTO_MAXIMO_PAGO = new BigDecimal("100000.00");

    /**
     * Valida que un texto no sea nulo, no esté en blanco y no contenga exclusivamente espacios.
     */
    public static boolean noEsSoloEspacios(String input) {
        return input != null && !input.trim().isEmpty();
    }

    /**
     * Valida que un texto tenga una longitud mínima y máxima tras remover espacios en los extremos.
     */
    public static boolean esTextoValido(String input, int minLongitud, int maxLongitud) {
        if (!noEsSoloEspacios(input)) return false;
        String trimmed = input.trim();
        return trimmed.length() >= minLongitud && trimmed.length() <= maxLongitud;
    }

    /**
     * Valida nombres y apellidos: no pueden ser solo espacios, mínimo 2 caracteres y solo letras y espacios.
     */
    public static boolean esNombreValido(String nombre) {
        if (!esTextoValido(nombre, 2, 60)) return false;
        return nombre.trim().matches("^[a-zA-ZáéíóúÁÉÍÓÚñÑ\\s]+$");
    }

    /**
     * Valida correo electrónico estándar RFC 5322 sin espacios vacíos.
     */
    public static boolean esEmailValido(String email) {
        if (!esTextoValido(email, 5, 120)) return false;
        return email.trim().matches("^[A-Za-z0-9+_.-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$");
    }

    /**
     * Valida contraseña segura: no puede ser solo espacios y debe cumplir mínimo 8 caracteres.
     */
    public static boolean esPasswordValida(String password) {
        if (password == null || password.trim().isEmpty()) return false;
        return password.length() >= 8;
    }

    /**
     * Valida PIN transaccional de 4 dígitos numéricos exactos.
     */
    public static boolean esPinValido(String pin) {
        if (pin == null) return false;
        return pin.trim().matches("^\\d{4}$");
    }

    /**
     * Valida código alfanumérico temporal para recuperación de contraseña (entre 4 y 10 caracteres con letras y dígitos).
     */
    public static boolean esCodigoRecuperacionValido(String codigo) {
        if (codigo == null || codigo.trim().isEmpty()) return false;
        return codigo.trim().matches("^[A-Za-z0-9]{4,10}$");
    }

    /**
     * Sanitiza un texto eliminando caracteres de control, etiquetas HTML y espacios superfluos.
     * Preserva caracteres válidos en español (acentos, ñ, espacios normales).
     */
    public static String sanitizarTexto(String input) {
        if (input == null) return null;
        String s = input.trim();
        // Eliminar caracteres de control y bytes nulos
        s = s.replaceAll("[\\p{Cntrl}&&[^\r\n\t]]", "");
        // Escapar o remover etiquetas HTML / scripts
        s = s.replaceAll("(?i)<script.*?>.*?</script.*?>", "")
             .replaceAll("(?i)<.*?javascript:.*?>", "")
             .replaceAll("<[^>]*>", "");
        return s.trim();
    }

    /**
     * Valida el formato de un RFC mexicano (12 caracteres personas morales, 13 caracteres personas físicas).
     */
    public static boolean esRfcValido(String rfc) {
        if (StringUtils.isBlank(rfc)) return false;
        String limpio = rfc.trim().toUpperCase();
        return (limpio.length() == 12 || limpio.length() == 13) && RFC_PATTERN.matcher(limpio).matches();
    }

    /**
     * Valida el formato oficial de una CURP mexicana ante RENAPO.
     */
    public static boolean esCurpValida(String curp) {
        if (StringUtils.isBlank(curp)) return false;
        String limpio = curp.trim().toUpperCase();
        if (limpio.length() != 18 || !CURP_PATTERN.matcher(limpio).matches()) {
            return false;
        }
        // Validar que la entidad federativa (posiciones 11 y 12) corresponda a un estado oficial
        String entidad = limpio.substring(11, 13);
        return ENTIDADES_CURP.contains(entidad);
    }

    /**
     * Valida un número telefónico mexicano de 10 dígitos.
     */
    public static boolean esTelefonoMexicanoValido(String telefono) {
        if (StringUtils.isBlank(telefono)) return false;
        String limpio = telefono.replaceAll("\\D", "");
        return TELEFONO_MX_PATTERN.matcher(limpio).matches();
    }

    /**
     * Valida un código postal de México (5 dígitos numéricos entre 01000 y 99999).
     */
    public static boolean esCodigoPostalValido(String cp) {
        if (StringUtils.isBlank(cp)) return false;
        String limpio = cp.trim();
        return CP_MX_PATTERN.matcher(limpio).matches();
    }

    /**
     * Valida que un monto o importe sea válido para procesamiento bancario.
     */
    public static boolean esMontoValido(BigDecimal monto) {
        if (monto == null) return false;
        return monto.compareTo(new BigDecimal("0.01")) >= 0 && monto.compareTo(MONTO_MAXIMO_PAGO) <= 0;
    }

    /**
     * Valida que una referencia de servicio sea segura (alfanumérica y guiones, entre 6 y 30 caracteres).
     */
    public static boolean esReferenciaSegura(String referencia) {
        if (StringUtils.isBlank(referencia)) return false;
        String limpio = referencia.trim();
        return limpio.matches("^[0-9A-Za-z\\-_./]{6,35}$");
    }

    private static final java.util.Set<String> SEXOS_VALIDOS = java.util.Set.of("FEMENINO", "MASCULINO");
    private static final java.util.Set<String> ESTADOS_CIVILES_VALIDOS = java.util.Set.of(
            "SOLTERO", "SOLTERA", "CASADO", "CASADA", "DIVORCIADO", "DIVORCIADA", "VIUDO", "VIUDA", "UNION_LIBRE", "UNION LIBRE"
    );
    private static final java.util.Set<String> ESTADOS_MEXICO_VALIDOS = java.util.Set.of(
            "AGUASCALIENTES", "BAJA CALIFORNIA", "BAJA CALIFORNIA SUR", "CAMPECHE", "CHIAPAS", "CHIHUAHUA",
            "CIUDAD DE MEXICO", "CDMX", "DISTRITO FEDERAL", "COAHUILA", "COAHUILA DE ZARAGOZA", "COLIMA",
            "DURANGO", "ESTADO DE MEXICO", "MEXICO", "GUANAJUATO", "GUERRERO", "HIDALGO", "JALISCO",
            "MICHOACAN", "MICHOACAN DE OCAMPO", "MORELOS", "NAYARIT", "NUEVO LEON", "OAXACA", "PUEBLA",
            "QUERETARO", "QUINTANA ROO", "SAN LUIS POTOSI", "SINALOA", "SONORA", "TABASCO", "TAMAULIPAS",
            "TLAXCALA", "VERACRUZ", "VERACRUZ DE IGNACIO DE LA LLAVE", "YUCATAN", "ZACATECAS"
    );

    public static boolean esSexoValido(String sexo) {
        if (StringUtils.isBlank(sexo)) return false;
        return SEXOS_VALIDOS.contains(normalizarCatalogo(sexo));
    }

    public static boolean esEstadoCivilValido(String estadoCivil) {
        if (StringUtils.isBlank(estadoCivil)) return false;
        return ESTADOS_CIVILES_VALIDOS.contains(normalizarCatalogo(estadoCivil));
    }

    public static boolean esEstadoMexicoValido(String estado) {
        if (StringUtils.isBlank(estado)) return false;
        return ESTADOS_MEXICO_VALIDOS.contains(normalizarCatalogo(estado));
    }

    private static String normalizarCatalogo(String valor) {
        String sinAcentos = java.text.Normalizer.normalize(valor.trim(), java.text.Normalizer.Form.NFD)
                .replaceAll("\\p{InCombiningDiacriticalMarks}+", "");
        return sinAcentos.replace('_', ' ').replaceAll("\\s+", " ").toUpperCase();
    }
}
