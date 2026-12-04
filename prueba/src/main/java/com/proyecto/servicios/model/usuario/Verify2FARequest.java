package com.proyecto.servicios.model.usuario;

import com.fasterxml.jackson.annotation.JsonAlias;
import com.fasterxml.jackson.annotation.JsonProperty;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Schema(description = "Solicitud de verificación del segundo factor de autenticación (2FA)")
public class Verify2FARequest implements Serializable {

    private static final long serialVersionUID = 1L;

    @NotBlank(message = "El challengeId es obligatorio")
    @Size(max = 128, message = "El challengeId excede la longitud permitida")
    @Schema(description = "Identificador del reto 2FA obtenido en /auth/login")
    private String challengeId;

    @NotBlank(message = "El código 2FA es obligatorio")
    @Pattern(regexp = "^(\\d{6}|[A-Za-z0-9]{4}-[A-Za-z0-9]{4})$", message = "El código 2FA debe ser de 6 dígitos o código de respaldo XXXX-XXXX")
    @JsonProperty("codigoOtp")
    @JsonAlias({"codigo", "codigoOtp", "otp"})
    @Schema(description = "Código OTP de 6 dígitos", example = "123456")
    private String codigoOtp;

    @Pattern(regexp = "^(?i)(WEB|MOBILE)$", message = "La plataforma debe ser WEB o MOBILE")
    @Schema(description = "Plataforma desde donde se inicia sesión: WEB o MOBILE", example = "WEB")
    @Builder.Default
    private String plataforma = "WEB";
}
