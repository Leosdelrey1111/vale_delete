package com.proyecto.servicios.controller;

import com.proyecto.servicios.entity.sf.ClienteEntity;
import com.proyecto.servicios.entity.sf.CuentaEntity;
import com.proyecto.servicios.entity.sf.DomicilioEntity;
import com.proyecto.servicios.entity.sf.PagoServicioEntity;
import com.proyecto.servicios.entity.sf.UsuarioEntity;
import com.proyecto.servicios.model.admin.AdminCrearUsuarioRequest;
import com.proyecto.servicios.model.admin.AdminDashboardDto;
import com.proyecto.servicios.model.admin.AdminRecargaRequest;
import com.proyecto.servicios.model.admin.AdminTransaccionDto;
import com.proyecto.servicios.model.admin.AdminUsuarioDto;
import com.proyecto.servicios.repositorys.sf.ClienteRepository;
import com.proyecto.servicios.repositorys.sf.CuentaRepository;
import com.proyecto.servicios.repositorys.sf.DomicilioRepository;
import com.proyecto.servicios.repositorys.sf.PagoServicioRepository;
import com.proyecto.servicios.repositorys.sf.UsuarioRepository;
import com.proyecto.servicios.service.SessionManagerService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Positive;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.*;
import java.util.concurrent.ThreadLocalRandom;
import java.util.stream.Collectors;

@Slf4j
@Validated
@RestController
@RequestMapping("/admin")
@Tag(name = "Administración", description = "Endpoints de administración de usuarios, altas, bajas, saldos, PINs de seguridad y métricas globales")
public class AdminController {

    private final UsuarioRepository usuarioRepository;
    private final CuentaRepository cuentaRepository;
    private final PagoServicioRepository pagoServicioRepository;
    private final SessionManagerService sessionManagerService;
    private final ClienteRepository clienteRepository;
    private final DomicilioRepository domicilioRepository;
    private final PasswordEncoder passwordEncoder;

    @Autowired
    public AdminController(
            UsuarioRepository usuarioRepository,
            CuentaRepository cuentaRepository,
            PagoServicioRepository pagoServicioRepository,
            SessionManagerService sessionManagerService,
            ClienteRepository clienteRepository,
            DomicilioRepository domicilioRepository,
            PasswordEncoder passwordEncoder) {
        this.usuarioRepository = usuarioRepository;
        this.cuentaRepository = cuentaRepository;
        this.pagoServicioRepository = pagoServicioRepository;
        this.sessionManagerService = sessionManagerService;
        this.clienteRepository = clienteRepository;
        this.domicilioRepository = domicilioRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Operation(summary = "Obtener resumen y métricas de la plataforma")
    @GetMapping("/dashboard")
    public ResponseEntity<AdminDashboardDto> dashboard() {
        long totalUsuarios = usuarioRepository.count();
        List<CuentaEntity> cuentas = cuentaRepository.findAll();
        BigDecimal saldoTotal = cuentas.stream()
                .map(c -> c.getSaldo() != null ? c.getSaldo() : BigDecimal.ZERO)
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        List<PagoServicioEntity> transacciones = pagoServicioRepository.findAll();
        long totalTx = transacciones.size();
        long exitosas = transacciones.stream()
                .filter(t -> "EXITOSA".equalsIgnoreCase(t.getEstatusTransaccion()) || (t.getCodigoRespuesta() != null && t.getCodigoRespuesta() == 0))
                .count();

        AdminDashboardDto dto = AdminDashboardDto.builder()
                .totalUsuarios(totalUsuarios)
                .saldoTotalSistema(saldoTotal)
                .totalTransacciones(totalTx)
                .transaccionesExitosas(exitosas)
                .build();

        return ResponseEntity.ok(dto);
    }

    @Operation(summary = "Obtener todos los usuarios registrados con número de cuenta, saldo actual y PIN de seguridad activo")
    @GetMapping("/usuarios")
    public ResponseEntity<List<AdminUsuarioDto>> listarUsuarios() {
        List<UsuarioEntity> usuarios = usuarioRepository.findAll();
        List<AdminUsuarioDto> dtos = usuarios.stream()
                .map(this::construirDto)
                .collect(Collectors.toList());

        return ResponseEntity.ok(dtos);
    }

    @Operation(summary = "Crear y dar de alta un nuevo usuario/cliente con cuenta bancaria digital y saldo inicial")
    @PostMapping("/usuarios/crear")
    @Transactional
    public ResponseEntity<AdminUsuarioDto> crearUsuario(@Valid @RequestBody AdminCrearUsuarioRequest request) {
        String correoLimpio = request.getCorreo().trim().toLowerCase();
        if (usuarioRepository.existsByCorreo(correoLimpio) || clienteRepository.existsByCorreo(correoLimpio)) {
            throw new com.proyecto.servicios.exception.CorreoDuplicadoException("Ya existe un usuario o cliente registrado con el correo: " + correoLimpio);
        }

        int randomSuffix = ThreadLocalRandom.current().nextInt(10, 99);
        String nombrePart = request.getNombre().trim().toUpperCase().substring(0, Math.min(2, request.getNombre().trim().length()));
        String apePart = request.getApellidoPaterno().trim().toUpperCase().substring(0, Math.min(2, request.getApellidoPaterno().trim().length()));
        String curp = (request.getCurp() != null && request.getCurp().trim().length() == 18)
                ? request.getCurp().trim().toUpperCase()
                : (apePart + nombrePart + "950520HDFRNN" + randomSuffix);

        String rfc = (request.getRfc() != null && (request.getRfc().trim().length() == 12 || request.getRfc().trim().length() == 13))
                ? request.getRfc().trim().toUpperCase()
                : (apePart + nombrePart + "9505208K" + (randomSuffix % 9));

        if (!com.proyecto.servicios.security.SecurityValidationUtils.esCurpValida(curp)) {
            throw new com.proyecto.servicios.exception.ClienteBusinessException("El formato de CURP es inválido");
        }
        if (!com.proyecto.servicios.security.SecurityValidationUtils.esRfcValido(rfc)) {
            throw new com.proyecto.servicios.exception.ClienteBusinessException("El formato de RFC es inválido");
        }
        if (clienteRepository.existsByCurp(curp)) {
            throw new com.proyecto.servicios.exception.CurpDuplicadaException("Ya existe un cliente registrado con la CURP: " + curp);
        }
        if (clienteRepository.existsByRfc(rfc)) {
            throw new com.proyecto.servicios.exception.RfcDuplicadoException("Ya existe un cliente registrado con el RFC: " + rfc);
        }

        // 1. Crear Cliente
        ClienteEntity cliente = ClienteEntity.builder()
                .nombre(request.getNombre().trim())
                .apellidoPaterno(request.getApellidoPaterno().trim())
                .apellidoMaterno(request.getApellidoMaterno() != null ? request.getApellidoMaterno().trim() : "García")
                .fechaNacimiento(LocalDate.of(1995, 5, 20))
                .curp(curp)
                .rfc(rfc)
                .sexo("MASCULINO")
                .nacionalidad("Mexicana")
                .estadoCivil("SOLTERO")
                .correo(correoLimpio)
                .telefonoMovil(request.getTelefono() != null && request.getTelefono().trim().length() == 10
                        ? request.getTelefono().trim()
                        : "55" + ThreadLocalRandom.current().nextInt(10000000, 99999999))
                .ocupacion("Comercio / Servicios")
                .empresa("Hasani Digital")
                .ingresoMensual(new BigDecimal("35000.00"))
                .activo(true)
                .fechaCreacion(LocalDateTime.now())
                .fechaActualizacion(LocalDateTime.now())
                .build();
        ClienteEntity clienteGuardado = clienteRepository.save(cliente);

        // 2. Crear Domicilio
        DomicilioEntity dom = DomicilioEntity.builder()
                .cliente(clienteGuardado)
                .calle("Av. Reforma")
                .numeroExterior("222")
                .colonia("Juárez")
                .municipio("Cuauhtémoc")
                .estado("Ciudad de México")
                .codigoPostal("06600")
                .pais("México")
                .build();
        domicilioRepository.save(dom);
        clienteGuardado.setDomicilio(dom);

        // 3. Crear Cuenta Bancaria
        BigDecimal saldoInicial = (request.getSaldoInicial() != null && request.getSaldoInicial().compareTo(BigDecimal.ZERO) >= 0)
                ? request.getSaldoInicial()
                : new BigDecimal("1000.00");

        String numCuenta;
        do {
            numCuenta = String.format("%010d", ThreadLocalRandom.current().nextLong(1_000_000_000L, 9_999_999_999L));
        } while (cuentaRepository.existsByNumeroCuenta(numCuenta));

        String clabe = "012180" + numCuenta + "01";

        CuentaEntity cuenta = CuentaEntity.builder()
                .cliente(clienteGuardado)
                .numeroCuenta(numCuenta)
                .clabe(clabe)
                .saldo(saldoInicial)
                .estatus("ACTIVA")
                .fechaCreacion(LocalDateTime.now())
                .fechaActualizacion(LocalDateTime.now())
                .build();
        CuentaEntity cuentaGuardada = cuentaRepository.save(cuenta);
        clienteGuardado.getCuentas().add(cuentaGuardada);

        // 4. Crear Usuario
        String passHash = passwordEncoder.encode(request.getPassword().trim());
        String rol = (request.getRol() != null && !request.getRol().isBlank()) ? request.getRol().trim().toUpperCase() : "USER";

        UsuarioEntity usuario = UsuarioEntity.builder()
                .cliente(clienteGuardado)
                .correo(correoLimpio)
                .password(passHash)
                .rol(rol)
                .activo(true)
                .fechaCreacion(LocalDateTime.now())
                .fechaActualizacion(LocalDateTime.now())
                .build();
        UsuarioEntity usuarioGuardado = usuarioRepository.save(usuario);
        clienteGuardado.setUsuario(usuarioGuardado);

        // Generar PIN inicial de seguridad de 4 dígitos
        sessionManagerService.generarPinTransaccional(usuarioGuardado.getId(), usuarioGuardado.getCorreo());

        log.info("Nuevo usuario creado y dado de alta exitosamente por admin: ID={}, Correo={}, Cuenta={}, Saldo={}",
                usuarioGuardado.getId(), correoLimpio, numCuenta, saldoInicial);

        return ResponseEntity.ok(construirDto(usuarioGuardado));
    }

    @Operation(summary = "Dar de baja (desactivar) a un usuario")
    @PostMapping("/usuarios/{id}/baja")
    @Transactional
    public ResponseEntity<AdminUsuarioDto> darDeBajaUsuario(
            @PathVariable("id") @Positive(message = "El id de usuario debe ser positivo") Integer idUsuario) {
        UsuarioEntity usuario = usuarioRepository.findById(idUsuario)
                .orElseThrow(() -> new com.proyecto.servicios.exception.UsuarioNotFoundException("Usuario no encontrado con ID: " + idUsuario));

        usuario.setActivo(false);
        usuarioRepository.save(usuario);

        // Suspender cuentas y cliente asociados
        if (usuario.getCliente() != null) {
            ClienteEntity cliente = usuario.getCliente();
            cliente.setActivo(false);
            clienteRepository.save(cliente);

            List<CuentaEntity> cuentas = cuentaRepository.findByClienteId(cliente.getId());
            for (CuentaEntity c : cuentas) {
                c.setEstatus("INACTIVA");
                cuentaRepository.save(c);
            }
        }

        // Invalidar sesiones activas
        sessionManagerService.cerrarSesion(usuario.getId());

        log.info("Usuario dado de BAJA por administrador: ID={}, Correo={}", usuario.getId(), usuario.getCorreo());
        return ResponseEntity.ok(construirDto(usuario));
    }

    @Operation(summary = "Dar de alta (reactivar) a un usuario previamente dado de baja")
    @PostMapping("/usuarios/{id}/alta")
    @Transactional
    public ResponseEntity<AdminUsuarioDto> darDeAltaUsuario(
            @PathVariable("id") @Positive(message = "El id de usuario debe ser positivo") Integer idUsuario) {
        UsuarioEntity usuario = usuarioRepository.findById(idUsuario)
                .orElseThrow(() -> new com.proyecto.servicios.exception.UsuarioNotFoundException("Usuario no encontrado con ID: " + idUsuario));

        usuario.setActivo(true);
        usuarioRepository.save(usuario);

        // Reactivar cliente y cuentas asociadas
        if (usuario.getCliente() != null) {
            ClienteEntity cliente = usuario.getCliente();
            cliente.setActivo(true);
            clienteRepository.save(cliente);

            List<CuentaEntity> cuentas = cuentaRepository.findByClienteId(cliente.getId());
            for (CuentaEntity c : cuentas) {
                c.setEstatus("ACTIVA");
                cuentaRepository.save(c);
            }
        }

        log.info("Usuario dado de ALTA por administrador: ID={}, Correo={}", usuario.getId(), usuario.getCorreo());
        return ResponseEntity.ok(construirDto(usuario));
    }

    @Operation(summary = "Cambiar estatus de usuario (alta o baja)")
    @PostMapping("/usuarios/{id}/estado")
    @Transactional
    public ResponseEntity<AdminUsuarioDto> cambiarEstadoUsuario(
            @PathVariable("id") Integer idUsuario,
            @RequestParam("activo") Boolean activo) {
        if (Boolean.TRUE.equals(activo)) {
            return darDeAltaUsuario(idUsuario);
        } else {
            return darDeBajaUsuario(idUsuario);
        }
    }

    @Operation(summary = "Recargar saldo a la cuenta bancaria de un usuario")
    @PostMapping("/usuarios/{id}/saldo")
    @Transactional
    public ResponseEntity<AdminUsuarioDto> recargarSaldo(
            @PathVariable("id") @Positive(message = "El id de usuario debe ser positivo") Integer idUsuario,
            @Valid @RequestBody AdminRecargaRequest request) {

        UsuarioEntity usuario = usuarioRepository.findById(idUsuario)
                .orElseThrow(() -> new com.proyecto.servicios.exception.UsuarioNotFoundException("Usuario no encontrado con ID: " + idUsuario));

        if (usuario.getCliente() == null) {
            throw new com.proyecto.servicios.exception.ClienteNotFoundException("El usuario no tiene un cliente vinculado");
        }

        Integer clienteId = usuario.getCliente().getId();
        List<CuentaEntity> cuentas = cuentaRepository.findByClienteId(clienteId);
        CuentaEntity cuentaObjetivo = cuentas.stream()
                .filter(c -> "ACTIVA".equalsIgnoreCase(c.getEstatus()))
                .findFirst()
                .orElseGet(() -> cuentas.isEmpty() ? null : cuentas.get(0));

        if (cuentaObjetivo == null) {
            throw new com.proyecto.servicios.exception.CuentaNotFoundException("No se encontró cuenta bancaria activa para el cliente");
        }

        CuentaEntity cuenta = cuentaRepository.findByNumeroCuentaWithLock(cuentaObjetivo.getNumeroCuenta())
                .orElseThrow(() -> new com.proyecto.servicios.exception.CuentaNotFoundException("No se encontró cuenta bancaria: " + cuentaObjetivo.getNumeroCuenta()));

        BigDecimal saldoActual = cuenta.getSaldo() != null ? cuenta.getSaldo() : BigDecimal.ZERO;
        BigDecimal nuevoSaldo = saldoActual.add(request.getMonto());
        cuenta.setSaldo(nuevoSaldo);
        cuentaRepository.save(cuenta);

        log.info("Saldo recargado exitosamente por administrador. Usuario ID: {}, Monto: +${}, Nuevo Saldo: ${}",
                idUsuario, request.getMonto(), nuevoSaldo);

        return ResponseEntity.ok(construirDto(usuario));
    }

    @Operation(summary = "Regenerar PIN de seguridad transaccional para un usuario")
    @PostMapping("/usuarios/{id}/regenerar-pin")
    public ResponseEntity<Map<String, Object>> regenerarPin(
            @PathVariable("id") @Positive(message = "El id de usuario debe ser positivo") Integer idUsuario) {
        UsuarioEntity usuario = usuarioRepository.findById(idUsuario)
                .orElseThrow(() -> new com.proyecto.servicios.exception.UsuarioNotFoundException("Usuario no encontrado con ID: " + idUsuario));

        String nuevoPin = sessionManagerService.generarPinTransaccional(usuario.getId(), usuario.getCorreo());
        log.info("PIN de seguridad regenerado por administrador para usuario {}", usuario.getCorreo());

        Map<String, Object> resp = new HashMap<>();
        resp.put("usuarioId", usuario.getId());
        resp.put("correo", usuario.getCorreo());
        resp.put("pinSeguridad", nuevoPin);
        resp.put("mensaje", "PIN de seguridad transaccional regenerado exitosamente");

        return ResponseEntity.ok(resp);
    }

    @Operation(summary = "Obtener historial completo de transacciones realizadas en la plataforma")
    @GetMapping("/transacciones")
    public ResponseEntity<List<AdminTransaccionDto>> listarTransacciones() {
        List<PagoServicioEntity> txs = pagoServicioRepository.findAll();
        txs.sort(Comparator.comparing(PagoServicioEntity::getFechaCreacion, Comparator.nullsLast(Comparator.reverseOrder())));

        List<AdminTransaccionDto> dtos = txs.stream().map(t -> AdminTransaccionDto.builder()
                .id(t.getId())
                .folio(t.getFolioAutorizacion() != null ? t.getFolioAutorizacion() : ("TX-" + t.getId()))
                .fechaCreacion(t.getFechaCreacion())
                .clienteId(t.getClienteId())
                .numeroCuenta(t.getNumeroCuenta())
                .idProducto(t.getIdProducto())
                .telefonoReferencia(t.getTelefonoReferencia())
                .precio(t.getPrecio())
                .comision(BigDecimal.ZERO)
                .estatus(t.getEstatusTransaccion())
                .autorizacion(t.getFolioAutorizacion())
                .mensaje(t.getMensajeRespuesta())
                .build()
        ).toList();

        return ResponseEntity.ok(dtos);
    }

    private AdminUsuarioDto construirDto(UsuarioEntity u) {
        Integer clienteId = u.getCliente() != null ? u.getCliente().getId() : null;
        String nombreCliente = u.getCliente() != null
                ? (u.getCliente().getNombre() + " " + u.getCliente().getApellidoPaterno()).trim()
                : "Sin cliente";

        String numCuenta = null;
        BigDecimal saldo = BigDecimal.ZERO;
        if (clienteId != null) {
            var cuentas = cuentaRepository.findByClienteId(clienteId);
            var cuentaActiva = cuentas.stream()
                    .filter(c -> "ACTIVA".equalsIgnoreCase(c.getEstatus()))
                    .findFirst();
            if (cuentaActiva.isPresent()) {
                numCuenta = cuentaActiva.get().getNumeroCuenta();
                saldo = cuentaActiva.get().getSaldo();
            } else if (!cuentas.isEmpty()) {
                numCuenta = cuentas.get(0).getNumeroCuenta();
                saldo = cuentas.get(0).getSaldo();
            }
        }

        String pin = sessionManagerService.obtenerPinTransaccional(u.getId(), u.getCorreo());
        if (pin == null) {
            pin = sessionManagerService.generarPinTransaccional(u.getId(), u.getCorreo());
        }

        return AdminUsuarioDto.builder()
                .id(u.getId())
                .correo(u.getCorreo())
                .clienteId(clienteId)
                .nombreCliente(nombreCliente)
                .numCuenta(numCuenta)
                .saldo(saldo)
                .rol(u.getRol() != null ? u.getRol() : "USER")
                .activo(u.getActivo())
                .pinSeguridad(pin)
                .build();
    }
}
