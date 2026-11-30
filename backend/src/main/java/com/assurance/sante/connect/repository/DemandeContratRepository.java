package com.assurance.sante.connect.repository;

import com.assurance.sante.connect.entity.DemandeContrat;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;

public interface DemandeContratRepository extends JpaRepository<DemandeContrat, UUID> {
    List<DemandeContrat> findByAssureEmailOrderByCreatedAtDesc(String email);
    List<DemandeContrat> findAllByOrderByCreatedAtDesc();
    List<DemandeContrat> findByStatutOrderByCreatedAtDesc(DemandeContrat.StatutDemande statut);
}
