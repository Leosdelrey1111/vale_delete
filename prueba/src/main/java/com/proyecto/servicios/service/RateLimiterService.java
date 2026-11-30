package com.proyecto.servicios.service;

import com.proyecto.servicios.exception.DemasiadasSolicitudesException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.Duration;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Rate limit de ventana fija. Redis si está disponible; memoria local como respaldo
 * (mismo estilo que {@link SessionManagerService}).
 */
@Slf4j
@Service
public class RateLimiterService {

    static final int LOGIN_POR_IP_MAX = 500;
    static final int LOGIN_POR_IP_CORREO_MAX = 200;
    static final int VERIFY_POR_IP_MAX = 500;
    static final Duration VENTANA = Duration.ofMinutes(5);

    private static final String REDIS_PREFIX = "ratelimit:";

    private static final class Ventana {
        final long inicioMs;
        int cuenta;

        Ventana(long inicioMs) {
            this.inicioMs = inicioMs;
        }
    }

    private final Map<String, Ventana> local = new ConcurrentHashMap<>();
    private final StringRedisTemplate redisTemplate;
    private final Clock clock;

    @Autowired
    public RateLimiterService(@Autowired(required = false) StringRedisTemplate redisTemplate) {
        this(redisTemplate, Clock.systemUTC());
    }

    RateLimiterService(StringRedisTemplate redisTemplate, Clock clock) {
        this.redisTemplate = redisTemplate;
        this.clock = clock;
    }

    public void verificarLogin(String ip, String correo) {
        if (esIpLocal(ip)) return;
        consumir("login:ip:" + ip, LOGIN_POR_IP_MAX, VENTANA);
        consumir("login:ipcorreo:" + ip + ":" + (correo == null ? "" : correo.trim().toLowerCase()),
                LOGIN_POR_IP_CORREO_MAX, VENTANA);
    }

    public void verificar2fa(String ip) {
        if (esIpLocal(ip)) return;
        consumir("2fa:ip:" + ip, VERIFY_POR_IP_MAX, VENTANA);
    }

    public void verificarPasswordReset(String ip, String correo) {
        if (esIpLocal(ip)) return;
        consumir("pwdreset:ip:" + ip, 60, VENTANA);
        if (correo != null && !correo.isBlank()) {
            consumir("pwdreset:correo:" + correo.trim().toLowerCase(), 20, VENTANA);
        }
    }

    public void verificarRegistro(String ip) {
        if (esIpLocal(ip)) return;
        consumir("register:ip:" + ip, 40, VENTANA);
    }

    private boolean esIpLocal(String ip) {
        return ip == null || "127.0.0.1".equals(ip) || "0:0:0:0:0:0:0:1".equals(ip) || "::1".equals(ip) || "localhost".equalsIgnoreCase(ip);
    }

    /** Cuenta una solicitud; lanza 429 si se supera el máximo en la ventana. */
    void consumir(String clave, int max, Duration ventana) {
        try {
            if (redisTemplate != null) {
                String key = REDIS_PREFIX + clave;
                Long n = redisTemplate.opsForValue().increment(key);
                if (n != null) {
                    if (n == 1L) {
                        redisTemplate.expire(key, ventana);
                    }
                    if (n > max) {
                        Long ttl = redisTemplate.getExpire(key);
                        throw new DemasiadasSolicitudesException(ttl != null && ttl > 0 ? ttl : ventana.toSeconds());
                    }
                    return;
                }
            }
        } catch (DemasiadasSolicitudesException e) {
            throw e;
        } catch (Exception e) {
            log.warn("Redis no disponible para rate limit, usando memoria local: {}", e.getClass().getSimpleName());
        }
        consumirLocal(clave, max, ventana);
    }

    private void consumirLocal(String clave, int max, Duration ventana) {
        long ahora = clock.millis();
        long ventanaMs = ventana.toMillis();
        if (local.size() > 10_000) {
            local.values().removeIf(v -> ahora - v.inicioMs >= ventanaMs);
        }
        long[] retry = {0};
        local.compute(clave, (k, v) -> {
            Ventana w = (v == null || ahora - v.inicioMs >= ventanaMs) ? new Ventana(ahora) : v;
            w.cuenta++;
            if (w.cuenta > max) {
                retry[0] = Math.max(1, (w.inicioMs + ventanaMs - ahora + 999) / 1000);
            }
            return w;
        });
        if (retry[0] > 0) {
            throw new DemasiadasSolicitudesException(retry[0]);
        }
    }
}
