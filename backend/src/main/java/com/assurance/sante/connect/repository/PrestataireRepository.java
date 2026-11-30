package com.assurance.sante.connect.repository;

import com.assurance.sante.connect.entity.Prestataire;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface PrestataireRepository extends JpaRepository<Prestataire, UUID> {
    Optional<Prestataire> findByNumero(String numero);
    Optional<Prestataire> findFirstByEmail(String email);
    Optional<Prestataire> findByUserId(UUID userId);
    boolean existsByNumero(String numero);
}
