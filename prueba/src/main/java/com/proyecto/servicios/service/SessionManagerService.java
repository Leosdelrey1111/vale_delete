package com.proyecto.servicios.service;

import lombok.Builder;
import lombok.Data;
import lombok.extern.slf4j.Slf4j;
import org.apache.commons.lang3.StringUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.time.LocalDateTime;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Gestiona retos 2FA (expiran en 5 min, max. intentos) y la sesion exclusiva por usuario.
 * Usa Redis si esta disponible y memoria local como respaldo.
 */
@Slf4j
@Service
public class SessionManagerService {

    public static final int MAX_INTENTOS_2FA = 5;

    private static final String REDIS_PREFIX_SESSION = "session:active:";
    private static final String REDIS_PREFIX_PLATFORM = "session:platform:";
    private static final String REDIS_PREFIX_2FA = "auth:2fa:";
    private static final String REDIS_PREFIX_2FA_ATTEMPTS = "auth:2fa:attempts:";
    private static final Duration SESSION_TTL = Duration.ofHours(24);
    private static final Duration OTP_TTL = Duration.ofMinutes(5);

    // Fallback en memoria si Redis no está disponible
    private final Map<String, String> localSessionStore = new ConcurrentHashMap<>();
    private final Map<String, String> localPlatformStore = new ConcurrentHashMap<>();
    private final Map<String, OtpChallenge> localOtpStore = new ConcurrentHashMap<>();

    private final StringRedisTemplate redisTemplate;

    @Autowired
    public SessionManagerService(@Autowired(required = false) StringRedisTemplate redisTemplate) {
        this.redisTemplate = redisTemplate;
    }

    /** Reto 2FA. Nunca contiene el codigo OTP (el segundo factor es TOTP calculado por el cliente). */
    @Data
    @Builder
    public static class OtpChallenge {
        private String challengeId;
        private String correo;
        private Integer usuarioId;
        private Integer clienteId;
        private String plataforma;
        private int intentos;
        private LocalDateTime expiraEn;

        public boolean bloqueado() {
            return intentos >= MAX_INTENTOS_2FA;
        }
    }

    // ------------------------------------------------------------------ 2FA

    public String crearReto2FA(String correo, Integer usuarioId, Integer clienteId, String plataforma) {
        purgarRetosExpirados();
        String challengeId = UUID.randomUUID().toString();
        String plat = StringUtils.defaultIfBlank(plataforma, "WEB").toUpperCase();
        OtpChallenge challenge = OtpChallenge.builder()
                .challengeId(challengeId)
                .correo(correo)
                .usuarioId(usuarioId)
                .clienteId(clienteId)
                .plataforma(plat)
                .intentos(0)
                .expiraEn(LocalDateTime.now().plus(OTP_TTL))
                .build();

        try {
            if (redisTemplate != null) {
                redisTemplate.opsForValue().set(REDIS_PREFIX_2FA + challengeId,
                        correo + "|" + usuarioId + "|" + clienteId + "|" + plat, OTP_TTL);
            }
        } catch (Exception e) {
            log.warn("Redis no disponible para 2FA, usando almacenamiento en memoria: {}", e.getClass().getSimpleName());
        }
        localOtpStore.put(challengeId, challenge);
        return challengeId;
    }

    /** Devuelve el reto vigente (con intentos acumulados) o null si no existe / expiró. */
    public OtpChallenge obtenerReto2FA(String challengeId) {
        if (StringUtils.isBlank(challengeId)) {
            return null;
        }
        OtpChallenge challenge = localOtpStore.get(challengeId);
        if (challenge != null) {
            if (challenge.getExpiraEn().isBefore(LocalDateTime.now())) {
                eliminarReto(challengeId);
                return null;
            }
            challenge.setIntentos(Math.max(challenge.getIntentos(), intentosRedis(challengeId)));
            return challenge;
        }

        try {
            if (redisTemplate != null) {
                String val = redisTemplate.opsForValue().get(REDIS_PREFIX_2FA + challengeId);
                if (val != null) {
                    String[] parts = val.split("\\|");
                    if (parts.length >= 4) {
                        return OtpChallenge.builder()
                                .challengeId(challengeId)
                                .correo(parts[0])
                                .usuarioId(Integer.parseInt(parts[1]))
                                .clienteId("null".equals(parts[2]) ? null : Integer.parseInt(parts[2]))
                                .plataforma(parts[3])
                                .intentos(intentosRedis(challengeId))
                                .expiraEn(LocalDateTime.now().plus(OTP_TTL))
                                .build();
                    }
                }
            }
        } catch (Exception e) {
            log.warn("Error leyendo 2FA de Redis: {}", e.getClass().getSimpleName());
        }
        return null;
    }

    /** Registra un intento fallido y devuelve el total acumulado para el reto. */
    public int registrarIntentoFallido(String challengeId) {
        int total = 0;
        OtpChallenge challenge = localOtpStore.get(challengeId);
        if (challenge != null) {
            synchronized (challenge) {
                challenge.setIntentos(challenge.getIntentos() + 1);
                total = challenge.getIntentos();
            }
        }
        try {
            if (redisTemplate != null) {
                Long n = redisTemplate.opsForValue().increment(REDIS_PREFIX_2FA_ATTEMPTS + challengeId);
                redisTemplate.expire(REDIS_PREFIX_2FA_ATTEMPTS + challengeId, OTP_TTL);
                if (n != null) {
                    total = Math.max(total, n.intValue());
                }
            }
        } catch (Exception e) {
            log.warn("Error registrando intento 2FA en Redis: {}", e.getClass().getSimpleName());
        }
        return total;
    }

    /** Consume (elimina) el reto tras una verificación exitosa. */
    public void consumirReto2FA(String challengeId) {
        if (challengeId != null) {
            eliminarReto(challengeId);
        }
    }

    private int intentosRedis(String challengeId) {
        try {
            if (redisTemplate != null) {
                String v = redisTemplate.opsForValue().get(REDIS_PREFIX_2FA_ATTEMPTS + challengeId);
                return v != null ? Integer.parseInt(v) : 0;
            }
        } catch (Exception ignored) {
            // respaldo local
        }
        return 0;
    }

    private void eliminarReto(String challengeId) {
        localOtpStore.remove(challengeId);
        try {
            if (redisTemplate != null) {
                redisTemplate.delete(REDIS_PREFIX_2FA + challengeId);
                redisTemplate.delete(REDIS_PREFIX_2FA_ATTEMPTS + challengeId);
            }
        } catch (Exception ignored) {
            // TTL de Redis lo limpiará
        }
    }

    private void purgarRetosExpirados() {
        LocalDateTime ahora = LocalDateTime.now();
        localOtpStore.values().removeIf(c -> c.getExpiraEn().isBefore(ahora));
    }

    // -------------------------------------------------------------- sesiones

    /**
     * Registra una nueva sesión activa para el usuario, INVALIDANDO la sesión previa en cualquier plataforma
     */
    public String registrarSesionActiva(Integer usuarioId, String plataforma) {
        String nuevaSessionId = "SESS-" + UUID.randomUUID().toString().replace("-", "").substring(0, 16).toUpperCase();
        String userIdStr = String.valueOf(usuarioId);
        String plat = StringUtils.defaultIfBlank(plataforma, "WEB").toUpperCase();

        try {
            if (redisTemplate != null) {
                redisTemplate.opsForValue().set(REDIS_PREFIX_SESSION + userIdStr, nuevaSessionId, SESSION_TTL);
                redisTemplate.opsForValue().set(REDIS_PREFIX_PLATFORM + userIdStr, plat, SESSION_TTL);
            }
        } catch (Exception e) {
            log.warn("Redis no disponible para guardar sesión, usando almacenamiento local: {}", e.getClass().getSimpleName());
        }

        localSessionStore.put(userIdStr, nuevaSessionId);
        localPlatformStore.put(userIdStr, plat);

        log.info("Sesión exclusiva activada para usuarioId={} en plataforma={}", usuarioId, plat);
        return nuevaSessionId;
    }

    /** Sesión activa actual del usuario (o null). */
    private String sesionActiva(Integer usuarioId) {
        String userIdStr = String.valueOf(usuarioId);
        String sesionActiva = null;
        try {
            if (redisTemplate != null) {
                sesionActiva = redisTemplate.opsForValue().get(REDIS_PREFIX_SESSION + userIdStr);
            }
        } catch (Exception e) {
            log.warn("Error consultando sesión en Redis: {}", e.getClass().getSimpleName());
        }
        if (sesionActiva == null) {
            sesionActiva = localSessionStore.get(userIdStr);
        }
        return sesionActiva;
    }

    public boolean tieneSesionActiva(Integer usuarioId) {
        return usuarioId != null && sesionActiva(usuarioId) != null;
    }

    /**
     * Verifica si una sesión específica sigue siendo la única activa
     */
    public boolean esSesionValida(Integer usuarioId, String sessionId) {
        if (usuarioId == null || StringUtils.isBlank(sessionId)) {
            return false;
        }
        return sessionId.trim().equals(sesionActiva(usuarioId));
    }

    /**
     * Obtiene la plataforma donde está la sesión activa actualmente
     */
    public String obtenerPlataformaActiva(Integer usuarioId) {
        if (usuarioId == null) return "DESCONOCIDA";
        String userIdStr = String.valueOf(usuarioId);
        String plat = null;
        try {
            if (redisTemplate != null) {
                plat = redisTemplate.opsForValue().get(REDIS_PREFIX_PLATFORM + userIdStr);
            }
        } catch (Exception ignored) {
            // respaldo local
        }
        if (plat == null) {
            plat = localPlatformStore.get(userIdStr);
        }
        return StringUtils.defaultIfBlank(plat, "OTRA_PLATAFORMA");
    }

    /**
     * Invalida la sesión activa (Logout manual)
     */
    public void cerrarSesion(Integer usuarioId) {
        if (usuarioId == null) return;
        String userIdStr = String.valueOf(usuarioId);
        try {
            if (redisTemplate != null) {
                redisTemplate.delete(REDIS_PREFIX_SESSION + userIdStr);
                redisTemplate.delete(REDIS_PREFIX_PLATFORM + userIdStr);
            }
        } catch (Exception ignored) {
            // respaldo local
        }
        localSessionStore.remove(userIdStr);
        localPlatformStore.remove(userIdStr);
        log.info("Sesión cerrada para usuarioId={}", usuarioId);
    }

    // ------------------------------------------------------------------ PIN TRANSACCIONAL ALEATORIO
    private static final String REDIS_PREFIX_PIN = "security:pin:";
    private static final Duration PIN_TTL = Duration.ofHours(24);
    private final Map<String, String> localPinStore = new ConcurrentHashMap<>();
    private static final java.security.SecureRandom SECURE_RANDOM = new java.security.SecureRandom();

    /**
     * Genera un PIN aleatorio de 4 dígitos (0000-9999), lo almacena y lo retorna.
     */
    public String generarPinTransaccional(Integer usuarioId, String correo) {
        int num = SECURE_RANDOM.nextInt(10000);
        String pin = String.format("%04d", num);
        guardarPinTransaccional(usuarioId, correo, pin);
        return pin;
    }

    public void guardarPinTransaccional(Integer usuarioId, String correo, String pin) {
        if (StringUtils.isBlank(pin)) return;
        String pinLimpio = pin.trim();
        if (usuarioId != null) {
            String kUser = REDIS_PREFIX_PIN + "uid:" + usuarioId;
            localPinStore.put(kUser, pinLimpio);
            try {
                if (redisTemplate != null) redisTemplate.opsForValue().set(kUser, pinLimpio, PIN_TTL);
            } catch (Exception e) {
                log.warn("No se pudo guardar PIN en Redis para uid={}: {}", usuarioId, e.getMessage());
            }
        }
        if (StringUtils.isNotBlank(correo)) {
            String kMail = REDIS_PREFIX_PIN + "mail:" + correo.trim().toLowerCase();
            localPinStore.put(kMail, pinLimpio);
            try {
                if (redisTemplate != null) redisTemplate.opsForValue().set(kMail, pinLimpio, PIN_TTL);
            } catch (Exception e) {
                log.warn("No se pudo guardar PIN en Redis para correo={}: {}", correo, e.getMessage());
            }
        }
        log.info("PIN transaccional aleatorio registrado para usuarioId={} correo={}", usuarioId, correo);
    }

    public String obtenerPinTransaccional(Integer usuarioId, String correo) {
        String pin = null;
        if (usuarioId != null) {
            String kUser = REDIS_PREFIX_PIN + "uid:" + usuarioId;
            try {
                if (redisTemplate != null) pin = redisTemplate.opsForValue().get(kUser);
            } catch (Exception e) {
                log.debug("Fallback local al leer PIN en Redis uid={}: {}", usuarioId, e.getMessage());
            }
            if (pin == null) pin = localPinStore.get(kUser);
        }
        if (pin == null && StringUtils.isNotBlank(correo)) {
            String kMail = REDIS_PREFIX_PIN + "mail:" + correo.trim().toLowerCase();
            try {
                if (redisTemplate != null) pin = redisTemplate.opsForValue().get(kMail);
            } catch (Exception e) {
                log.debug("Fallback local al leer PIN en Redis correo={}: {}", correo, e.getMessage());
            }
            if (pin == null) pin = localPinStore.get(kMail);
        }
        return pin;
    }

    public boolean validarPinTransaccional(Integer usuarioId, String correo, String pinIngresado) {
        if (StringUtils.isBlank(pinIngresado)) return false;
        String guardado = obtenerPinTransaccional(usuarioId, correo);
        return guardado != null && pinIngresado.trim().equals(guardado.trim());
    }
}
