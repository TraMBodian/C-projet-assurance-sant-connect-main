package com.assurance.sante.connect.repository;

import com.assurance.sante.connect.entity.PatientProviderAssignment;
import com.assurance.sante.connect.entity.PatientProviderAssignment.AssignmentStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import java.util.UUID;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface PatientProviderAssignmentRepository extends JpaRepository<PatientProviderAssignment, UUID> {

    boolean existsByPrestataireIdAndAssureIdAndStatus(UUID prestataireId, UUID assureId, AssignmentStatus status);

    Optional<PatientProviderAssignment> findByPrestataireIdAndAssureId(UUID prestataireId, UUID assureId);

    List<PatientProviderAssignment> findByPrestataireIdAndStatus(UUID prestataireId, AssignmentStatus status);

    List<PatientProviderAssignment> findByAssureIdAndStatus(UUID assureId, AssignmentStatus status);

    List<PatientProviderAssignment> findByPrestataireId(UUID prestataireId);

    List<PatientProviderAssignment> findByAssureId(UUID assureId);
}
