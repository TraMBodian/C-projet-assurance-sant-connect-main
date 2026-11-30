package com.assurance.sante.connect.repository;

import com.assurance.sante.connect.entity.LignePrestation;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.stereotype.Repository;
import java.util.UUID;

import jakarta.persistence.LockModeType;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface LignePrestationRepository extends JpaRepository<LignePrestation, UUID> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<LignePrestation> findLockedById(UUID id);

    List<LignePrestation> findByPrestationId(UUID prestationId);
    long countByFourniParId(UUID fourniParId);
}
