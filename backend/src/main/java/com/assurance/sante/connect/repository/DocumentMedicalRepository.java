package com.assurance.sante.connect.repository;

import com.assurance.sante.connect.entity.DocumentMedical;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.UUID;

import java.util.List;
import java.util.UUID;

public interface DocumentMedicalRepository extends JpaRepository<DocumentMedical, UUID> {
    List<DocumentMedical> findByAssureId(UUID assureId);
    List<DocumentMedical> findByConsultationId(UUID consultationId);
    List<DocumentMedical> findByUploadedById(UUID userId);
}
