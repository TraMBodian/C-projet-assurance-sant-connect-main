package com.assurance.sante.connect.repository;

import com.assurance.sante.connect.entity.PaiementPrime;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface PaiementPrimeRepository extends JpaRepository<PaiementPrime, UUID> {
    Optional<PaiementPrime> findByNumero(String numero);
    List<PaiementPrime> findByPoliceIdOrderByDateEcheanceDesc(UUID policeId);
    List<PaiementPrime> findByAssureIdOrderByDateEcheanceDesc(UUID assureId);
    List<PaiementPrime> findByStatutOrderByDateEcheanceAsc(PaiementPrime.StatutPaiement statut);
    List<PaiementPrime> findAllByOrderByDateEcheanceDesc();
}
