package com.proyecto.servicios.service.impl;

import com.auth0.jwt.interfaces.DecodedJWT;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.proyecto.servicios.client.GestoPagoTransactionClient;
import com.proyecto.servicios.config.SecurityConfig;
import com.proyecto.servicios.entity.gestopago.GestoPagoProductoEntity;
import com.proyecto.servicios.entity.gestopago.GestoPagoToken;
import com.proyecto.servicios.entity.sf.ClienteEntity;
import com.proyecto.servicios.entity.sf.CuentaEntity;
import com.proyecto.servicios.entity.sf.PagoServicioEntity;
import com.proyecto.servicios.entity.sf.UsuarioEntity;
import com.proyecto.servicios.exception.*;
import com.proyecto.servicios.model.pago.*;
import com.proyecto.servicios.model.gestopago.GestoPagoProductListResponse;
import com.proyecto.servicios.model.gestopago.GestoPagoProductResponse;
import com.proyecto.servicios.repositorys.gestopago.GestoPagoProductoRepository;
import com.proyecto.servicios.service.ProductoService;
import com.proyecto.servicios.repositorys.sf.CuentaRepository;
import com.proyecto.servicios.repositorys.sf.PagoServicioRepository;
import com.proyecto.servicios.security.SecurityValidationUtils;
import com.proyecto.servicios.service.GestoPagoTokenService;
import com.proyecto.servicios.service.PagoServicioService;
import com.proyecto.servicios.util.AesEncryptionService;
import feign.FeignException;
import feign.RetryableException;
import lombok.extern.slf4j.Slf4j;
import org.apache.commons.lang3.StringUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Objects;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Supplier;

@Service
@Slf4j
public class PagoServicioServiceImpl implements PagoServicioService {

    private static final String ESTATUS_EN_PROCESO = "EN_PROCESO";
    private static final String ESTATUS_PENDIENTE = "PENDIENTE_CONCILIACION";
    private static final String ESTATUS_EXITOSA = "EXITOSA";
    private static final String ESTATUS_REVERSADA = "REVERSADA";
    private static final List<String> ESTATUS_ACTIVOS = List.of(ESTATUS_EN_PROCESO, ESTATUS_PENDIENTE, ESTATUS_EXITOSA);
    private static final String DEFAULT_DEVICE_FALLBACK = "DEV_TEST_001";

    private final CuentaRepository cuentaRepository;
    private final GestoPagoTokenService gestoPagoTokenService;
    private final GestoPagoTransactionClient transactionClient;
    private final AesEncryptionService aesEncryptionService;
    private final PasswordEncoder passwordEncoder;
    private final ObjectMapper objectMapper;
    private final PagoServicioRepository pagoServicioRepository;
    private final GestoPagoProductoRepository gestoPagoProductoRepository;

    @Autowired(required = false)
    private ProductoService productoService;
    private final SecurityConfig securityConfig;
    private final TransactionTemplate transactionTemplate;
    private final com.proyecto.servicios.service.SessionManagerService sessionManagerService;

    @Autowired(required = false)
    private com.proyecto.servicios.service.EmailService emailService;

    @Autowired(required = false)
    private com.proyecto.servicios.repositorys.sf.ClienteRepository clienteRepository;

    @Value("${gestopago.auth.codigo-dispositivo:DEV_TEST_001}")
    private String defaultCodigoDispositivo;

    @Value("${gestopago.transaction.token:}")
    private String configuredBearerToken;

    @Value("${gestopago.contingencia.enabled:true}")
    private boolean contingenciaHabilitada;

    @Autowired
    public PagoServicioServiceImpl(
            CuentaRepository cuentaRepository,
            GestoPagoTokenService gestoPagoTokenService,
            GestoPagoTransactionClient transactionClient,
            AesEncryptionService aesEncryptionService,
            PasswordEncoder passwordEncoder,
            ObjectMapper objectMapper,
            PagoServicioRepository pagoServicioRepository,
            GestoPagoProductoRepository gestoPagoProductoRepository,
            SecurityConfig securityConfig,
            @Autowired(required = false) PlatformTransactionManager transactionManager,
            @Autowired(required = false) com.proyecto.servicios.service.SessionManagerService sessionManagerService) {
        this.cuentaRepository = cuentaRepository;
        this.gestoPagoTokenService = gestoPagoTokenService;
        this.transactionClient = transactionClient;
        this.aesEncryptionService = aesEncryptionService;
        this.passwordEncoder = passwordEncoder;
        this.objectMapper = objectMapper;
        this.pagoServicioRepository = pagoServicioRepository;
        this.gestoPagoProductoRepository = gestoPagoProductoRepository;
        this.securityConfig = securityConfig;
        this.transactionTemplate = transactionManager != null ? crearTxTemplate(transactionManager) : null;
        this.sessionManagerService = sessionManagerService;
    }

    @Override
    public PagoServicioResponse procesarPagoServicio(PagoServicioRequest request) {
        return procesarPagoServicio(request, null, null);
    }

    @Override
    public PagoServicioResponse procesarPagoServicio(PagoServicioRequest req, String authHeader, String headerIdempKey) {
        if (req != null) {
            if (req.getClienteId() == null && StringUtils.isNotBlank(authHeader)) {
                try {
                    var jwt = securityConfig.validarYDecodificarToken(limpiarBearer(authHeader));
                    Integer cId = jwt.getClaim("clienteId").asInt();
                    if (cId != null) req.setClienteId(cId);
                } catch (Exception e) {
                    log.warn("No se pudo extraer clienteId del token Bearer: {}", e.getMessage());
                }
            }
            if (StringUtils.isBlank(req.getNumCuenta()) && req.getClienteId() != null) {
                cuentaRepository.findByClienteId(req.getClienteId()).stream()
                        .filter(c -> "ACTIVA".equalsIgnoreCase(c.getEstatus()))
                        .findFirst()
                        .ifPresent(c -> req.setNumCuenta(c.getNumeroCuenta()));
            }
            if (StringUtils.isBlank(req.getNumCuenta())) {
                throw new CuentaNotFoundException("El número de cuenta es obligatorio o no se encontró una cuenta activa asociada");
            }
            if (req.getClienteId() == null || req.getClienteId() <= 0) {
                cuentaRepository.findByNumeroCuenta(req.getNumCuenta().trim())
                        .ifPresent(c -> req.setClienteId(c.getCliente().getId()));
            }
            if (req.getIdProducto() != null) {
                buscarProductoEnCatalogo(req.getIdProducto())
                        .ifPresent(p -> {
                            if (p.getIdServicio() != null) {
                                req.setIdServicio(p.getIdServicio());
                            }
                        });
            }
            if (req.getDistribuidor() == null || req.getDistribuidor() <= 0) {
                req.setDistribuidor(1001);
            }
        }
        validarEntradaYCatalogo(req);

        String idempKey = StringUtils.defaultIfBlank(headerIdempKey, req.getIdempotencyKey());
        PagoServicioResponse respuestaPrevia = buscarRespuestaIdempotente(req, idempKey);
        if (respuestaPrevia != null) {
            return respuestaPrevia;
        }

        String dispositivo = StringUtils.defaultIfBlank(defaultCodigoDispositivo, DEFAULT_DEVICE_FALLBACK);
        String rawToken = resolverBearerToken(req.getDistribuidor(), dispositivo);
        String firmaAes = cifrarPayload(req);

        // Fase 1: Bloqueo pesimista, validación de identidad/saldo/idempotencia y débito preventivo
        PagoServicioEntity tx = enTransaccion(() -> reservarFondos(req, authHeader, StringUtils.trimToNull(idempKey), firmaAes));

        // Fase 2: Envío a GestoPago POST /sistema/service/sendTx.do
        GestoPagoTxRequest txReq = GestoPagoTxRequest.builder()
                .payloadFirmado(firmaAes)
                .token(limpiarBearer(rawToken))
                .idDistribuidor(req.getDistribuidor())
                .codigoDispositivo(dispositivo)
                .bandera(StringUtils.defaultIfBlank(req.getBandera(), "0"))
                .build();

        GestoPagoTxResponse res;
        try {
            res = transactionClient.sendTx("Bearer " + limpiarBearer(rawToken), txReq);
        } catch (Exception ex) {
            int codRechazo = (ex instanceof GestoPagoIntegrationException g && g.getCodigo() != null && g.getCodigo() < 0)
                    ? g.getCodigo()
                    : -1;
            String msgRechazo = "Transacción rechazada por GestoPago (Código " + codRechazo + ")";
            log.warn("GestoPago no disponible o rechazó la operación (tx={}, codigo={}): {}",
                    tx.getId(), codRechazo, ex.getMessage());
            revertirSaldo(tx.getId(), codRechazo, msgRechazo);
            PagoServicioEntity rechazada = obtenerTransaccion(tx.getId());
            PagoServicioResponse respuestaRechazo = mapearRespuesta(rechazada, false);
            notificarTicketPorCorreo(rechazada, req.getNumCuenta(), authHeader, respuestaRechazo.getTicket(), false);
            return respuestaRechazo;
        }

        final GestoPagoTxResponse finalRes = res;
        final PagoServicioEntity finalTx = tx;

        // Fase 3: Confirmación o compensación por rechazo explícito del proveedor
        if (finalRes != null && Integer.valueOf(0).equals(finalRes.getCodigo())) {
            PagoServicioEntity confirmada = enTransaccion(() -> actualizarEstado(
                    finalTx.getId(), ESTATUS_EXITOSA, 0,
                    StringUtils.defaultIfBlank(finalRes.getMensaje(), "Pago procesado exitosamente"),
                    StringUtils.firstNonBlank(finalRes.getFolio(), finalRes.getAutorizacion(), finalTx.getFolioAutorizacion())));

            PagoServicioResponse respuestaOk = mapearRespuesta(confirmada, true);
            notificarTicketPorCorreo(confirmada, req.getNumCuenta(), authHeader, respuestaOk.getTicket(), true);
            return respuestaOk;
        }

        if (finalRes == null || finalRes.getCodigo() == null) {
            int codRechazo = -1;
            String msgRechazo = "Transacción rechazada por GestoPago (Código -1)";
            revertirSaldo(finalTx.getId(), codRechazo, msgRechazo);
            PagoServicioEntity rechazada = obtenerTransaccion(finalTx.getId());
            PagoServicioResponse respuestaRechazo = mapearRespuesta(rechazada, false);
            notificarTicketPorCorreo(rechazada, req.getNumCuenta(), authHeader, respuestaRechazo.getTicket(), false);
            return respuestaRechazo;
        }

        int cod = finalRes.getCodigo();
        String msg = StringUtils.defaultIfBlank(finalRes.getMensaje(), "Transacción rechazada por el proveedor GestoPago");
        revertirSaldo(finalTx.getId(), cod, msg);
        PagoServicioEntity rechazada = obtenerTransaccion(finalTx.getId());
        log.warn("Pago rechazado por proveedor (código={}, folio={}): {}", cod, rechazada.getFolioAutorizacion(), msg);
        PagoServicioResponse respuestaRechazo = mapearRespuesta(rechazada, false);
        notificarTicketPorCorreo(rechazada, req.getNumCuenta(), authHeader, respuestaRechazo.getTicket(), false);
        return respuestaRechazo;
    }

    private void notificarTicketPorCorreo(
            PagoServicioEntity tx,
            String numCuentaReq,
            String authHeader,
            com.proyecto.servicios.model.pago.TicketResponse ticket,
            boolean esExitoso) {
        if (emailService == null) {
            return;
        }
        try {
            String correoDestino = null;
            String titular = "Cliente Hasani";

            String numCuenta = StringUtils.firstNonBlank(tx.getNumeroCuenta(), numCuentaReq);
            if (StringUtils.isNotBlank(numCuenta)) {
                var optCuenta = cuentaRepository.findByNumeroCuenta(numCuenta.trim());
                if (optCuenta.isPresent() && optCuenta.get().getCliente() != null) {
                    ClienteEntity cli = optCuenta.get().getCliente();
                    if (StringUtils.isNotBlank(cli.getCorreo())) {
                        correoDestino = cli.getCorreo().trim();
                    }
                    String nombreCompleto = java.util.stream.Stream.of(
                            cli.getNombre(), cli.getSegundoNombre(), cli.getApellidoPaterno(), cli.getApellidoMaterno()
                    ).filter(StringUtils::isNotBlank).collect(java.util.stream.Collectors.joining(" "));
                    if (StringUtils.isNotBlank(nombreCompleto)) {
                        titular = nombreCompleto;
                    }
                    if (StringUtils.isBlank(correoDestino) && cli.getUsuario() != null && StringUtils.isNotBlank(cli.getUsuario().getCorreo())) {
                        correoDestino = cli.getUsuario().getCorreo().trim();
                    }
                }
            }

            if (StringUtils.isBlank(correoDestino) && StringUtils.isNotBlank(authHeader)) {
                try {
                    var jwt = securityConfig.validarYDecodificarToken(limpiarBearer(authHeader));
                    if (StringUtils.isNotBlank(jwt.getSubject()) && jwt.getSubject().contains("@")) {
                        correoDestino = jwt.getSubject().trim();
                    }
                } catch (Exception e) {
                    log.debug("No se pudo extraer correo del JWT para ticket: {}", e.getMessage());
                }
            }

            if (StringUtils.isBlank(correoDestino)) {
                log.info("Omitiendo envío de ticket por correo para tx={}: sin destinatario", tx.getId());
                return;
            }

            if (ticket != null) {
                emailService.enviarTicketComprobante(correoDestino, titular, ticket);
            } else if (esExitoso) {
                emailService.enviarComprobanteCompra(
                        correoDestino,
                        titular,
                        "Servicio Digital",
                        tx.getPrecio(),
                        tx.getTelefonoReferencia(),
                        tx.getFolioAutorizacion(),
                        tx.getNumeroCuenta(),
                        tx.getSaldoPosterior()
                );
            }
            log.info("Ticket {} enviado por correo a {} para folio {}",
                    esExitoso ? "APROBADO" : "RECHAZADO", correoDestino, tx.getFolioAutorizacion());
        } catch (Exception e) {
            log.warn("No se pudo enviar ticket por correo para tx={}: {}", tx.getId(), e.getMessage());
        }
    }

    private PagoServicioResponse buscarRespuestaIdempotente(PagoServicioRequest req, String idempKey) {
        if (StringUtils.isBlank(idempKey)) {
            return null;
        }
        Optional<PagoServicioEntity> txExistente = pagoServicioRepository.findByIdempotencyKey(idempKey.trim());
        if (txExistente.isEmpty()) {
            return null;
        }
        PagoServicioEntity previa = txExistente.get();
        String refReq = StringUtils.trimToEmpty(req.getTelefonoReferencia());
        String refPrevia = StringUtils.trimToEmpty(previa.getTelefonoReferencia());
        boolean coincideParametros = Objects.equals(previa.getNumeroCuenta(), req.getNumCuenta())
                && Objects.equals(previa.getIdServicio(), req.getIdServicio())
                && Objects.equals(previa.getIdProducto(), req.getIdProducto())
                && Objects.equals(refPrevia, refReq)
                && previa.getPrecio() != null && req.getPrecio() != null
                && previa.getPrecio().compareTo(req.getPrecio()) == 0;
        if (coincideParametros) {
            return mapearRespuesta(previa, ESTATUS_EXITOSA.equalsIgnoreCase(previa.getEstatusTransaccion()));
        }
        throw new TransaccionDuplicadaException("Clave de idempotencia ya utilizada con parámetros diferentes");
    }

    @Override
    @Transactional
    public PagoServicioResponse conciliarTransaccion(Integer idTransaccion, ConciliacionRequest req) {
        if (idTransaccion == null || req == null || req.getConfirmadaPorProveedor() == null) {
            throw new IllegalArgumentException("Datos de conciliación incompletos");
        }
        PagoServicioEntity tx = pagoServicioRepository.findByIdWithLock(idTransaccion)
                .orElseThrow(() -> new ClienteBusinessException("Transacción no encontrada: " + idTransaccion));

        if (!ESTATUS_PENDIENTE.equalsIgnoreCase(tx.getEstatusTransaccion())
                && !ESTATUS_EN_PROCESO.equalsIgnoreCase(tx.getEstatusTransaccion())) {
            throw new ClienteBusinessException("La transacción no requiere conciliación (estado: " + tx.getEstatusTransaccion() + ")");
        }

        if (Boolean.TRUE.equals(req.getConfirmadaPorProveedor())) {
            PagoServicioEntity ok = actualizarEstado(idTransaccion, ESTATUS_EXITOSA, 0,
                    StringUtils.defaultIfBlank(req.getMotivo(), "Confirmada por conciliación"),
                    StringUtils.defaultIfBlank(req.getFolioProveedor(), tx.getFolioAutorizacion()));
            return mapearRespuesta(ok, true);
        }

        revertirSaldo(idTransaccion, 99, StringUtils.defaultIfBlank(req.getMotivo(), "Saldo reintegrado por conciliación"));
        return mapearRespuesta(obtenerTransaccion(idTransaccion), false);
    }

    @Override
    @Transactional(readOnly = true)
    public PagoServicioResponse consultarEstadoTransaccion(Integer idTransaccion) {
        PagoServicioEntity tx = obtenerTransaccion(idTransaccion);
        return mapearRespuesta(tx, ESTATUS_EXITOSA.equalsIgnoreCase(tx.getEstatusTransaccion()));
    }

    @Override
    @Transactional(readOnly = true)
    public List<PagoServicioResponse> consultarHistorial(String numeroCuenta) {
        if (StringUtils.isBlank(numeroCuenta)) {
            return List.of();
        }
        return pagoServicioRepository.findByNumeroCuenta(numeroCuenta.trim())
                .stream()
                .sorted((a, b) -> b.getId().compareTo(a.getId()))
                .map(tx -> mapearRespuesta(tx, ESTATUS_EXITOSA.equalsIgnoreCase(tx.getEstatusTransaccion())))
                .toList();
    }

    @Override
    @Transactional
    public PagoServicioResponse realizarDeposito(String numeroCuenta, BigDecimal monto, String concepto) {
        if (StringUtils.isBlank(numeroCuenta) || !numeroCuenta.trim().matches("^\\d{10}$")) {
            throw new IllegalArgumentException("El número de cuenta es obligatorio y debe tener 10 dígitos");
        }
        if (monto == null || monto.compareTo(new BigDecimal("0.01")) < 0
                || monto.scale() > 2 || monto.compareTo(new BigDecimal("1000000.00")) > 0) {
            throw new MontoInvalidoException("El monto de depósito debe estar entre $0.01 y $1,000,000.00 con máximo 2 decimales");
        }
        BigDecimal montoAbonar = monto;
        CuentaEntity cuenta = obtenerCuentaBloqueada(numeroCuenta.trim());

        BigDecimal saldoAnterior = cuenta.getSaldo() != null ? cuenta.getSaldo() : BigDecimal.ZERO;
        BigDecimal saldoPosterior = saldoAnterior.add(montoAbonar);
        cuenta.setSaldo(saldoPosterior);
        cuentaRepository.save(cuenta);

        String desc = StringUtils.isNotBlank(concepto) ? concepto.trim() : "Depósito automático SPEI - Abono Diario Hasani";
        String folio = "SPEI-" + UUID.randomUUID().toString().replace("-", "").substring(0, 10).toUpperCase();

        PagoServicioEntity abono = PagoServicioEntity.builder()
                .idempotencyKey(UUID.randomUUID().toString())
                .numeroCuenta(cuenta.getNumeroCuenta())
                .clienteId(cuenta.getCliente() != null ? cuenta.getCliente().getId() : null)
                .idServicio(999)
                .idProducto(999)
                .precio(montoAbonar)
                .telefonoReferencia("SPEI-" + cuenta.getNumeroCuenta().substring(Math.max(0, cuenta.getNumeroCuenta().length() - 4)))
                .distribuidor(1001)
                .bandera("0")
                .estatusTransaccion(ESTATUS_EXITOSA)
                .codigoRespuesta(0)
                .mensajeRespuesta(desc)
                .folioAutorizacion(folio)
                .saldoAnterior(saldoAnterior)
                .saldoPosterior(saldoPosterior)
                .build();

        PagoServicioEntity guardado = pagoServicioRepository.save(abono);
        log.info("Depósito aplicado exitosamente a cuenta {}: +${}, Nuevo saldo: ${}, Folio: {}",
                numeroCuenta, montoAbonar, saldoPosterior, folio);

        if (emailService != null) {
            try {
                String correo = null;
                String titular = "Cliente Hasani";
                if (cuenta.getCliente() != null) {
                    ClienteEntity cli = cuenta.getCliente();
                    if (StringUtils.isNotBlank(cli.getCorreo())) {
                        correo = cli.getCorreo().trim();
                    }
                    String nombreCompleto = java.util.stream.Stream.of(
                            cli.getNombre(), cli.getSegundoNombre(), cli.getApellidoPaterno(), cli.getApellidoMaterno()
                    ).filter(StringUtils::isNotBlank).collect(java.util.stream.Collectors.joining(" "));
                    if (StringUtils.isNotBlank(nombreCompleto)) {
                        titular = nombreCompleto;
                    }
                    if (StringUtils.isBlank(correo) && cli.getUsuario() != null && StringUtils.isNotBlank(cli.getUsuario().getCorreo())) {
                        correo = cli.getUsuario().getCorreo().trim();
                    }
                }
                if (StringUtils.isBlank(correo)) {
                    correo = "calvillovaleria15@gmail.com";
                }
                emailService.enviarComprobanteCompra(
                        correo,
                        titular,
                        "Depósito SPEI - Abono Diario Hasani",
                        montoAbonar,
                        "CLABE " + (cuenta.getClabe() != null ? cuenta.getClabe() : "012180007587579801"),
                        folio,
                        cuenta.getNumeroCuenta(),
                        saldoPosterior
                );
                log.info("Comprobante de depósito enviado al correo de la cuenta: {} ({}) para folio {}",
                        correo, titular, folio);
            } catch (Exception e) {
                log.warn("No se pudo enviar comprobante de depósito por correo: {}", e.getMessage());
            }
        }
        return mapearRespuesta(guardado, true);
    }

    private void validarEntradaYCatalogo(PagoServicioRequest req) {
        if (req == null || StringUtils.isBlank(req.getNumCuenta()) || !req.getNumCuenta().matches("^\\d{10}$")
                || req.getDistribuidor() == null || req.getDistribuidor() <= 0
                || StringUtils.isBlank(req.getTelefonoReferencia()) || !SecurityValidationUtils.esReferenciaSegura(req.getTelefonoReferencia())) {
            throw new IllegalArgumentException("Parámetros de transacción inválidos: La referencia debe ser segura (6 a 35 caracteres alfanuméricos)");
        }
        if (req.getIdServicio() == null || req.getIdServicio() <= 0
                || req.getIdProducto() == null || req.getIdProducto() <= 0
                || req.getPrecio() == null || req.getPrecio().compareTo(BigDecimal.ZERO) <= 0 || req.getPrecio().scale() > 2) {
            throw new MontoInvalidoException("Servicio, producto o monto inválido");
        }
        if (!SecurityValidationUtils.esMontoValido(req.getPrecio())) {
            throw new MontoInvalidoException("El monto a pagar excede el límite máximo seguro permitido por transacción ($100,000.00 MXN) o es inválido");
        }
        if (StringUtils.isBlank(req.getPin())) {
            throw new ContrasenaInvalidaException("El PIN o Pass Seguro es obligatorio");
        }

        GestoPagoProductoEntity prod = buscarProductoEnCatalogo(req.getIdProducto())
                .orElseThrow(() -> new ProductoNoEncontradoException("El producto " + req.getIdProducto() + " no existe en el catálogo"));
        if (!Boolean.TRUE.equals(prod.getActivo())) {
            throw new MontoInvalidoException("El producto solicitado no se encuentra activo");
        }
        if (prod.getIdServicio() != null && !prod.getIdServicio().equals(req.getIdServicio())) {
            throw new MontoInvalidoException("El idServicio no corresponde al producto solicitado en el catálogo");
        }
        if (prod.getMontoMinimo() != null && req.getPrecio().compareTo(prod.getMontoMinimo()) < 0) {
            throw new MontoInvalidoException("El monto es inferior al mínimo permitido (" + prod.getMontoMinimo() + ")");
        }
        if (prod.getMontoMaximo() != null && req.getPrecio().compareTo(prod.getMontoMaximo()) > 0) {
            throw new MontoInvalidoException("El monto excede el máximo permitido (" + prod.getMontoMaximo() + ")");
        }
    }

    private Optional<GestoPagoProductoEntity> buscarProductoEnCatalogo(Integer idProducto) {
        if (idProducto == null) {
            return Optional.empty();
        }
        Optional<GestoPagoProductoEntity> local = gestoPagoProductoRepository.findByIdProducto(idProducto);
        if (local.isPresent()) {
            return local;
        }
        if (productoService == null) {
            return Optional.empty();
        }
        try {
            GestoPagoProductListResponse catalogo = productoService.obtenerListaProductos();
            if (catalogo == null || catalogo.getProductos() == null) {
                return Optional.empty();
            }
            for (GestoPagoProductResponse p : catalogo.getProductos()) {
                if (idProducto.equals(p.getIdProducto())) {
                    return Optional.of(GestoPagoProductoEntity.builder()
                            .idProducto(p.getIdProducto())
                            .idServicio(p.getIdServicio())
                            .codigo(p.getCodigo())
                            .descripcion(p.getDescripcion())
                            .categoria(p.getCategoria())
                            .montoMinimo(p.getMontoMinimo())
                            .montoMaximo(p.getMontoMaximo())
                            .comision(p.getComision())
                            .activo(!Boolean.FALSE.equals(p.getActivo()))
                            .build());
                }
            }
        } catch (Exception ex) {
            log.warn("No se pudo consultar catálogo en ProductoService para idProducto={}: {}", idProducto, ex.getMessage());
        }
        return Optional.empty();
    }

    private PagoServicioEntity reservarFondos(PagoServicioRequest req, String authHeader, String idempKey, String firmaAes) {
        CuentaEntity cuenta = obtenerCuentaBloqueada(req.getNumCuenta());
        if (!"ACTIVA".equalsIgnoreCase(cuenta.getEstatus())) {
            throw new ClienteBusinessException("La cuenta no se encuentra activa");
        }
        validarTitularYCredenciales(cuenta, req.getClienteId(), req.getPin(), authHeader);
        validarIdempotencia(req, idempKey);

        if (cuenta.getSaldo() == null || cuenta.getSaldo().compareTo(req.getPrecio()) < 0) {
            throw new SaldoInsuficienteException("Saldo insuficiente en la cuenta");
        }

        BigDecimal saldoAnterior = cuenta.getSaldo();
        BigDecimal saldoPosterior = saldoAnterior.subtract(req.getPrecio());
        cuenta.setSaldo(saldoPosterior);
        cuentaRepository.save(cuenta);

        return pagoServicioRepository.save(PagoServicioEntity.builder()
                .idempotencyKey(idempKey)
                .numeroCuenta(cuenta.getNumeroCuenta())
                .clienteId(cuenta.getCliente().getId())
                .idServicio(req.getIdServicio())
                .idProducto(req.getIdProducto())
                .precio(req.getPrecio())
                .telefonoReferencia(req.getTelefonoReferencia().trim())
                .distribuidor(req.getDistribuidor())
                .bandera(StringUtils.defaultIfBlank(req.getBandera(), "0"))
                .estatusTransaccion(ESTATUS_EN_PROCESO)
                .codigoRespuesta(102)
                .mensajeRespuesta("Fondos reservados en proceso")
                .folioAutorizacion("TX-" + UUID.randomUUID().toString().replace("-", "").substring(0, 12).toUpperCase())
                .firmaAes(firmaAes)
                .saldoAnterior(saldoAnterior)
                .saldoPosterior(saldoPosterior)
                .build());
    }

    private void validarTitularYCredenciales(CuentaEntity cuenta, Integer reqClienteId, String pin, String authHeader) {
        ClienteEntity cliente = cuenta.getCliente();
        if (cliente == null || !Boolean.TRUE.equals(cliente.getActivo())) {
            throw new OperacionNoAutorizadaException("El cliente titular no está activo o autorizado");
        }
        UsuarioEntity usuario = cliente.getUsuario();
        if (usuario != null && !Boolean.TRUE.equals(usuario.getActivo())) {
            throw new UsuarioInactivoException("El usuario asociado a la cuenta no está activo");
        }

        boolean esAdmin = false;
        if (StringUtils.isNotBlank(authHeader)) {
            try {
                var jwt = securityConfig.validarYDecodificarToken(limpiarBearer(authHeader));
                String rol = jwt.getClaim("rol").asString();
                if ("ADMIN".equalsIgnoreCase(rol)) {
                    esAdmin = true;
                }
            } catch (Exception e) {
                log.debug("Token no válido al verificar rol admin en pago: {}", e.getMessage());
            }
        }

        if (!esAdmin && reqClienteId != null && cliente.getId() != null && !reqClienteId.equals(cliente.getId())) {
            throw new OperacionNoAutorizadaException("El cliente no tiene autorización sobre esta cuenta");
        }
        validarJwtTitular(authHeader, cliente.getId());
        boolean pinValido = (sessionManagerService != null && usuario != null && sessionManagerService.validarPinTransaccional(usuario.getId(), usuario.getCorreo(), pin))
                || (usuario != null && StringUtils.isNotBlank(usuario.getPassword()) && passwordEncoder.matches(pin, usuario.getPassword()));
        if (!pinValido) {
            log.warn("Intento de pago rechazado por PIN o contraseña incorrectos para clienteId={}", cliente.getId());
            throw new ContrasenaInvalidaException("Pass Seguro / PIN inválido");
        }
    }

    private void validarJwtTitular(String authHeader, Integer clienteId) {
        if (StringUtils.isBlank(authHeader)) {
            return;
        }
        try {
            DecodedJWT jwt = securityConfig.validarYDecodificarToken(limpiarBearer(authHeader));
            String rol = jwt.getClaim("rol").asString();
            if ("ADMIN".equalsIgnoreCase(rol)) {
                return;
            }
            Integer jwtClienteId = jwt.getClaim("clienteId").asInt();
            if (jwtClienteId != null && clienteId != null && !jwtClienteId.equals(clienteId)) {
                throw new OperacionNoAutorizadaException("El cliente autenticado no es titular de la cuenta");
            }
            Integer jwtUsuarioId = jwt.getClaim("usuarioId").asInt();
            String jwtSessionId = jwt.getClaim("sessionId").asString();
            if (jwtUsuarioId != null && StringUtils.isNotBlank(jwtSessionId) && sessionManagerService != null) {
                if (!sessionManagerService.esSesionValida(jwtUsuarioId, jwtSessionId)) {
                    String platActiva = sessionManagerService.obtenerPlataformaActiva(jwtUsuarioId);
                    throw new OperacionNoAutorizadaException("Sesión cerrada: Se ha iniciado sesión desde otro dispositivo (" + platActiva + ")");
                }
            }
        } catch (OperacionNoAutorizadaException e) {
            throw e;
        } catch (Exception e) {
            throw new CredencialesInvalidasException("Token de sesión inválido o expirado");
        }
    }

    private void validarIdempotencia(PagoServicioRequest req, String idempKey) {
        if (idempKey != null && pagoServicioRepository.findByIdempotencyKey(idempKey).isPresent()) {
            throw new TransaccionDuplicadaException("Solicitud duplicada para la clave de idempotencia enviada");
        }
        boolean duplicadaReciente = pagoServicioRepository
                .existsByNumeroCuentaAndIdServicioAndIdProductoAndTelefonoReferenciaAndPrecioAndEstatusTransaccionInAndFechaCreacionAfter(
                        req.getNumCuenta(), req.getIdServicio(), req.getIdProducto(),
                        req.getTelefonoReferencia().trim(), req.getPrecio(),
                        ESTATUS_ACTIVOS, LocalDateTime.now().minusMinutes(5));
        if (duplicadaReciente) {
            throw new TransaccionDuplicadaException("Operación idéntica en curso o ejecutada recientemente");
        }
    }

    private boolean debeUsarContingencia(Exception ex, Integer distribuidor) {
        // Nunca simular pagos exitosos ante errores o timeouts del proveedor
        return false;
    }

    private RuntimeException manejarErrorProveedor(PagoServicioEntity tx, Exception ex) {
        if (ex instanceof GestoPagoAuthException || ex instanceof FeignException.Unauthorized || ex instanceof FeignException.Forbidden) {
            revertirSaldo(tx.getId(), 401, "Error de autenticación con proveedor");
            return new GestoPagoAuthException("Error de autenticación con el proveedor externo", ex);
        }
        Integer status = extraerCodigoHttp(ex);
        boolean timeoutOIndeterminado = (ex instanceof GestoPagoTimeoutException) || (ex instanceof RetryableException)
                || status == null || status == 408 || status == 502 || status == 503 || status == 504 || status < 0;

        if (timeoutOIndeterminado) {
            ejecutarEnTransaccion(() -> actualizarEstado(tx.getId(), ESTATUS_PENDIENTE, 504,
                    "Timeout en proveedor. Saldo retenido pendiente de conciliación", tx.getFolioAutorizacion()));
            return new TransaccionPendienteConciliacionException(
                    "Timeout con el proveedor. Operación " + tx.getFolioAutorizacion()
                            + " en estado PENDIENTE_CONCILIACION. Concilie antes de reintentar.",
                    tx.getFolioAutorizacion(), ex);
        }

        revertirSaldo(tx.getId(), status, "Error determinístico del proveedor");
        return (ex instanceof GestoPagoIntegrationException g) ? g
                : new GestoPagoIntegrationException("Error en el proveedor externo", status, ex);
    }

    private Integer extraerCodigoHttp(Exception ex) {
        if (ex instanceof GestoPagoIntegrationException g) {
            return g.getCodigo();
        }
        if (ex instanceof FeignException f) {
            return f.status();
        }
        return null;
    }

    private void revertirSaldo(Integer idTx, Integer cod, String motivo) {
        if (idTx == null) {
            return;
        }
        ejecutarEnTransaccion(() -> pagoServicioRepository.findByIdWithLock(idTx).ifPresent(tx -> {
            if (ESTATUS_EN_PROCESO.equalsIgnoreCase(tx.getEstatusTransaccion())
                    || ESTATUS_PENDIENTE.equalsIgnoreCase(tx.getEstatusTransaccion())) {
                CuentaEntity cuenta = obtenerCuentaBloqueada(tx.getNumeroCuenta());
                cuenta.setSaldo(cuenta.getSaldo().add(tx.getPrecio()));
                cuentaRepository.save(cuenta);
                tx.setEstatusTransaccion(ESTATUS_REVERSADA);
                tx.setCodigoRespuesta(cod != null ? cod : 99);
                tx.setMensajeRespuesta(StringUtils.abbreviate(motivo, 250));
                tx.setSaldoPosterior(cuenta.getSaldo());
                pagoServicioRepository.save(tx);
            }
        }));
    }

    private PagoServicioEntity actualizarEstado(Integer idTx, String estatus, int codigo, String msg, String folio) {
        PagoServicioEntity tx = obtenerTransaccion(idTx);
        tx.setEstatusTransaccion(estatus);
        tx.setCodigoRespuesta(codigo);
        tx.setMensajeRespuesta(StringUtils.abbreviate(msg, 250));
        tx.setFolioAutorizacion(folio);
        return pagoServicioRepository.save(tx);
    }

    private CuentaEntity obtenerCuentaBloqueada(String numCuenta) {
        if (StringUtils.isBlank(numCuenta)) {
            throw new CuentaNotFoundException("El número de cuenta es obligatorio");
        }
        String cta = numCuenta.trim();
        return cuentaRepository.findByNumeroCuentaWithLock(cta)
                .orElseThrow(() -> new CuentaNotFoundException("Cuenta bancaria no encontrada: " + cta));
    }

    private PagoServicioEntity obtenerTransaccion(Integer idTx) {
        return pagoServicioRepository.findById(idTx)
                .orElseThrow(() -> new ClienteBusinessException("Transacción no encontrada: " + idTx));
    }

    private String cifrarPayload(PagoServicioRequest req) {
        try {
            GestoPagoTxPayload payload = GestoPagoTxPayload.builder()
                    .idProducto(req.getIdProducto())
                    .idServicio(req.getIdServicio())
                    .telefonoReferencia(req.getTelefonoReferencia().trim())
                    .horaLocal(LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMddHHmmss")))
                    .montoPago(req.getPrecio())
                    .upc(String.format("%012d", req.getIdProducto()))
                    .unidad(1)
                    .build();
            return aesEncryptionService.cifrar(objectMapper.writeValueAsString(payload));
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("Error al serializar payload", e);
        }
    }

    private String resolverBearerToken(Integer dist, String disp) {
        if (gestoPagoTokenService != null) {
            try {
                Optional<GestoPagoToken> tok = gestoPagoTokenService.obtenerTokenActivo(dist, disp);
                if (tok.isPresent() && StringUtils.isNotBlank(tok.get().getToken())) return tok.get().getToken().trim();
                GestoPagoToken asegurado = gestoPagoTokenService.asegurarTokenActivo(dist, disp);
                if (asegurado != null && StringUtils.isNotBlank(asegurado.getToken())) return asegurado.getToken().trim();
            } catch (Exception ignored) {
                log.debug("Usando token de configuración para distribuidor={}", dist);
            }
        }
        if (StringUtils.isNotBlank(configuredBearerToken)) return configuredBearerToken.trim();
        throw new GestoPagoAuthException("No existe Bearer Token disponible para autenticar con el proveedor");
    }

    private String limpiarBearer(String token) {
        String clean = StringUtils.trimToEmpty(token);
        return clean.toLowerCase().startsWith("bearer ") ? clean.substring(7).trim() : clean;
    }

    private <T> T enTransaccion(Supplier<T> action) {
        if (transactionTemplate == null) {
            return Objects.requireNonNull(action.get(), "Resultado transaccional nulo");
        }
        return Objects.requireNonNull(transactionTemplate.execute(s -> action.get()), "Resultado transaccional nulo");
    }

    private void ejecutarEnTransaccion(Runnable action) {
        if (transactionTemplate == null) {
            action.run();
            return;
        }
        transactionTemplate.executeWithoutResult(s -> action.run());
    }

    private static TransactionTemplate crearTxTemplate(PlatformTransactionManager tm) {
        TransactionTemplate tt = new TransactionTemplate(tm);
        tt.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
        return tt;
    }

    @Override
    @Transactional(readOnly = true)
    public com.proyecto.servicios.model.pago.TicketResponse generarTicket(Integer idTransaccion) {
        PagoServicioEntity tx = obtenerTransaccion(idTransaccion);
        return construirTicket(tx);
    }

    private com.proyecto.servicios.model.pago.TicketResponse construirTicket(PagoServicioEntity tx) {
        String estatus = StringUtils.defaultIfBlank(tx.getEstatusTransaccion(), "DESCONOCIDO").toUpperCase();
        Integer cod = tx.getCodigoRespuesta();
        String prodDesc = tx.getIdProducto() != null
                ? buscarProductoEnCatalogo(tx.getIdProducto())
                    .map(GestoPagoProductoEntity::getDescripcion)
                    .orElse("Servicio Digital #" + tx.getIdProducto())
                : "Servicio Digital";

        String titulo;
        String estatusTexto;
        String leyenda;
        if (ESTATUS_EXITOSA.equals(estatus)) {
            titulo = "COMPROBANTE OFICIAL DE PAGO";
            estatusTexto = "PAGADO / APROBADO";
            leyenda = "Transacción procesada y aplicada a través de GestoPago. Conserve este comprobante.";
        } else if ("RECHAZADA".equals(estatus) || "REVERSADA".equals(estatus) || (cod != null && cod < 0)) {
            titulo = "COMPROBANTE DE PAGO RECHAZADO";
            estatusTexto = "RECHAZADA";
            String codTxt = cod != null ? " (Código " + cod + ")" : "";
            leyenda = "La operación fue rechazada por el proveedor" + codTxt + ". No se aplicó ningún cargo a su cuenta.";
        } else {
            titulo = "COMPROBANTE DE PAGO EN PROCESO";
            estatusTexto = "EN CONCILIACIÓN";
            leyenda = "La transacción se encuentra en proceso de validación. Revise su historial antes de reintentar.";
        }

        return com.proyecto.servicios.model.pago.TicketResponse.builder()
                .titulo(titulo)
                .idTransaccion(tx.getId())
                .folio(tx.getFolioAutorizacion())
                .upc(tx.getIdProducto() != null ? String.format("%012d", tx.getIdProducto()) : "000000000000")
                .numeroAutorizacion(ESTATUS_EXITOSA.equals(estatus) ? StringUtils.defaultIfBlank(tx.getFolioAutorizacion(), "N/A") : "N/A")
                .idTransaccionProveedor(tx.getFolioAutorizacion() != null ? tx.getFolioAutorizacion() : "N/A")
                .codigoRespuesta(cod)
                .idServicio(tx.getIdServicio())
                .servicio(tx.getIdServicio() != null ? "Servicio #" + tx.getIdServicio() : "GestoPago")
                .producto(prodDesc)
                .referencia(tx.getTelefonoReferencia())
                .monto(tx.getPrecio())
                .numeroCuenta(tx.getNumeroCuenta())
                .saldoAnterior(tx.getSaldoAnterior())
                .saldoRestante(tx.getSaldoPosterior())
                .fechaOperacion(tx.getFechaActualizacion() != null ? tx.getFechaActualizacion() : tx.getFechaCreacion())
                .estatus(estatusTexto)
                .leyenda(leyenda)
                .emisor("Hasani Pay / GestoPago")
                .build();
    }

    private PagoServicioResponse mapearRespuesta(PagoServicioEntity tx, boolean exitoso) {
        com.proyecto.servicios.model.pago.TicketResponse ticket = construirTicket(tx);
        return PagoServicioResponse.builder()
                .idTransaccion(tx.getId())
                .exitoso(exitoso)
                .estatusTransaccion(tx.getEstatusTransaccion())
                .codigo(tx.getCodigoRespuesta())
                .mensaje(tx.getMensajeRespuesta())
                .folioTransaccion(tx.getFolioAutorizacion())
                .numeroCuenta(tx.getNumeroCuenta())
                .precioPagado(tx.getPrecio())
                .saldoAnterior(tx.getSaldoAnterior())
                .saldoRestante(tx.getSaldoPosterior())
                .telefonoReferencia(tx.getTelefonoReferencia())
                .fechaHora(tx.getFechaActualizacion() != null ? tx.getFechaActualizacion() : tx.getFechaCreacion())
                .productoDescripcion(ticket.getProducto())
                .ticket(ticket)
                .build();
    }
}
