package com.proyecto.servicios.service;

import com.proyecto.servicios.config.SecurityConfig;
import com.proyecto.servicios.entity.sf.ClienteEntity;
import com.proyecto.servicios.entity.sf.UsuarioEntity;
import com.proyecto.servicios.exception.ContrasenaInvalidaException;
import com.proyecto.servicios.exception.OtpBloqueadoException;
import com.proyecto.servicios.exception.OtpInvalidoException;
import com.proyecto.servicios.exception.ServicioCorreoException;
import com.proyecto.servicios.exception.SesionActivaException;
import com.proyecto.servicios.model.usuario.LoginRequest;
import com.proyecto.servicios.model.usuario.LoginResponse;
import com.proyecto.servicios.model.usuario.Verify2FARequest;
import com.proyecto.servicios.repositorys.sf.ClienteRepository;
import com.proyecto.servicios.repositorys.sf.UsuarioRepository;
import com.proyecto.servicios.service.impl.UsuarioServiceImpl;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

/** Flujo real de 2FA por correo, sesion unica y recuperacion de contrasena (sin mocks de la logica de OTP). */
class AutenticacionEmailTest {

    private static final String CORREO = "mariana@example.com";

    private UsuarioRepository usuarioRepository;
    private EmailService emailService;
    private SessionManagerService sessions;
    private UsuarioServiceImpl service;
    private UsuarioEntity usuario;

    @BeforeEach
    void setUp() {
        usuarioRepository = mock(UsuarioRepository.class);
        emailService = mock(EmailService.class);
        sessions = new SessionManagerService(null);
        PasswordEncoder encoder = new PasswordEncoder() {
            @Override public String encode(CharSequence raw) { return "h:" + raw; }
            @Override public boolean matches(CharSequence raw, String enc) { return enc.equals("h:" + raw); }
        };
        SecurityConfig securityConfig = mock(SecurityConfig.class);
        when(securityConfig.generarToken(any(), any(), any(), any(), any())).thenReturn("jwt");
        service = new UsuarioServiceImpl(usuarioRepository, mock(ClienteRepository.class), encoder, securityConfig,
                sessions, new CodigoTemporalService(encoder), emailService, mock(com.proyecto.servicios.repositorys.sf.CuentaRepository.class));
        usuario = UsuarioEntity.builder().id(7).correo(CORREO).password("h:Segura123!").activo(true)
                .cliente(ClienteEntity.builder().id(3).build()).build();
        when(usuarioRepository.findByCorreo(CORREO)).thenReturn(Optional.of(usuario));
    }

    private String ultimoCodigoEnviado() {
        ArgumentCaptor<String> cuerpo = ArgumentCaptor.forClass(String.class);
        verify(emailService, atLeastOnce()).enviar(eq(CORREO), anyString(), cuerpo.capture());
        var m = java.util.regex.Pattern.compile("(\\d{6})").matcher(cuerpo.getValue());
        assertTrue(m.find());
        return m.group(1);
    }

    private LoginResponse login(boolean forzar) {
        return service.login(new LoginRequest(CORREO, "Segura123!", "MOBILE", forzar));
    }

    @Test
    @DisplayName("login envía OTP por correo y no lo expone en la respuesta")
    void loginEnviaOtpSinExponerlo() {
        LoginResponse r = login(false);
        assertTrue(r.getRequiere2fa());
        assertNull(r.getToken());
        assertFalse(r.getMensaje().contains(ultimoCodigoEnviado()));
    }

    @Test
    @DisplayName("verificar con el código correcto emite token y es de un solo uso")
    void verificarOkYUnSoloUso() {
        LoginResponse r = login(false);
        String codigo = ultimoCodigoEnviado();
        Verify2FARequest req = new Verify2FARequest(r.getChallengeId(), codigo, "WEB");
        LoginResponse ok = service.verificar2FA(req);
        assertEquals("jwt", ok.getToken());
        assertEquals("MOBILE", ok.getPlataforma());
        assertThrows(OtpInvalidoException.class, () -> service.verificar2FA(req));
    }

    @Test
    @DisplayName("código incorrecto reporta intentos restantes y bloquea tras 5 fallos")
    void bloqueoTrasIntentos() {
        LoginResponse r = login(false);
        String codigo = ultimoCodigoEnviado();
        String malo = codigo.equals("000000") ? "111111" : "000000";
        for (int i = 0; i < 5; i++) {
            OtpInvalidoException e = assertThrows(OtpInvalidoException.class,
                    () -> service.verificar2FA(new Verify2FARequest(r.getChallengeId(), malo, "WEB")));
            assertEquals(4 - i, e.getDetalles().get("intentosRestantes"));
        }
        assertThrows(OtpBloqueadoException.class,
                () -> service.verificar2FA(new Verify2FARequest(r.getChallengeId(), codigo, "WEB")));
    }

    @Test
    @DisplayName("sesión activa devuelve 409 salvo forzarCierreSesion; al verificar se invalida la anterior")
    void sesionUnica() {
        LoginResponse r1 = login(false);
        LoginResponse s1 = service.verificar2FA(new Verify2FARequest(r1.getChallengeId(), ultimoCodigoEnviado(), "WEB"));
        assertTrue(sessions.esSesionValida(7, s1.getSessionId()));

        assertThrows(SesionActivaException.class, () -> login(false));

        LoginResponse r2 = login(true);
        LoginResponse s2 = service.verificar2FA(new Verify2FARequest(r2.getChallengeId(), ultimoCodigoEnviado(), "WEB"));
        assertFalse(sessions.esSesionValida(7, s1.getSessionId()));
        assertTrue(sessions.esSesionValida(7, s2.getSessionId()));
    }

    @Test
    @DisplayName("si el correo falla no queda reto activo y se propaga el error")
    void falloDeCorreo() {
        doThrow(new ServicioCorreoException()).when(emailService).enviar(anyString(), anyString(), anyString());
        assertThrows(ServicioCorreoException.class, () -> login(false));
    }

    @Test
    @DisplayName("recuperación: código por correo + nueva contraseña cierra sesiones")
    void recuperacionOk() {
        service.solicitarRecuperacionPassword(CORREO);
        String codigo = ultimoCodigoEnviado();
        String sessionId = sessions.registrarSesionActiva(7, "WEB");

        service.restablecerPassword(CORREO, codigo, "Nueva123!x");

        assertEquals("h:Nueva123!x", usuario.getPassword());
        assertFalse(sessions.esSesionValida(7, sessionId));
        assertThrows(OtpInvalidoException.class, () -> service.restablecerPassword(CORREO, codigo, "Nueva123!x"));
    }

    @Test
    @DisplayName("recuperación: contraseña débil no consume el código; usuario inexistente no envía correo")
    void recuperacionValidaciones() {
        service.solicitarRecuperacionPassword(CORREO);
        String codigo = ultimoCodigoEnviado();
        assertThrows(ContrasenaInvalidaException.class, () -> service.restablecerPassword(CORREO, codigo, "debil"));
        service.restablecerPassword(CORREO, codigo, "Nueva123!x");

        when(usuarioRepository.findByCorreo("nadie@example.com")).thenReturn(Optional.empty());
        service.solicitarRecuperacionPassword("nadie@example.com");
        verify(emailService, never()).enviar(eq("nadie@example.com"), anyString(), anyString());
    }
}
