package com.proyecto.servicios.service;

import com.proyecto.servicios.model.PageResponse;
import com.proyecto.servicios.model.usuario.LoginRequest;
import com.proyecto.servicios.model.usuario.LoginResponse;
import com.proyecto.servicios.model.usuario.UsuarioCreacionRequest;
import com.proyecto.servicios.model.usuario.UsuarioResponse;

import java.util.List;

public interface UsuarioService {

    LoginResponse login(LoginRequest request);

    LoginResponse verificar2FA(com.proyecto.servicios.model.usuario.Verify2FARequest request);

    void solicitarRecuperacionPassword(String correo);

    void restablecerPassword(String correo, String codigo, String nuevaPassword);

    boolean verificarSesionActiva(String token);

    void cerrarSesion(String token);

    UsuarioResponse agregarUsuario(UsuarioCreacionRequest request);

    PageResponse<UsuarioResponse> consultarUsuariosConFiltroPaginados(String correo, Boolean activo, int page, int size);

    List<UsuarioResponse> consultarUsuariosConFiltro(String correo, Boolean activo);
}
