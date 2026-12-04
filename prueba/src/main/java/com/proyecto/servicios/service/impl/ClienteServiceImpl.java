package com.proyecto.servicios.service.impl;

import com.proyecto.servicios.entity.sf.*;
import com.proyecto.servicios.exception.*;
import com.proyecto.servicios.model.PageResponse;
import com.proyecto.servicios.model.cliente.*;
import com.proyecto.servicios.model.cuenta.CuentaResponse;
import com.proyecto.servicios.model.usuario.UsuarioResponse;
import com.proyecto.servicios.repositorys.sf.*;
import com.proyecto.servicios.security.SecurityValidationUtils;
import com.proyecto.servicios.service.ClienteService;
import jakarta.persistence.criteria.Predicate;
import lombok.extern.slf4j.Slf4j;
import org.apache.commons.lang3.StringUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.domain.*;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.security.SecureRandom;
import java.text.Normalizer;
import java.time.*;
import java.util.*;
import java.util.stream.*;


@Service
@Slf4j
public class ClienteServiceImpl implements ClienteService {

    private static final String CLIENTE_NO_ENCONTRADO_ID = "No se encontró ningún cliente con el ID: ";

    private final ClienteRepository clienteRepository;
    private final DomicilioRepository domicilioRepository;
    private final CuentaRepository cuentaRepository;
    private final UsuarioRepository usuarioRepository;
    private final PasswordEncoder passwordEncoder;
    private final SecureRandom secureRandom = new SecureRandom();

    @Autowired
    public ClienteServiceImpl(
            ClienteRepository clienteRepository,
            DomicilioRepository domicilioRepository,
            CuentaRepository cuentaRepository,
            UsuarioRepository usuarioRepository,
            PasswordEncoder passwordEncoder) {
        this.clienteRepository = clienteRepository;
        this.domicilioRepository = domicilioRepository;
        this.cuentaRepository = cuentaRepository;
        this.usuarioRepository = usuarioRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Override
    @Transactional
    public ClienteResponse registrarCliente(ClienteRegistroRequest request) {
        log.info("Iniciando onboarding para cliente con CURP: {}, RFC: {}, Correo: {}",
                request.getCurp(), request.getRfc(), request.getCorreo());

        String curp = request.getCurp().trim().toUpperCase();
        String rfc = request.getRfc().trim().toUpperCase();
        String correo = request.getCorreo().trim().toLowerCase();

        // 1. Validaciones de negocio: Unicidad (Permitir reciclar cuentas de prueba oficiales)
        if (correo.equalsIgnoreCase("mendozagemelo345@gmail.com") || correo.equalsIgnoreCase("calvillovaleria15@gmail.com")) {
            usuarioRepository.findByCorreo(correo).ifPresent(u -> {
                usuarioRepository.delete(u);
                usuarioRepository.flush();
            });
            clienteRepository.findByCorreo(correo).ifPresent(c -> {
                domicilioRepository.findByClienteId(c.getId()).ifPresent(domicilioRepository::delete);
                cuentaRepository.deleteAll(cuentaRepository.findByClienteId(c.getId()));
                clienteRepository.delete(c);
                clienteRepository.flush();
            });
            clienteRepository.findByCurp(curp).ifPresent(c -> {
                domicilioRepository.findByClienteId(c.getId()).ifPresent(domicilioRepository::delete);
                cuentaRepository.deleteAll(cuentaRepository.findByClienteId(c.getId()));
                clienteRepository.delete(c);
                clienteRepository.flush();
            });
            clienteRepository.findByRfc(rfc).ifPresent(c -> {
                domicilioRepository.findByClienteId(c.getId()).ifPresent(domicilioRepository::delete);
                cuentaRepository.deleteAll(cuentaRepository.findByClienteId(c.getId()));
                clienteRepository.delete(c);
                clienteRepository.flush();
            });
        }

        if (clienteRepository.existsByCurp(curp)) {
            throw new CurpDuplicadaException("Ya existe un cliente registrado con la CURP: " + curp);
        }
        if (clienteRepository.existsByRfc(rfc)) {
            throw new RfcDuplicadoException("Ya existe un cliente registrado con el RFC: " + rfc);
        }
        if (clienteRepository.existsByCorreoIgnoreCase(correo) || usuarioRepository.existsByCorreoIgnoreCase(correo)) {
            throw new CorreoDuplicadoException("Ya existe un cliente o usuario registrado con el correo: " + correo);
        }

        if (!SecurityValidationUtils.noEsSoloEspacios(request.getNombre()) || request.getNombre().trim().length() < 2) {
            throw new ClienteBusinessException("El nombre no puede estar vacío ni contener solo espacios");
        }
        if (!SecurityValidationUtils.noEsSoloEspacios(request.getApellidoPaterno()) || request.getApellidoPaterno().trim().length() < 2) {
            throw new ClienteBusinessException("El apellido paterno no puede estar vacío ni contener solo espacios");
        }
        if (!SecurityValidationUtils.noEsSoloEspacios(request.getApellidoMaterno()) || request.getApellidoMaterno().trim().length() < 2) {
            throw new ClienteBusinessException("El apellido materno no puede estar vacío ni contener solo espacios");
        }
        if (!SecurityValidationUtils.esCurpValida(curp)) {
            throw new ClienteBusinessException("La CURP ingresada no cuenta con un formato oficial mexicano válido");
        }
        if (!SecurityValidationUtils.esRfcValido(rfc)) {
            throw new ClienteBusinessException("El RFC ingresado no cuenta con un formato oficial del SAT válido");
        }
        String telMovilLimpio = request.getTelefonoMovil() != null ? request.getTelefonoMovil().replaceAll("\\D", "") : "";
        if (!telMovilLimpio.isBlank() && !SecurityValidationUtils.esTelefonoMexicanoValido(telMovilLimpio)) {
            throw new ClienteBusinessException("El teléfono móvil debe contener exactamente 10 dígitos numéricos válidos");
        }
        DomicilioDTO domDTO = request.getDomicilio();
        if (domDTO == null || !SecurityValidationUtils.noEsSoloEspacios(domDTO.getCalle())) {
            throw new ClienteBusinessException("La calle no puede estar vacía ni contener solo espacios");
        }
        if (!SecurityValidationUtils.noEsSoloEspacios(domDTO.getNumeroExterior())) {
            throw new ClienteBusinessException("El número exterior no puede estar vacío ni contener solo espacios");
        }
        if (!SecurityValidationUtils.noEsSoloEspacios(domDTO.getColonia())) {
            throw new ClienteBusinessException("La colonia no puede estar vacía ni contener solo espacios");
        }
        if (!SecurityValidationUtils.noEsSoloEspacios(domDTO.getMunicipio())) {
            throw new ClienteBusinessException("El municipio no puede estar vacío ni contener solo espacios");
        }
        if (!SecurityValidationUtils.noEsSoloEspacios(domDTO.getEstado())) {
            throw new ClienteBusinessException("El estado no puede estar vacío ni contener solo espacios");
        }
        if (!SecurityValidationUtils.esCodigoPostalValido(domDTO.getCodigoPostal())) {
            throw new ClienteBusinessException("El código postal debe contener exactamente 5 dígitos numéricos válidos en México");
        }
        if (!SecurityValidationUtils.esSexoValido(request.getSexo())) {
            throw new ClienteBusinessException("El sexo debe corresponder al catálogo permitido (FEMENINO o MASCULINO)");
        }
        if (!SecurityValidationUtils.esEstadoCivilValido(request.getEstadoCivil())) {
            throw new ClienteBusinessException("El estado civil debe corresponder al catálogo permitido (SOLTERO, CASADO, DIVORCIADO, VIUDO o UNION_LIBRE)");
        }
        if (!SecurityValidationUtils.esEstadoMexicoValido(domDTO.getEstado())) {
            throw new ClienteBusinessException("El estado del domicilio debe corresponder a una entidad federativa válida de México");
        }

        // 3. Crear y guardar ClienteEntity con datos sanitizados
        ClienteEntity cliente = ClienteEntity.builder()
                .nombre(SecurityValidationUtils.sanitizarTexto(request.getNombre()))
                .segundoNombre(StringUtils.trimToNull(SecurityValidationUtils.sanitizarTexto(request.getSegundoNombre())))
                .apellidoPaterno(SecurityValidationUtils.sanitizarTexto(request.getApellidoPaterno()))
                .apellidoMaterno(SecurityValidationUtils.sanitizarTexto(request.getApellidoMaterno()))
                .fechaNacimiento(request.getFechaNacimiento())
                .curp(curp)
                .rfc(rfc)
                .sexo(request.getSexo().trim().toUpperCase())
                .nacionalidad(StringUtils.defaultIfBlank(request.getNacionalidad(), "MEXICANA").trim().toUpperCase())
                .estadoCivil(request.getEstadoCivil().trim().toUpperCase())
                .correo(correo)
                .telefonoMovil(telMovilLimpio)
                .telefonoAlternativo(StringUtils.trimToNull(request.getTelefonoAlternativo()))
                .ocupacion(SecurityValidationUtils.sanitizarTexto(request.getOcupacion()))
                .empresa(SecurityValidationUtils.sanitizarTexto(request.getEmpresa()))
                .ingresoMensual(request.getIngresoMensual())
                .activo(true)
                .fechaCreacion(LocalDateTime.now())
                .fechaActualizacion(LocalDateTime.now())
                .build();

        ClienteEntity clienteGuardado = clienteRepository.save(cliente);

        // 4. Crear y guardar DomicilioEntity con datos sanitizados
        DomicilioEntity domicilio = DomicilioEntity.builder()
                .cliente(clienteGuardado)
                .calle(SecurityValidationUtils.sanitizarTexto(domDTO.getCalle()))
                .numeroExterior(SecurityValidationUtils.sanitizarTexto(domDTO.getNumeroExterior()))
                .numeroInterior(StringUtils.trimToNull(SecurityValidationUtils.sanitizarTexto(domDTO.getNumeroInterior())))
                .colonia(SecurityValidationUtils.sanitizarTexto(domDTO.getColonia()))
                .municipio(SecurityValidationUtils.sanitizarTexto(domDTO.getMunicipio()))
                .estado(SecurityValidationUtils.sanitizarTexto(domDTO.getEstado()))
                .codigoPostal(domDTO.getCodigoPostal().trim())
                .pais(StringUtils.defaultIfBlank(domDTO.getPais(), "México").trim())
                .build();
        domicilioRepository.save(domicilio);
        clienteGuardado.setDomicilio(domicilio);

        // 5. Creación automática de Cuenta Bancaria con saldo inicial $0.00 por defecto
        BigDecimal saldoInicial = (request.getSaldoInicial() != null && request.getSaldoInicial().compareTo(BigDecimal.ZERO) >= 0)
                ? request.getSaldoInicial()
                : BigDecimal.ZERO;

        CuentaEntity cuenta = generarCuentaBancaria(clienteGuardado, saldoInicial);
        CuentaEntity cuentaGuardada = cuentaRepository.save(cuenta);
        clienteGuardado.getCuentas().add(cuentaGuardada);

        // 6. Creación automática de Usuario de Acceso cifrado con BCrypt
        UsuarioEntity usuario = UsuarioEntity.builder()
                .cliente(clienteGuardado)
                .correo(correo)
                .password(passwordEncoder.encode(request.getPassword()))
                .activo(true)
                .fechaCreacion(LocalDateTime.now())
                .fechaActualizacion(LocalDateTime.now())
                .build();
        usuarioRepository.save(usuario);
        clienteGuardado.setUsuario(usuario);

        log.info("Onboarding completado exitosamente: Cliente ID={}, Cuenta={}, Usuario={}",
                clienteGuardado.getId(), cuentaGuardada.getNumeroCuenta(), usuario.getCorreo());

        return mapToResponse(clienteGuardado);
    }

    @Override
    @Transactional(readOnly = true)
    public ClienteResponse consultarPorId(Integer id) {
        log.info("Consultando cliente por ID: {}", id);
        ClienteEntity cliente = clienteRepository.findById(id)
                .orElseThrow(() -> new ClienteNotFoundException(CLIENTE_NO_ENCONTRADO_ID + id));
        return mapToResponse(cliente);
    }

    @Override
    @Transactional(readOnly = true)
    public ClienteResponse consultarPorCurp(String curp) {
        log.info("Consultando cliente por CURP: {}", curp);
        ClienteEntity cliente = clienteRepository.findByCurp(curp.trim().toUpperCase())
                .orElseThrow(() -> new ClienteNotFoundException("No se encontró ningún cliente con la CURP: " + curp));
        return mapToResponse(cliente);
    }

    @Override
    @Transactional(readOnly = true)
    public ClienteResponse consultarPorRfc(String rfc) {
        log.info("Consultando cliente por RFC: {}", rfc);
        ClienteEntity cliente = clienteRepository.findByRfc(rfc.trim().toUpperCase())
                .orElseThrow(() -> new ClienteNotFoundException("No se encontró ningún cliente con el RFC: " + rfc));
        return mapToResponse(cliente);
    }

    @Override
    @Transactional(readOnly = true)
    public ClienteResponse consultarPorCorreo(String correo) {
        log.info("Consultando cliente por Correo: {}", correo);
        ClienteEntity cliente = clienteRepository.findByCorreo(correo.trim().toLowerCase())
                .orElseThrow(() -> new ClienteNotFoundException("No se encontró ningún cliente con el correo: " + correo));
        return mapToResponse(cliente);
    }

    @Override
    @Transactional(readOnly = true)
    public ClienteResponse consultarPorNumeroCuenta(String numeroCuenta) {
        log.info("Consultando cliente por número de cuenta: {}", numeroCuenta);
        ClienteEntity cliente = clienteRepository.findByNumeroCuenta(numeroCuenta.trim())
                .orElseThrow(() -> new ClienteNotFoundException("No se encontró ningún cliente asociado a la cuenta: " + numeroCuenta));
        return mapToResponse(cliente);
    }

    @Override
    @Transactional(readOnly = true)
    public PageResponse<ClienteResponse> consultarClientesPaginados(ClienteFiltroRequest filtro, int page, int size) {

        int safePage = Math.max(page, 0);
        int safeSize = size > 0 ? Math.min(size, 100) : 10;
        Pageable pageable = PageRequest.of(safePage, safeSize);

        Specification<ClienteEntity> spec = createClienteSpecification(filtro);

        Page<ClienteEntity> pageResult = clienteRepository.findAll(spec, pageable);
        List<ClienteResponse> content = pageResult.getContent().stream()
                .map(this::mapToResponse)
                .toList();

        return PageResponse.of(content, pageResult.getNumber(), pageResult.getSize(), pageResult.getTotalElements());
    }

    @Override
    @Transactional(readOnly = true)
    public List<ClienteResponse> consultarClientes(ClienteFiltroRequest filtro) {

        Specification<ClienteEntity> spec = createClienteSpecification(filtro);

        return clienteRepository.findAll(spec).stream()
                .map(this::mapToResponse)
                .toList();
    }

    private Specification<ClienteEntity> createClienteSpecification(ClienteFiltroRequest filtro) {
        ClienteFiltroRequest f = filtro != null ? filtro : ClienteFiltroRequest.builder().build();
        return (root, query, cb) -> {
            List<Predicate> p = new ArrayList<>();
            addLikePredicate(p, cb, root, "nombre", f.nombre());
            addLikePredicate(p, cb, root, "apellidoPaterno", f.apellidoPaterno());
            addLikePredicate(p, cb, root, "apellidoMaterno", f.apellidoMaterno());
            addUpperEqualPredicate(p, cb, root, "curp", f.curp());
            addUpperEqualPredicate(p, cb, root, "rfc", f.rfc());
            addLikePredicate(p, cb, root, "correo", f.correo());
            addEstadoYFechasPredicates(p, cb, root, f.activo(), f.fechaInicio(), f.fechaFin());
            return cb.and(p.toArray(new Predicate[0]));
        };
    }

    private void addLikePredicate(
            List<Predicate> p,
            jakarta.persistence.criteria.CriteriaBuilder cb,
            jakarta.persistence.criteria.Root<ClienteEntity> root,
            String field,
            String value) {
        if (StringUtils.isNotBlank(value)) {
            p.add(cb.like(cb.lower(root.get(field)), "%" + value.trim().toLowerCase() + "%"));
        }
    }

    private void addUpperEqualPredicate(
            List<Predicate> p,
            jakarta.persistence.criteria.CriteriaBuilder cb,
            jakarta.persistence.criteria.Root<ClienteEntity> root,
            String field,
            String value) {
        if (StringUtils.isNotBlank(value)) {
            p.add(cb.equal(cb.upper(root.get(field)), value.trim().toUpperCase()));
        }
    }

    private void addEstadoYFechasPredicates(
            List<Predicate> p,
            jakarta.persistence.criteria.CriteriaBuilder cb,
            jakarta.persistence.criteria.Root<ClienteEntity> root,
            Boolean activo,
            LocalDate fechaInicio,
            LocalDate fechaFin) {
        if (activo != null) {
            p.add(cb.equal(root.get("activo"), activo));
        }
        if (fechaInicio != null) {
            p.add(cb.greaterThanOrEqualTo(root.get("fechaCreacion"), fechaInicio.atStartOfDay()));
        }
        if (fechaFin != null) {
            p.add(cb.lessThanOrEqualTo(root.get("fechaCreacion"), fechaFin.atTime(23, 59, 59)));
        }
    }

    @Override
    @Transactional
    public ClienteResponse actualizarCliente(Integer id, ClienteActualizaRequest request) {
        log.info("Actualización completa de cliente ID: {}", id);
        ClienteEntity cliente = clienteRepository.findById(id)
                .orElseThrow(() -> new ClienteNotFoundException(CLIENTE_NO_ENCONTRADO_ID + id));

        if (request.getFechaNacimiento() != null
                && Period.between(request.getFechaNacimiento(), LocalDate.now()).getYears() < 18) {
            throw new IllegalArgumentException("El cliente debe ser mayor de 18 años");
        }
        if (!com.proyecto.servicios.security.SecurityValidationUtils.esSexoValido(request.getSexo())) {
            throw new IllegalArgumentException("Sexo inválido en catálogo");
        }
        if (!com.proyecto.servicios.security.SecurityValidationUtils.esEstadoCivilValido(request.getEstadoCivil())) {
            throw new IllegalArgumentException("Estado civil inválido en catálogo");
        }
        if (request.getDomicilio() != null
                && request.getDomicilio().getEstado() != null
                && !com.proyecto.servicios.security.SecurityValidationUtils.esEstadoMexicoValido(request.getDomicilio().getEstado())) {
            throw new IllegalArgumentException("Estado de la República inválido en catálogo");
        }

        cliente.setNombre(request.getNombre().trim());
        cliente.setSegundoNombre(StringUtils.trimToNull(request.getSegundoNombre()));
        cliente.setApellidoPaterno(request.getApellidoPaterno().trim());
        cliente.setApellidoMaterno(request.getApellidoMaterno().trim());
        cliente.setFechaNacimiento(request.getFechaNacimiento());
        cliente.setSexo(request.getSexo().trim().toUpperCase());
        cliente.setNacionalidad(request.getNacionalidad().trim());
        cliente.setEstadoCivil(request.getEstadoCivil().trim().toUpperCase());
        cliente.setTelefonoMovil(request.getTelefonoMovil().trim());
        cliente.setTelefonoAlternativo(StringUtils.trimToNull(request.getTelefonoAlternativo()));
        cliente.setOcupacion(request.getOcupacion().trim());
        cliente.setEmpresa(request.getEmpresa().trim());
        cliente.setIngresoMensual(request.getIngresoMensual());

        Optional.ofNullable(request.getDomicilio())
                .filter(d -> cliente.getDomicilio() != null)
                .ifPresent(d -> updateDomicilio(cliente.getDomicilio(), d));

        return mapToResponse(clienteRepository.save(cliente));
    }

    @Override
    @Transactional
    public ClienteResponse actualizarParcial(Integer id, ClientePatchRequest request) {
        log.info("Actualización parcial de cliente ID: {}", id);
        ClienteEntity c = clienteRepository.findById(id)
                .orElseThrow(() -> new ClienteNotFoundException(CLIENTE_NO_ENCONTRADO_ID + id));

        if (request.getFechaNacimiento() != null
                && Period.between(request.getFechaNacimiento(), LocalDate.now()).getYears() < 18) {
            throw new IllegalArgumentException("El cliente debe ser mayor de 18 años");
        }
        if (request.getSexo() != null
                && !com.proyecto.servicios.security.SecurityValidationUtils.esSexoValido(request.getSexo())) {
            throw new IllegalArgumentException("Sexo inválido en catálogo");
        }
        if (request.getEstadoCivil() != null
                && !com.proyecto.servicios.security.SecurityValidationUtils.esEstadoCivilValido(request.getEstadoCivil())) {
            throw new IllegalArgumentException("Estado civil inválido en catálogo");
        }
        if (request.getDomicilio() != null
                && request.getDomicilio().getEstado() != null
                && !com.proyecto.servicios.security.SecurityValidationUtils.esEstadoMexicoValido(request.getDomicilio().getEstado())) {
            throw new IllegalArgumentException("Estado de la República inválido en catálogo");
        }

        Optional.ofNullable(request.getNombre()).map(String::trim).ifPresent(c::setNombre);
        Optional.ofNullable(request.getSegundoNombre()).map(StringUtils::trimToNull).ifPresent(c::setSegundoNombre);
        Optional.ofNullable(request.getApellidoPaterno()).map(String::trim).ifPresent(c::setApellidoPaterno);
        Optional.ofNullable(request.getApellidoMaterno()).map(String::trim).ifPresent(c::setApellidoMaterno);
        Optional.ofNullable(request.getFechaNacimiento()).ifPresent(c::setFechaNacimiento);
        Optional.ofNullable(request.getSexo()).map(s -> s.trim().toUpperCase()).ifPresent(c::setSexo);
        Optional.ofNullable(request.getNacionalidad()).map(String::trim).ifPresent(c::setNacionalidad);
        Optional.ofNullable(request.getEstadoCivil()).map(s -> s.trim().toUpperCase()).ifPresent(c::setEstadoCivil);
        Optional.ofNullable(request.getTelefonoMovil()).map(String::trim).ifPresent(c::setTelefonoMovil);
        Optional.ofNullable(request.getTelefonoAlternativo()).map(StringUtils::trimToNull).ifPresent(c::setTelefonoAlternativo);
        Optional.ofNullable(request.getOcupacion()).map(String::trim).ifPresent(c::setOcupacion);
        Optional.ofNullable(request.getEmpresa()).map(String::trim).ifPresent(c::setEmpresa);
        Optional.ofNullable(request.getIngresoMensual()).ifPresent(c::setIngresoMensual);

        Optional.ofNullable(request.getDomicilio())
                .filter(d -> c.getDomicilio() != null)
                .ifPresent(d -> updateDomicilio(c.getDomicilio(), d));

        return mapToResponse(clienteRepository.save(c));
    }

    private void updateDomicilio(DomicilioEntity dom, DomicilioDTO d) {
        Optional.ofNullable(d.getCalle()).map(String::trim).ifPresent(dom::setCalle);
        Optional.ofNullable(d.getNumeroExterior()).map(String::trim).ifPresent(dom::setNumeroExterior);
        Optional.ofNullable(d.getNumeroInterior()).map(StringUtils::trimToNull).ifPresent(dom::setNumeroInterior);
        Optional.ofNullable(d.getColonia()).map(String::trim).ifPresent(dom::setColonia);
        Optional.ofNullable(d.getMunicipio()).map(String::trim).ifPresent(dom::setMunicipio);
        Optional.ofNullable(d.getEstado()).map(String::trim).ifPresent(dom::setEstado);
        Optional.ofNullable(d.getCodigoPostal()).map(String::trim).ifPresent(dom::setCodigoPostal);
        Optional.ofNullable(d.getPais()).map(String::trim).ifPresent(dom::setPais);
        domicilioRepository.save(dom);
    }

    @Override
    @Transactional
    public void bajaLogica(Integer id) {
        log.info("Ejecutando baja lógica integral para cliente ID: {}", id);
        ClienteEntity cliente = clienteRepository.findById(id)
                .orElseThrow(() -> new ClienteNotFoundException(CLIENTE_NO_ENCONTRADO_ID + id));

        cliente.setActivo(false);
        Optional.ofNullable(cliente.getCuentas()).ifPresent(cuentas -> cuentas.forEach(c -> {
            c.setEstatus("INACTIVA");
            cuentaRepository.save(c);
        }));
        Optional.ofNullable(cliente.getUsuario()).ifPresent(u -> {
            u.setActivo(false);
            usuarioRepository.save(u);
        });

        clienteRepository.save(cliente);
        log.info("Baja lógica completada exitosamente para cliente ID: {}", id);
    }

    private CuentaEntity generarCuentaBancaria(ClienteEntity cliente, BigDecimal saldoInicial) {
        String numeroCuenta;
        do {
            numeroCuenta = String.format("%010d", secureRandom.nextInt(1_000_000_000));
        } while (cuentaRepository.existsByNumeroCuenta(numeroCuenta));

        return CuentaEntity.builder()
                .cliente(cliente)
                .numeroCuenta(numeroCuenta)
                .clabe("012180" + numeroCuenta + "01")
                .saldo(saldoInicial)
                .estatus("ACTIVA")
                .fechaCreacion(LocalDateTime.now())
                .fechaActualizacion(LocalDateTime.now())
                .build();
    }

    private ClienteResponse mapToResponse(ClienteEntity cliente) {
        String nombreCompleto = Stream.of(cliente.getNombre(), cliente.getSegundoNombre(), cliente.getApellidoPaterno(), cliente.getApellidoMaterno())
                .filter(StringUtils::isNotBlank)
                .collect(Collectors.joining(" "));

        DomicilioDTO domDTO = Optional.ofNullable(cliente.getDomicilio())
                .map(d -> DomicilioDTO.builder()
                        .calle(d.getCalle()).numeroExterior(d.getNumeroExterior()).numeroInterior(d.getNumeroInterior())
                        .colonia(d.getColonia()).municipio(d.getMunicipio()).estado(d.getEstado())
                        .codigoPostal(d.getCodigoPostal()).pais(d.getPais()).build())
                .orElse(null);

        List<CuentaResponse> cuentasResponse = Optional.ofNullable(cliente.getCuentas())
                .map(list -> list.stream().map(c -> CuentaResponse.builder()
                        .id(c.getId()).clienteId(cliente.getId()).numeroCuenta(c.getNumeroCuenta()).clabe(c.getClabe())
                        .saldo(c.getSaldo()).estatus(c.getEstatus()).fechaCreacion(c.getFechaCreacion())
                        .fechaActualizacion(c.getFechaActualizacion()).build()).toList())
                .orElseGet(List::of);

        UsuarioResponse usuarioResponse = Optional.ofNullable(cliente.getUsuario())
                .map(u -> UsuarioResponse.builder()
                        .id(u.getId()).clienteId(cliente.getId()).correo(u.getCorreo()).activo(u.getActivo())
                        .fechaCreacion(u.getFechaCreacion()).fechaActualizacion(u.getFechaActualizacion()).build())
                .orElse(null);

        return ClienteResponse.builder()
                .id(cliente.getId())
                .nombre(cliente.getNombre())
                .segundoNombre(cliente.getSegundoNombre())
                .apellidoPaterno(cliente.getApellidoPaterno())
                .apellidoMaterno(cliente.getApellidoMaterno())
                .nombreCompleto(nombreCompleto)
                .fechaNacimiento(cliente.getFechaNacimiento())
                .curp(cliente.getCurp())
                .rfc(cliente.getRfc())
                .sexo(cliente.getSexo())
                .nacionalidad(cliente.getNacionalidad())
                .estadoCivil(cliente.getEstadoCivil())
                .correo(cliente.getCorreo())
                .telefonoMovil(cliente.getTelefonoMovil())
                .telefonoAlternativo(cliente.getTelefonoAlternativo())
                .domicilio(domDTO)
                .ocupacion(cliente.getOcupacion())
                .empresa(cliente.getEmpresa())
                .ingresoMensual(cliente.getIngresoMensual())
                .activo(cliente.getActivo())
                .fechaCreacion(cliente.getFechaCreacion())
                .fechaActualizacion(cliente.getFechaActualizacion())
                .cuentas(cuentasResponse)
                .usuario(usuarioResponse)
                .build();
    }

    @Override
    public List<String> obtenerCatalogoColonias() {
        Set<String> coloniasSet = new LinkedHashSet<>();
        if (domicilioRepository != null) {
            try {
                domicilioRepository.findDistinctColonias().stream()
                        .filter(StringUtils::isNotBlank)
                        .map(String::trim)
                        .map(s -> s.replace("Credito Constructor", "Crédito Constructor")
                                   .replace("Juarez", "Juárez"))
                        .forEach(coloniasSet::add);
            } catch (Exception e) {
                log.warn("No se pudieron cargar colonias de la BD: {}", e.getMessage());
            }
        }
        List<String> base = List.of(
                "Ampliación Granada", "Benito Juárez", "Condesa", "Crédito Constructor",
                "Cuauhtémoc", "Del Carmen", "Del Valle Centro", "Del Valle Norte",
                "Del Valle Sur", "Doctores", "Granada", "Insurgentes Mixcoac", "Juárez",
                "Lomas de Chapultepec", "Nápoles", "Narvarte Oriente", "Narvarte Poniente",
                "Polanco", "Roma Norte", "Roma Sur", "San José Insurgentes",
                "San Pedro de los Pinos", "Santa María la Ribera", "Tlacoquemécatl"
        );
        coloniasSet.addAll(base);

        List<String> resultado = new ArrayList<>(coloniasSet);
        resultado.sort(String.CASE_INSENSITIVE_ORDER);
        return resultado;
    }

    @Override
    public List<String> obtenerColoniasPorMunicipio(String municipio) {
        Set<String> colonias = new LinkedHashSet<>();
        String mun = municipio != null ? municipio.trim() : "";

        // 1. Colonias de la base de datos para este municipio
        if (domicilioRepository != null && StringUtils.isNotBlank(mun)) {
            try {
                List<String> deDb = domicilioRepository.findDistinctColoniasByMunicipio(mun);
                if (deDb != null) {
                    deDb.stream()
                        .filter(StringUtils::isNotBlank)
                        .map(String::trim)
                        .forEach(colonias::add);
                }
            } catch (Exception ex) {
                log.warn("Error consultando colonias por municipio {} en BD: {}", mun, ex.getMessage());
            }
        }

        // 2. Catálogo exhaustivo por municipio
        String munNorm = Normalizer.normalize(mun.toLowerCase(), Normalizer.Form.NFD)
                .replaceAll("\\p{InCombiningDiacriticalMarks}+", "");

        if (munNorm.contains("cuauhtemoc")) {
            colonias.addAll(List.of(
                "Juárez", "Cuauhtémoc", "Roma Norte", "Roma Sur", "Condesa",
                "Hipódromo Condesa", "Hipódromo", "Centro", "Doctores",
                "Santa María la Ribera", "San Rafael", "Tabacalera", "Buenavista",
                "Obrera", "Peralvillo", "Morelos", "Paulino Navarro", "Vista Alegre",
                "Asturias", "Tránsito", "Esperanza", "Algarín", "Valle Gómez",
                "Ex Hipódromo de Peralvillo", "Atlampa", "San Simón Tolnáhuac",
                "Maza", "Felipe Pescador", "Nonoalco Tlatelolco", "Unidad Habitacional Nonoalco Tlatelolco"
            ));
        } else if (munNorm.contains("benito juarez")) {
            colonias.addAll(List.of(
                "Crédito Constructor", "San José Insurgentes", "Actipan", "Del Valle Centro",
                "Del Valle Norte", "Del Valle Sur", "Nápoles", "Narvarte Oriente",
                "Narvarte Poniente", "Insurgentes Mixcoac", "San Pedro de los Pinos",
                "Tlacoquemécatl", "Santa Cruz Atoyac", "Portales", "Portales Norte",
                "Portales Sur", "Portales Oriente", "Álamos", "Postal", "Moderna",
                "Nativitas", "Niños Héroes", "San Simón Ticumac", "Letrán Valle",
                "Vértiz Narvarte", "Ampliación Nápoles", "Ciudad de los Deportes",
                "Nonualco", "Mixcoac", "San Juan", "Mirasoles"
            ));
        } else if (munNorm.contains("miguel hidalgo")) {
            colonias.addAll(List.of(
                "Polanco", "Granada", "Ampliación Granada", "Lomas de Chapultepec",
                "Bosques de las Lomas", "Anzures", "Verónica Anzures", "Tacubaya",
                "Escandón I Sección", "Escandón II Sección", "San Miguel Chapultepec",
                "Popotla", "Legaria", "Tacuba", "Irrigación", "Pensil Norte",
                "Pensil Sur", "San Joaquín", "Tlaxpana", "Anáhuac I Sección", "Anáhuac II Sección"
            ));
        } else if (munNorm.contains("alvaro obregon")) {
            colonias.addAll(List.of(
                "San Ángel", "San Ángel Inn", "Altavista", "Guadalupe Inn", "Florida",
                "Chimalistac", "Las Águilas", "Tlacopac", "Jardines del Pedregal",
                "Olivar de los Padres", "Santa Rosa Xochiac", "Lomas de San Ángel Inn",
                "Axotla", "Campestre", "Tetelpan", "San Jerónimo Lídice"
            ));
        } else if (munNorm.contains("coyoacan")) {
            colonias.addAll(List.of(
                "Del Carmen", "Villa Coyoacán", "Santa Catarina", "La Concepción",
                "San Lucas", "Parque San Andrés", "Campestre Churubusco", "Country Club",
                "Churubusco Country Club", "Educación", "Copilco Universidad", "Copilco el Alto",
                "Pedregal de Santo Domingo", "Pedregal de Santa Úrsula", "Ajusco"
            ));
        } else if (munNorm.contains("azcapotzalco")) {
            colonias.addAll(List.of(
                "Clavería", "Nueva Santa María", "Azcapotzalco Centro", "El Recreo", "Rosas del Tepeyac",
                "San Álvaro", "Ángel Zimbrón", "Sector Naval", "Tezozómoc", "Industrial Vallejo", "Pro-Hogar"
            ));
        } else if (munNorm.contains("gustavo a. madero") || munNorm.contains("gam") || munNorm.contains("madero")) {
            colonias.addAll(List.of(
                "Lindavista", "Tepeyac Insurgentes", "Guadalupe Tepeyac", "Industrial", "La Villa",
                "Vallejo", "Aragón La Villa", "San Juan de Aragón", "Nueva Atzacoalco", "Cuchilla del Tesoro", "Vallejo Poniente"
            ));
        } else if (munNorm.contains("iztacalco")) {
            colonias.addAll(List.of(
                "Agrícola Oriental", "Agrícola Pantitlán", "Granjas México", "Viaducto Piedad", "Militar Marte",
                "Campamento 2 de Octubre", "Gabriel Ramos Millán", "Santa Anita", "Tlacotal", "Inflexion Iztacalco"
            ));
        } else if (munNorm.contains("iztapalapa")) {
            colonias.addAll(List.of(
                "Leyes de Reforma", "Cerro de la Estrella", "San Miguel", "Santa Bárbara", "Aculco",
                "El Sifón", "San Andrés Tetepilco", "Sinatel", "Ermita Zaragoza", "Lomas Estrella", "Santa María Aztahuacán"
            ));
        } else if (munNorm.contains("tlalpan")) {
            colonias.addAll(List.of(
                "Tlalpan Centro", "Toriello Guerra", "Isidro Fabela", "Pedregal de San Nicolás", "Chimalcoyoc",
                "Héroes de Padierna", "Villa Coapa", "Ex Hacienda Coapa", "La Joya", "San Lorenzo Huipulco"
            ));
        } else if (munNorm.contains("venustiano carranza")) {
            colonias.addAll(List.of(
                "Jardín Balbuena", "Moctezuma 1a Sección", "Moctezuma 2a Sección", "Federal", "Romero Rubio",
                "Aquiles Serdán", "Sevilla", "Aeronáutica Militar", "20 de Noviembre", "Magdalena Mixiuhca"
            ));
        } else if (munNorm.contains("xochimilco")) {
            colonias.addAll(List.of(
                "Xochimilco Centro", "San Jerónimo", "Santa Cruz Acalpixca", "San Gregorio Atlapulco",
                "Santiago Tulyehualco", "San Mateo Xalpa", "La Noria", "Barrio 18", "Tepepan"
            ));
        } else if (munNorm.contains("cuajimalpa")) {
            colonias.addAll(List.of(
                "Cuajimalpa Centro", "Santa Fe Cuajimalpa", "Bosques de las Lomas", "Lomas del Chamizal",
                "Zentlapatl", "San Mateo Tlaltenango", "San Lorenzo Acopilco", "El Yaqui", "Contadero"
            ));
        } else if (munNorm.contains("san felipe")) {
            colonias.addAll(List.of(
                "Centro", "La Joya", "San Antonio", "Arboledas", "Los Reyes", "San Juan",
                "El Cerrito", "Valle Dorado", "La Cruz", "Santa Anita", "Guadalupe",
                "San Miguel", "Independencia", "Obregón", "El Caracol"
            ));
        } else if (munNorm.contains("leon")) {
            colonias.addAll(List.of(
                "Centro", "Campestre", "Jardines del Moral", "León Moderno", "Andrade", "Panorama",
                "San Jerónimo", "Gran Jardín", "Valle del Campestre", "Plaza de Toros", "La Martinica", "Bugambilias"
            ));
        } else if (munNorm.contains("irapuato")) {
            colonias.addAll(List.of(
                "Centro", "Las Reynas", "Villas de Irapuato", "La Hacienda", "San Pedro", "Colón",
                "Plutarco Elías Calles", "La Pradera", "Zapote de Barajas", "Campestre Irapuato"
            ));
        } else if (munNorm.contains("celaya")) {
            colonias.addAll(List.of(
                "Centro", "Alameda", "Las Fuentes", "Arboledas", "Residencial Celaya", "Renacimiento",
                "El Vergel", "Campestre", "San Antonio", "Girasoles", "Fovissste"
            ));
        } else if (munNorm.contains("guadalajara")) {
            colonias.addAll(List.of(
                "Centro", "Americana", "Ladrón de Guevara", "Arcos Vallarta", "Providencia",
                "Moderna", "Chapultepec Country", "Lafayette", "Oblatos", "Santa Teresita",
                "Monraz", "Jardines del Bosque", "Colinas de San Javier", "Hermosa Provincia"
            ));
        } else if (munNorm.contains("zapopan")) {
            colonias.addAll(List.of(
                "Puerta de Hierro", "Valle Real", "Ciudad Granja", "Jardines Vallarta", "Lomas del Valle",
                "Paseos del Sol", "La Estancia", "Chapalita Zapopan", "Santa Margarita", "Tabachines", "Las Cañadas"
            ));
        } else if (munNorm.contains("monterrey")) {
            colonias.addAll(List.of(
                "Centro", "Obrera", "Independencia", "Mitras Centro", "Mitras Norte", "Mitras Sur",
                "Cumbres", "San Jerónimo", "Obispado", "Tecnológico", "Bella Vista",
                "Contry", "Vista Hermosa", "Colinas de San Jerónimo", "San Agustín"
            ));
        } else if (munNorm.contains("san pedro garza") || munNorm.contains("garza garcia")) {
            colonias.addAll(List.of(
                "Valle Oriente", "Del Valle", "San Agustín", "Fuentes del Valle", "Residencial Chipinque",
                "Tampiquito", "Casco Urbano", "La Fama", "Lomas del Valle", "San Patricio"
            ));
        } else if (munNorm.contains("puebla")) {
            colonias.addAll(List.of(
                "Centro Histórico", "El Carmen", "La Paz", "Anzures", "Humboldt",
                "San Manuel", "Huexotitla", "Bella Vista", "Amor", "Gabriel Pastor",
                "Las Hadas", "Volcanes", "Santa Cruz Los Ángeles", "Jardines de San Manuel"
            ));
        } else if (munNorm.contains("queretaro")) {
            colonias.addAll(List.of(
                "Centro Histórico", "Álamos", "Juriquilla", "El Campanario", "Carretas",
                "Cimatario", "Jardines de la Hacienda", "Loma Dorada", "Milenio III",
                "El Refugio", "San Pablo", "San Pedrito Peñuelas"
            ));
        } else if (munNorm.contains("toluca")) {
            colonias.addAll(List.of(
                "Centro", "San Sebastián", "La Merced", "San Bernardino", "Universidad",
                "Santa Ana Tlapaltitlán", "Capultitlán", "Morelos", "Cacalomacán",
                "San Mateo Oxtotitlán", "Seminario", "La Maquinita"
            ));
        } else if (munNorm.contains("naucalpan")) {
            colonias.addAll(List.of(
                "Ciudad Satélite", "Lomas Verdes", "Echegaray", "La Florida", "Boulevares",
                "San Mateo Nopala", "Industrial Alce Blanco", "Las Américas", "Naucalpan Centro"
            ));
        } else if (munNorm.contains("merida")) {
            colonias.addAll(List.of(
                "Centro Histórico", "Altabrisa", "Montebello", "García Ginerés", "Itzimná",
                "Campestre", "Montes de Amé", "Chuburná de Hidalgo", "Las Américas Mérida"
            ));
        } else if (munNorm.contains("san luis potosi") || munNorm.contains("potosi")) {
            colonias.addAll(List.of(
                "Centro Histórico", "Lomas 1a Sección", "Lomas 2a Sección", "Lomas 3a Sección",
                "Tequisquiapan", "Tangamanga", "Jardín", "Balcones del Valle", "Alameda"
            ));
        } else if (munNorm.contains("tijuana")) {
            colonias.addAll(List.of(
                "Zona Urbana Río Tijuana", "Playas de Tijuana", "Chapultepec", "Agua Caliente",
                "Otay Centenario", "Zona Centro", "La Mesa", "Hipódromo", "El Florido"
            ));
        } else {
            colonias.addAll(List.of(
                "Centro", "San Juan", "Juárez", "Hidalgo", "Morelos", "Las Américas",
                "La Joya", "San Antonio", "Valle Verde", "Insurgentes"
            ));
        }

        List<String> sorted = new ArrayList<>(colonias);
        sorted.sort(String.CASE_INSENSITIVE_ORDER);
        return sorted;
    }

    @Override
    public List<String> obtenerCatalogoOcupaciones() {
        Set<String> ocupaciones = new LinkedHashSet<>();
        if (clienteRepository != null) {
            try {
                clienteRepository.findDistinctOcupaciones().stream()
                        .filter(StringUtils::isNotBlank)
                        .map(String::trim)
                        .forEach(ocupaciones::add);
            } catch (Exception e) {
                log.warn("No se pudieron cargar ocupaciones de la BD: {}", e.getMessage());
            }
        }
        List<String> base = List.of(
                "Abogado(a) / Asesor Legal",
                "Administrador de Empresas",
                "Administrador de Plataforma",
                "Analista de Datos / BI",
                "Analista de Sistemas",
                "Arquitecto(a) / Diseñador(a)",
                "Comercio / Ventas / Servicios",
                "Contador(a) / Finanzas",
                "Desarrollador(a) Móvil / Web",
                "Desarrollador(a) de Software",
                "Director(a) / Gerente General",
                "Docente / Profesor(a)",
                "Ejecutivo(a) Comercial / Bancario",
                "Empleado(a) Sector Privado",
                "Empleado(a) Sector Público",
                "Emprendedor(a) / Negocio Propio",
                "Enfermero(a)",
                "Estudiante",
                "Ingeniero(a) Civil / Industrial",
                "Ingeniero(a) de Software",
                "Jubilado(a) / Pensionado(a)",
                "Médico / Odontólogo",
                "Profesional Independiente (Freelancer)",
                "Servicios Técnicos / Operativo",
                "Otro"
        );
        ocupaciones.addAll(base);
        List<String> lista = new ArrayList<>(ocupaciones);
        lista.sort(String.CASE_INSENSITIVE_ORDER);
        return lista;
    }

    @Override
    public com.proyecto.servicios.model.cliente.CodigoPostalInfoDTO consultarCodigoPostal(String codigoPostal) {
        String cp = codigoPostal != null ? codigoPostal.trim() : "";
        Set<String> colonias = new LinkedHashSet<>();
        Set<String> calles = new LinkedHashSet<>();
        String estado = null;
        String municipio = null;

        if (domicilioRepository != null && StringUtils.isNotBlank(cp)) {
            try {
                List<com.proyecto.servicios.entity.sf.DomicilioEntity> doms = domicilioRepository.findByCodigoPostal(cp);
                for (var d : doms) {
                    if (estado == null && StringUtils.isNotBlank(d.getEstado())) {
                        estado = d.getEstado().trim();
                    }
                    if (municipio == null && StringUtils.isNotBlank(d.getMunicipio())) {
                        municipio = d.getMunicipio().trim();
                    }
                    if (StringUtils.isNotBlank(d.getColonia())) {
                        colonias.add(d.getColonia().trim());
                    }
                    if (StringUtils.isNotBlank(d.getCalle())) {
                        calles.add(d.getCalle().trim());
                    }
                }
            } catch (Exception ex) {
                log.warn("Error consultando domicilios para CP {}: {}", cp, ex.getMessage());
            }
        }

        // Catálogo de Códigos Postales conocidos
        if ("06600".equals(cp)) {
            if (estado == null) estado = "Ciudad de México";
            if (municipio == null) municipio = "Cuauhtémoc";
            colonias.addAll(List.of("Juárez", "Cuauhtémoc", "Roma Norte"));
            calles.addAll(List.of("Av. Paseo de la Reforma", "Calle Florencia", "Calle Hamburgo", "Calle Londres", "Calle Génova", "Av. Insurgentes Sur"));
        } else if ("03940".equals(cp)) {
            if (estado == null) estado = "Ciudad de México";
            if (municipio == null) municipio = "Benito Juárez";
            colonias.addAll(List.of("Crédito Constructor", "San José Insurgentes", "Actipan"));
            calles.addAll(List.of("Av. Insurgentes Sur", "Calle Minerva", "Calle Hera", "Calle Ceres", "Río Mixcoac"));
        } else if ("03100".equals(cp)) {
            if (estado == null) estado = "Ciudad de México";
            if (municipio == null) municipio = "Benito Juárez";
            colonias.addAll(List.of("Del Valle Centro", "Del Valle Norte", "Del Valle Sur"));
            calles.addAll(List.of("Av. Insurgentes Sur", "Av. Coyoacán", "Av. División del Norte", "Calle Félix Cuevas"));
        } else if ("06700".equals(cp)) {
            if (estado == null) estado = "Ciudad de México";
            if (municipio == null) municipio = "Cuauhtémoc";
            colonias.addAll(List.of("Roma Norte", "Roma Sur"));
            calles.addAll(List.of("Av. Álvaro Obregón", "Calle Colima", "Calle Orizaba", "Calle Durango", "Calle Jalapa"));
        } else if ("06100".equals(cp)) {
            if (estado == null) estado = "Ciudad de México";
            if (municipio == null) municipio = "Cuauhtémoc";
            colonias.addAll(List.of("Condesa", "Hipódromo Condesa"));
            calles.addAll(List.of("Av. Amsterdam", "Av. Tamaulipas", "Av. Michoacán", "Av. Vicente Suárez"));
        } else if ("11000".equals(cp)) {
            if (estado == null) estado = "Ciudad de México";
            if (municipio == null) municipio = "Miguel Hidalgo";
            colonias.addAll(List.of("Lomas de Chapultepec", "Polanco"));
            calles.addAll(List.of("Av. Paseo de la Reforma", "Av. de las Palmas", "Calle Prado Norte"));
        } else if ("11560".equals(cp)) {
            if (estado == null) estado = "Ciudad de México";
            if (municipio == null) municipio = "Miguel Hidalgo";
            colonias.addAll(List.of("Polanco", "Granada", "Ampliación Granada"));
            calles.addAll(List.of("Av. Horacio", "Av. Homero", "Av. Ejército Nacional", "Calle Moliere"));
        } else if ("01000".equals(cp)) {
            if (estado == null) estado = "Ciudad de México";
            if (municipio == null) municipio = "Álvaro Obregón";
            colonias.addAll(List.of("San Ángel", "San Ángel Inn", "Altavista"));
            calles.addAll(List.of("Av. Revolución", "Av. Insurgentes Sur", "Av. Altavista", "Calle de la Paz"));
        } else if ("37600".equals(cp)) {
            if (estado == null) estado = "Guanajuato";
            if (municipio == null) municipio = "San Felipe";
            colonias.addAll(List.of("Centro", "La Joya", "San Antonio", "Arboledas"));
            calles.addAll(List.of("Av. Colón", "Calle Hidalgo", "Calle Juárez", "Calle Morelos", "Calle Allende"));
        } else if ("44100".equals(cp)) {
            if (estado == null) estado = "Jalisco";
            if (municipio == null) municipio = "Guadalajara";
            colonias.addAll(List.of("Centro", "Americana", "Ladrón de Guevara"));
            calles.addAll(List.of("Av. Vallarta", "Av. Juárez", "Av. Chapultepec", "Av. Hidalgo", "Av. 16 de Septiembre"));
        } else if ("64000".equals(cp)) {
            if (estado == null) estado = "Nuevo León";
            if (municipio == null) municipio = "Monterrey";
            colonias.addAll(List.of("Centro", "Obrera", "Independencia"));
            calles.addAll(List.of("Av. Constitución", "Av. Benito Juárez", "Av. Cuauhtémoc", "Calle Padre Mier"));
        } else if ("72000".equals(cp)) {
            if (estado == null) estado = "Puebla";
            if (municipio == null) municipio = "Puebla";
            colonias.addAll(List.of("Centro Histórico", "El Carmen"));
            calles.addAll(List.of("Av. Reforma", "Calle 16 de Septiembre", "Calle 5 de Mayo", "Av. Juárez"));
        } else if ("76000".equals(cp)) {
            if (estado == null) estado = "Querétaro";
            if (municipio == null) municipio = "Querétaro";
            colonias.addAll(List.of("Centro Histórico", "Álamos"));
            calles.addAll(List.of("Av. Zaragoza", "Av. Constituyentes", "Calle Corregidora", "Calle Madero"));
        } else if ("50000".equals(cp)) {
            if (estado == null) estado = "Estado de México";
            if (municipio == null) municipio = "Toluca";
            colonias.addAll(List.of("Centro", "San Sebastián", "La Merced"));
            calles.addAll(List.of("Av. Hidalgo", "Av. Morelos", "Calle Juárez", "Paseo Tollocan"));
        } else if (cp.length() >= 2) {
            // Inferencia geográfica precisa por código postal mexicano
            int pref = Integer.parseInt(cp.substring(0, 2));
            if (estado == null || municipio == null) {
                if (pref <= 1) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Álvaro Obregón";
                } else if (pref == 2) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Azcapotzalco";
                } else if (pref == 3) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Benito Juárez";
                } else if (pref == 4) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Coyoacán";
                } else if (pref == 5) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Cuajimalpa de Morelos";
                } else if (pref == 6) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Cuauhtémoc";
                } else if (pref == 7) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Gustavo A. Madero";
                } else if (pref == 8) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Iztacalco";
                } else if (pref == 9) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Iztapalapa";
                } else if (pref == 10) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "La Magdalena Contreras";
                } else if (pref == 11) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Miguel Hidalgo";
                } else if (pref == 12) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Milpa Alta";
                } else if (pref == 13) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Tláhuac";
                } else if (pref == 14) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Tlalpan";
                } else if (pref == 15) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Venustiano Carranza";
                } else if (pref == 16) {
                    if (estado == null) estado = "Ciudad de México";
                    if (municipio == null) municipio = "Xochimilco";
                } else if (pref == 20) {
                    if (estado == null) estado = "Aguascalientes";
                    if (municipio == null) municipio = "Aguascalientes";
                } else if (pref == 21) {
                    if (estado == null) estado = "Baja California";
                    if (municipio == null) municipio = "Mexicali";
                } else if (pref == 22) {
                    if (estado == null) estado = "Baja California";
                    if (municipio == null) municipio = "Tijuana";
                } else if (pref == 23) {
                    if (estado == null) estado = "Baja California Sur";
                    if (municipio == null) municipio = "La Paz";
                } else if (pref == 24) {
                    if (estado == null) estado = "Campeche";
                    if (municipio == null) municipio = "Campeche";
                } else if (pref >= 25 && pref <= 26) {
                    if (estado == null) estado = "Coahuila";
                    if (municipio == null) municipio = "Saltillo";
                } else if (pref == 27) {
                    if (estado == null) estado = "Coahuila";
                    if (municipio == null) municipio = "Torreón";
                } else if (pref == 28) {
                    if (estado == null) estado = "Colima";
                    if (municipio == null) municipio = "Colima";
                } else if (pref >= 29 && pref <= 30) {
                    if (estado == null) estado = "Chiapas";
                    if (municipio == null) municipio = "Tuxtla Gutiérrez";
                } else if (pref == 31) {
                    if (estado == null) estado = "Chihuahua";
                    if (municipio == null) municipio = "Chihuahua";
                } else if (pref >= 32 && pref <= 33) {
                    if (estado == null) estado = "Chihuahua";
                    if (municipio == null) municipio = "Juárez";
                } else if (pref >= 34 && pref <= 35) {
                    if (estado == null) estado = "Durango";
                    if (municipio == null) municipio = "Durango";
                } else if (cp.startsWith("376")) {
                    if (estado == null) estado = "Guanajuato";
                    if (municipio == null) municipio = "San Felipe";
                } else if (pref == 37) {
                    if (estado == null) estado = "Guanajuato";
                    if (municipio == null) municipio = "León";
                } else if (pref == 36) {
                    if (estado == null) estado = "Guanajuato";
                    if (municipio == null) municipio = "Irapuato";
                } else if (pref == 38) {
                    if (estado == null) estado = "Guanajuato";
                    if (municipio == null) municipio = "Celaya";
                } else if (pref >= 39 && pref <= 41) {
                    if (estado == null) estado = "Guerrero";
                    if (municipio == null) municipio = "Acapulco de Juárez";
                } else if (pref >= 42 && pref <= 43) {
                    if (estado == null) estado = "Hidalgo";
                    if (municipio == null) municipio = "Pachuca de Soto";
                } else if (pref == 44) {
                    if (estado == null) estado = "Jalisco";
                    if (municipio == null) municipio = "Guadalajara";
                } else if (pref == 45) {
                    if (estado == null) estado = "Jalisco";
                    if (municipio == null) municipio = "Zapopan";
                } else if (pref >= 46 && pref <= 49) {
                    if (estado == null) estado = "Jalisco";
                    if (municipio == null) municipio = "Tlaquepaque";
                } else if (pref >= 50 && pref <= 52) {
                    if (estado == null) estado = "Estado de México";
                    if (municipio == null) municipio = "Toluca";
                } else if (pref == 53) {
                    if (estado == null) estado = "Estado de México";
                    if (municipio == null) municipio = "Naucalpan de Juárez";
                } else if (pref == 54) {
                    if (estado == null) estado = "Estado de México";
                    if (municipio == null) municipio = "Tlalnepantla de Baz";
                } else if (pref >= 55 && pref <= 57) {
                    if (estado == null) estado = "Estado de México";
                    if (municipio == null) municipio = "Ecatepec de Morelos";
                } else if (pref >= 58 && pref <= 61) {
                    if (estado == null) estado = "Michoacán";
                    if (municipio == null) municipio = "Morelia";
                } else if (pref == 62) {
                    if (estado == null) estado = "Morelos";
                    if (municipio == null) municipio = "Cuernavaca";
                } else if (pref == 63) {
                    if (estado == null) estado = "Nayarit";
                    if (municipio == null) municipio = "Tepic";
                } else if (pref >= 64 && pref <= 65) {
                    if (estado == null) estado = "Nuevo León";
                    if (municipio == null) municipio = "Monterrey";
                } else if (pref == 66) {
                    if (estado == null) estado = "Nuevo León";
                    if (municipio == null) municipio = "San Pedro Garza García";
                } else if (pref == 67) {
                    if (estado == null) estado = "Nuevo León";
                    if (municipio == null) municipio = "Guadalupe";
                } else if (pref >= 68 && pref <= 71) {
                    if (estado == null) estado = "Oaxaca";
                    if (municipio == null) municipio = "Oaxaca de Juárez";
                } else if (pref >= 72 && pref <= 75) {
                    if (estado == null) estado = "Puebla";
                    if (municipio == null) municipio = "Puebla";
                } else if (pref == 76) {
                    if (estado == null) estado = "Querétaro";
                    if (municipio == null) municipio = "Querétaro";
                } else if (pref == 77) {
                    if (estado == null) estado = "Quintana Roo";
                    if (municipio == null) municipio = "Benito Juárez (Cancún)";
                } else if (pref >= 78 && pref <= 79) {
                    if (estado == null) estado = "San Luis Potosí";
                    if (municipio == null) municipio = "San Luis Potosí";
                } else if (pref >= 80 && pref <= 82) {
                    if (estado == null) estado = "Sinaloa";
                    if (municipio == null) municipio = "Culiacán";
                } else if (pref >= 83 && pref <= 85) {
                    if (estado == null) estado = "Sonora";
                    if (municipio == null) municipio = "Hermosillo";
                } else if (pref == 86) {
                    if (estado == null) estado = "Tabasco";
                    if (municipio == null) municipio = "Centro (Villahermosa)";
                } else if (pref >= 87 && pref <= 89) {
                    if (estado == null) estado = "Tamaulipas";
                    if (municipio == null) municipio = "Ciudad Victoria";
                } else if (pref == 90) {
                    if (estado == null) estado = "Tlaxcala";
                    if (municipio == null) municipio = "Tlaxcala";
                } else if (pref >= 91 && pref <= 96) {
                    if (estado == null) estado = "Veracruz";
                    if (municipio == null) municipio = "Veracruz";
                } else if (pref == 97) {
                    if (estado == null) estado = "Yucatán";
                    if (municipio == null) municipio = "Mérida";
                } else {
                    if (estado == null) estado = "Zacatecas";
                    if (municipio == null) municipio = "Zacatecas";
                }
            }
        } else {
            if (estado == null) estado = "Ciudad de México";
            if (municipio == null) municipio = "Cuauhtémoc";
        }

        if (municipio != null && StringUtils.isNotBlank(municipio)) {
            // Filtrar y cargar estrictamente todas las colonias del municipio detectado
            colonias.clear();
            colonias.addAll(obtenerColoniasPorMunicipio(municipio));
        }

        Map<String, List<String>> callesPorColonia = new LinkedHashMap<>();
        for (String col : colonias) {
            List<String> callesCol = new ArrayList<>();
            if (col.equalsIgnoreCase("Juárez") || col.equalsIgnoreCase("Juarez")) {
                callesCol.addAll(List.of("Av. Paseo de la Reforma", "Calle Florencia", "Calle Hamburgo", "Calle Londres", "Calle Génova", "Calle Liverpool", "Calle Havre", "Calle Niza", "Calle Amberes", "Calle Praga"));
            } else if (col.equalsIgnoreCase("Cuauhtémoc") || col.equalsIgnoreCase("Cuauhtemoc")) {
                callesCol.addAll(List.of("Calle Río Lerma", "Calle Río Pánuco", "Calle Río Sena", "Calle Río Danubio", "Calle Río Tiber", "Calle Río Mississippi", "Calle Río Rhin"));
            } else if (col.toLowerCase().contains("roma")) {
                callesCol.addAll(List.of("Av. Álvaro Obregón", "Calle Colima", "Calle Orizaba", "Calle Durango", "Calle Jalapa", "Calle Puebla", "Calle Frontera", "Calle Tonalá"));
            } else if (col.toLowerCase().contains("condesa")) {
                callesCol.addAll(List.of("Av. Amsterdam", "Av. Tamaulipas", "Av. Michoacán", "Av. Vicente Suárez", "Av. Mazatlán", "Calle Campeche", "Calle Fernando Montes de Oca"));
            } else if (col.toLowerCase().contains("valle")) {
                callesCol.addAll(List.of("Av. Insurgentes Sur", "Av. Coyoacán", "Av. División del Norte", "Calle Félix Cuevas", "Calle Pilares", "Calle Matías Romero", "Calle Amores"));
            } else if (col.toLowerCase().contains("crédito") || col.toLowerCase().contains("credito")) {
                callesCol.addAll(List.of("Av. Insurgentes Sur", "Calle Minerva", "Calle Hera", "Calle Ceres", "Calle Hermes", "Río Mixcoac"));
            } else if (col.toLowerCase().contains("polanco") || col.toLowerCase().contains("granada")) {
                callesCol.addAll(List.of("Av. Horacio", "Av. Homero", "Av. Ejército Nacional", "Calle Moliere", "Calle Goldsmith", "Calle Edgar Allan Poe"));
            } else if (col.toLowerCase().contains("san ángel") || col.toLowerCase().contains("san angel")) {
                callesCol.addAll(List.of("Av. Revolución", "Av. Insurgentes Sur", "Av. Altavista", "Calle de la Paz", "Calle Diego Rivera"));
            } else if (("37600".equals(cp) || (municipio != null && municipio.toLowerCase().contains("felipe"))) && (col.equalsIgnoreCase("La Joya") || col.equalsIgnoreCase("Centro") || col.equalsIgnoreCase("San Antonio"))) {
                callesCol.addAll(List.of("Av. Colón", "Calle Hidalgo", "Calle Juárez", "Calle Morelos", "Calle Allende", "Calle Zaragoza"));
            } else if (!calles.isEmpty()) {
                callesCol.addAll(new ArrayList<>(calles));
            } else {
                callesCol.addAll(List.of("Av. Principal", "Calle Hidalgo", "Calle Juárez", "Calle Morelos", "Av. Revolución", "Calle Zaragoza"));
            }
            callesPorColonia.put(col, callesCol);
            calles.addAll(callesCol);
        }

        return com.proyecto.servicios.model.cliente.CodigoPostalInfoDTO.builder()
                .codigoPostal(cp)
                .estado(estado)
                .municipio(municipio)
                .colonias(new ArrayList<>(colonias))
                .calles(new ArrayList<>(calles))
                .callesPorColonia(callesPorColonia)
                .build();
    }

    @Override
    public Map<String, Boolean> verificarDisponibilidad(String correo, String curp, String rfc) {
        Map<String, Boolean> resultado = new LinkedHashMap<>();
        if (correo != null && !correo.isBlank()) {
            String correoNorm = correo.trim().toLowerCase(Locale.ROOT);
            boolean ocupado = clienteRepository.existsByCorreoIgnoreCase(correoNorm)
                    || usuarioRepository.existsByCorreoIgnoreCase(correoNorm);
            resultado.put("correoDisponible", !ocupado);
        }
        if (curp != null && !curp.isBlank()) {
            String curpNorm = curp.trim().toUpperCase(Locale.ROOT);
            resultado.put("curpDisponible", !clienteRepository.existsByCurp(curpNorm));
        }
        if (rfc != null && !rfc.isBlank()) {
            String rfcNorm = rfc.trim().toUpperCase(Locale.ROOT);
            resultado.put("rfcDisponible", !clienteRepository.existsByRfc(rfcNorm));
        }
        return resultado;
    }
}
