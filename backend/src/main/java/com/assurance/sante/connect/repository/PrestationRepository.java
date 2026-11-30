package com.assurance.sante.connect.repository;

import com.assurance.sante.connect.entity.Prestation;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import java.util.UUID;

import java.util.List;
import java.util.UUID;

@Repository
public interface PrestationRepository extends JpaRepository<Prestation, UUID> {
    List<Prestation> findByType(Prestation.TypePrestation type);
    List<Prestation> findByTypeIn(List<Prestation.TypePrestation> types);
    List<Prestation> findByAssureId(UUID assureId);
    long countByPrestataireDemandeurId(UUID prestataireDemandeurId);
}
