package com.proyecto.servicios.repositorys.sf;

import com.proyecto.servicios.entity.sf.UsuarioEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface UsuarioRepository extends JpaRepository<UsuarioEntity, Integer>, JpaSpecificationExecutor<UsuarioEntity> {

    Optional<UsuarioEntity> findByCorreo(String correo);

    Optional<UsuarioEntity> findByClienteId(Integer clienteId);

    @org.springframework.data.jpa.repository.Lock(jakarta.persistence.LockModeType.PESSIMISTIC_WRITE)
    @org.springframework.data.jpa.repository.Query("SELECT u FROM UsuarioEntity u WHERE u.id = :id")
    Optional<UsuarioEntity> findByIdForUpdate(@org.springframework.data.repository.query.Param("id") Integer id);

    boolean existsByCorreo(String correo);

    boolean existsByCorreoIgnoreCase(String correo);

    List<UsuarioEntity> findByActivo(Boolean activo);
}
