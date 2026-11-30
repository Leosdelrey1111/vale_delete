package com.proyecto.servicios.repositorys.sf;

import com.proyecto.servicios.entity.sf.DomicilioEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface DomicilioRepository extends JpaRepository<DomicilioEntity, Integer> {

    Optional<DomicilioEntity> findByClienteId(Integer clienteId);

    List<DomicilioEntity> findByCodigoPostal(String codigoPostal);

    @Query("SELECT DISTINCT d.colonia FROM DomicilioEntity d WHERE d.colonia IS NOT NULL AND TRIM(d.colonia) != '' ORDER BY d.colonia ASC")
    List<String> findDistinctColonias();

    @Query("SELECT DISTINCT d.colonia FROM DomicilioEntity d WHERE LOWER(TRIM(d.municipio)) = LOWER(TRIM(:municipio)) AND d.colonia IS NOT NULL AND TRIM(d.colonia) != '' ORDER BY d.colonia ASC")
    List<String> findDistinctColoniasByMunicipio(@org.springframework.data.repository.query.Param("municipio") String municipio);
}
