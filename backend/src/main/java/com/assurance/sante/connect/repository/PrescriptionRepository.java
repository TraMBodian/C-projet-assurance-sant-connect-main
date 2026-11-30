package com.assurance.sante.connect.repository;

import com.assurance.sante.connect.entity.Prescription;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import java.util.List;
import java.util.UUID;

@Repository
public interface PrescriptionRepository extends JpaRepository<Prescription, UUID> {
    List<Prescription> findByConsultationAssureId(UUID assureId);
    List<Prescription> findByConsultationPrestataireId(UUID prestataireId);
}
