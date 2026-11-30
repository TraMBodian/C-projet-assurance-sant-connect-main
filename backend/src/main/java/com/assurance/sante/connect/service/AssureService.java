package com.assurance.sante.connect.service;

import com.assurance.sante.connect.dto.AssureDto;
import com.assurance.sante.connect.entity.Assure;
import com.assurance.sante.connect.repository.AssureRepository;
import com.assurance.sante.connect.repository.PoliceRepository;
import com.assurance.sante.connect.exception.ResourceNotFoundException;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;
import java.util.stream.Collectors;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class AssureService {

    private final AssureRepository assureRepository;
    private final PoliceRepository policeRepository;

    public List<AssureDto> getAllAssures() {
        return assureRepository.findAll().stream()
            .map(AssureDto::fromEntity)
            .collect(Collectors.toList());
    }

    public Page<AssureDto> getAssuresPaginated(String search, String statut, String type, Pageable pageable) {
        String s = (search != null && !search.isBlank()) ? search.trim() : null;
        String st = (statut != null && !statut.isBlank()) ? statut.trim() : null;
        String tp = (type != null && !type.isBlank()) ? type.trim() : null;
        return assureRepository.findWithFilters(s, st, tp, pageable).map(AssureDto::fromEntity);
    }

    public AssureDto getAssureById(UUID id) {
        Assure assure = assureRepository.findById(id)
            .orElseThrow(() -> new ResourceNotFoundException("Assure not found with id: " + id));
        return AssureDto.fromEntity(assure);
    }

    public AssureDto createAssure(AssureDto assureDto) {
        if (assureDto.getNumero() == null || assureDto.getNumero().isBlank()) {
            throw new IllegalArgumentException("Le numéro d'assuré est requis");
        }

        assureRepository.findByNumero(assureDto.getNumero()).ifPresent(existing -> {
            throw new IllegalArgumentException("Un assuré avec ce numéro existe déjà");
        });

        Assure assure = Assure.builder()
            .numero(assureDto.getNumero())
            .nom(assureDto.getNom())
            .prenom(assureDto.getPrenom())
            .telephone(assureDto.getTelephone())
            .email(assureDto.getEmail())
            .statut(parseStatut(assureDto.getStatut()))
            .type(parseType(assureDto.getType()))
            .adresse(assureDto.getAdresse())
            .prime(assureDto.getPrime())
            .dateDebut(assureDto.getDateDebut())
            .dateFin(assureDto.getDateFin())
            .beneficiaires(assureDto.getBeneficiaires())
            .secteur(assureDto.getSecteur())
            .employes(assureDto.getEmployes())
            .assures(assureDto.getAssures())
            .dateNaissance(assureDto.getDateNaissance())
            .sexe(assureDto.getSexe())
            .pieceIdentite(assureDto.getPieceIdentite())
            .lien(assureDto.getLien())
            .dateAdhesion(assureDto.getDateAdhesion())
            .salaire(assureDto.getSalaire())
            .garantie(assureDto.getGarantie())
            .build();

        assure = assureRepository.save(assure);
        return AssureDto.fromEntity(assure);
    }

    public AssureDto updateAssure(UUID id, AssureDto assureDto) {
        Assure assure = assureRepository.findById(id)
            .orElseThrow(() -> new ResourceNotFoundException("Assure not found with id: " + id));

        if (assureDto.getNom() != null) assure.setNom(assureDto.getNom());
        if (assureDto.getPrenom() != null) assure.setPrenom(assureDto.getPrenom());
        if (assureDto.getTelephone() != null) assure.setTelephone(assureDto.getTelephone());
        if (assureDto.getEmail() != null) assure.setEmail(assureDto.getEmail());
        if (assureDto.getAdresse() != null) assure.setAdresse(assureDto.getAdresse());
        if (assureDto.getPrime() != null) assure.setPrime(assureDto.getPrime());
        if (assureDto.getDateDebut() != null) assure.setDateDebut(assureDto.getDateDebut());
        if (assureDto.getDateFin() != null) assure.setDateFin(assureDto.getDateFin());
        if (assureDto.getBeneficiaires() != null) assure.setBeneficiaires(assureDto.getBeneficiaires());
        if (assureDto.getSecteur() != null)      assure.setSecteur(assureDto.getSecteur());
        if (assureDto.getEmployes() != null)     assure.setEmployes(assureDto.getEmployes());
        if (assureDto.getAssures() != null)      assure.setAssures(assureDto.getAssures());
        if (assureDto.getDateNaissance() != null) assure.setDateNaissance(assureDto.getDateNaissance());
        if (assureDto.getSexe() != null)          assure.setSexe(assureDto.getSexe());
        if (assureDto.getPieceIdentite() != null) assure.setPieceIdentite(assureDto.getPieceIdentite());
        if (assureDto.getLien() != null)          assure.setLien(assureDto.getLien());
        if (assureDto.getDateAdhesion() != null)  assure.setDateAdhesion(assureDto.getDateAdhesion());
        if (assureDto.getSalaire() != null)       assure.setSalaire(assureDto.getSalaire());
        if (assureDto.getGarantie() != null)      assure.setGarantie(assureDto.getGarantie());

        assure = assureRepository.save(assure);
        return AssureDto.fromEntity(assure);
    }

    public AssureDto updatePhoto(UUID id, String photoDataUrl) {
        Assure assure = assureRepository.findById(id)
            .orElseThrow(() -> new ResourceNotFoundException("Assure not found with id: " + id));
        assure.setPhoto(photoDataUrl);
        return AssureDto.fromEntity(assureRepository.save(assure));
    }

    private Assure.AssureStatut parseStatut(String val) {
        if (val == null) return Assure.AssureStatut.ACTIF;
        try { return Assure.AssureStatut.valueOf(val.toUpperCase()); }
        catch (IllegalArgumentException e) { return Assure.AssureStatut.ACTIF; }
    }

    private Assure.AssureType parseType(String val) {
        if (val == null) return Assure.AssureType.FAMILLE;
        try { return Assure.AssureType.valueOf(val.toUpperCase()); }
        catch (IllegalArgumentException e) { return Assure.AssureType.FAMILLE; }
    }

    @Transactional
    public void deleteAssure(UUID id) {
        Assure assure = assureRepository.findById(id)
            .orElseThrow(() -> new ResourceNotFoundException("Assure not found with id: " + id));
        // Supprimer les polices liées avant de supprimer l'assuré (contrainte FK)
        policeRepository.deleteByAssure(assure);
        assureRepository.delete(assure);
    }
}
