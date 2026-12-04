package com.proyecto.servicios.repositorys.mongo;

import com.proyecto.servicios.entity.gestopago.CatalogoProducto;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface CatalogoProductoRepository extends MongoRepository<CatalogoProducto, String> {

    List<CatalogoProducto> findAllByOrderByServicioAscNombreProductoAsc();
}
