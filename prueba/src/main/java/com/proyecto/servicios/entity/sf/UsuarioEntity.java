package com.proyecto.servicios.entity.sf;

import com.fasterxml.jackson.annotation.JsonBackReference;
import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.*;
import lombok.*;

import java.io.Serializable;
import java.time.LocalDateTime;

@Entity
@Table(name = "usuarios")
@Getter
@Setter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class UsuarioEntity implements Serializable {

    private static final long serialVersionUID = 1L;

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    @OneToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "cliente_id", nullable = false, unique = true)
    @JsonBackReference
    private ClienteEntity cliente;

    @Column(name = "correo", nullable = false, unique = true, length = 100)
    private String correo;

    @JsonIgnore
    @ToString.Exclude
    @Column(name = "password", nullable = false, length = 255)
    private String password;

    @JsonIgnore
    @ToString.Exclude
    @Column(name = "totp_secret", columnDefinition = "TEXT")
    private String totpSecretoCifrado;

    @JsonIgnore
    @Column(name = "totp_activado", nullable = false)
    @Builder.Default
    private Boolean totpEnrolado = false;

    @JsonIgnore
    @Transient
    private Long totpUltimoPaso;

    @JsonIgnore
    @ToString.Exclude
    @Transient
    private String codigosRespaldoHash;

    @Column(name = "rol", length = 30, nullable = false)
    @Builder.Default
    private String rol = "USER";

    @Column(name = "activo", nullable = false)
    @Builder.Default
    private Boolean activo = true;

    @Column(name = "fecha_creacion", nullable = false, updatable = false)
    @Builder.Default
    private LocalDateTime fechaCreacion = LocalDateTime.now();

    @Column(name = "fecha_actualizacion", nullable = false)
    @Builder.Default
    private LocalDateTime fechaActualizacion = LocalDateTime.now();

    @PreUpdate
    public void preUpdate() {
        this.fechaActualizacion = LocalDateTime.now();
    }
}
