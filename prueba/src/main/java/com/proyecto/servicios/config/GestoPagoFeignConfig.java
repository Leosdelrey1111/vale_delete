package com.proyecto.servicios.config;

import com.proyecto.servicios.client.decoder.GestoPagoCustomErrorDecoder;
import feign.Logger;
import feign.Request;
import feign.Retryer;
import feign.codec.ErrorDecoder;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.util.concurrent.TimeUnit;

@Configuration
public class GestoPagoFeignConfig {

    @Value("${feign.client.config.gestoPagoTransactionClient.connectTimeout:5000}")
    private int connectTimeoutMs;

    @Value("${feign.client.config.gestoPagoTransactionClient.readTimeout:10000}")
    private int readTimeoutMs;

    @Bean
    public ErrorDecoder errorDecoder() {
        return new GestoPagoCustomErrorDecoder();
    }

    @Bean
    public Logger.Level feignLoggerLevel() {
        // Nivel NONE para evitar la exposición de headers Authorization Bearer o payloads cifrados en logs
        return Logger.Level.NONE;
    }

    @Bean
    public Retryer feignRetryer() {
        // Evita reintentos automáticos en POST /sendTx.do para prevenir cargos duplicados
        return Retryer.NEVER_RETRY;
    }

    @Bean
    public Request.Options requestOptions() {
        return new Request.Options(
                connectTimeoutMs,
                TimeUnit.MILLISECONDS,
                readTimeoutMs,
                TimeUnit.MILLISECONDS,
                true
        );
    }
}
