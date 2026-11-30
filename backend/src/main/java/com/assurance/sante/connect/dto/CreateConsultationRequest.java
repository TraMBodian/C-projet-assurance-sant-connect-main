package com.assurance.sante.connect.dto;

import jakarta.validation.constraints.NotNull;
import lombok.Data;
import java.util.UUID;

import java.time.LocalDateTime;
import java.util.UUID;

@Data
public class CreateConsultationRequest {

    @NotNull(message = "L'assuré est requis")
    private UUID assureId;

    @NotNull(message = "Le prestataire est requis")
    private UUID prestataireId;

    private String motif;

    private String diagnostic;

    private LocalDateTime dateConsultation;

    private String statut;

    private String motifAnnulation;
}
