package com.assurance.sante.connect.dto;

import jakarta.validation.constraints.NotNull;
import lombok.Data;
import java.util.UUID;

@Data
public class FournirLignePrestationRequest {

    @NotNull
    private UUID prestataireId;

    private UUID prescriptionId;
}
