package com.assurance.sante.connect.repository;

import com.assurance.sante.connect.entity.Consultation;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import java.util.UUID;

@Repository
public interface ConsultationRepository extends JpaRepository<Consultation, UUID> {
    java.util.List<Consultation> findByPrestataireId(UUID prestataireId);
    java.util.List<Consultation> findByAssureId(UUID assureId);
    long countByPrestataireId(UUID prestataireId);
}
