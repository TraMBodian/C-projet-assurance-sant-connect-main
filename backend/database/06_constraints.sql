-- ============================================================
-- 06_constraints.sql — Contraintes CHECK, UNIQUE, FK explicites
-- Intégrité métier au niveau base de données
-- ============================================================

-- ============================================================
-- USERS
-- ============================================================
ALTER TABLE users
    ADD CONSTRAINT chk_users_email_format CHECK (email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    ADD CONSTRAINT chk_users_telephone_format CHECK (telephone IS NULL OR telephone ~ '^(\+33|0)[1-9](\d{8})$'),
    ADD CONSTRAINT chk_users_password_hash CHECK (char_length(password_hash) >= 60);

-- ============================================================
-- FAMILLES & GROUPES
-- ============================================================
ALTER TABLE familles_assurance
    ADD CONSTRAINT chk_familles_numero_format CHECK (numero ~ '^FAM-[0-9]{4}-[0-9]{6}$');

ALTER TABLE groupes_assurance
    ADD CONSTRAINT chk_groupes_numero_format CHECK (numero ~ '^GRP-[0-9]{4}-[0-9]{6}$'),
    ADD CONSTRAINT chk_groupes_siret_format CHECK (entreprise_siret IS NULL OR entreprise_siret ~ '^\d{14}$');

-- ============================================================
-- ASSURES
-- ============================================================
ALTER TABLE assures
    ADD CONSTRAINT chk_assures_numero_format CHECK (numero ~ '^ASS-[0-9]{4}-[0-9]{6}$'),
    ADD CONSTRAINT chk_assures_email_format CHECK (email IS NULL OR email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    ADD CONSTRAINT chk_assures_telephone_format CHECK (telephone IS NULL OR telephone ~ '^(\+33|0)[1-9](\d{8})$'),
    ADD CONSTRAINT chk_assures_date_naissance CHECK (date_naissance <= CURRENT_DATE - INTERVAL '18 years' OR lien != 'TITULAIRE'),
    ADD CONSTRAINT chk_assures_salaire_positive CHECK (salaire IS NULL OR salaire >= 0),
    ADD CONSTRAINT chk_assures_prime_positive CHECK (prime_mensuelle IS NULL OR prime_mensuelle >= 0),
    ADD CONSTRAINT chk_assures_dates CHECK (date_fin IS NULL OR date_fin >= date_debut),
    ADD CONSTRAINT chk_assures_titulaire_unique_per_famille EXCLUDE USING gist (
        famille_id WITH =,
        (CASE WHEN lien = 'TITULAIRE' AND statut != 'RADIE' THEN 1 ELSE 0 END) WITH =
    ) WHERE (lien = 'TITULAIRE' AND statut != 'RADIE');

-- ============================================================
-- ASSURE BENEFICIAIRES
-- ============================================================
ALTER TABLE assure_beneficiaires
    ADD CONSTRAINT chk_beneficiaires_dates CHECK (date_fin IS NULL OR date_fin >= date_debut),
    ADD CONSTRAINT chk_beneficiaires_not_self CHECK (assure_id != beneficiaire_id);

-- ============================================================
-- PRESTATAIRES
-- ============================================================
ALTER TABLE prestataires
    ADD CONSTRAINT chk_prestataires_numero_format CHECK (numero ~ '^PRE-[0-9]{4}-[0-9]{6}$'),
    ADD CONSTRAINT chk_prestataires_email_format CHECK (email IS NULL OR email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    ADD CONSTRAINT chk_prestataires_telephone_format CHECK (telephone IS NULL OR telephone ~ '^(\+33|0)[1-9](\d{8})$'),
    ADD CONSTRAINT chk_prestataires_rpps_format CHECK (numero_rpps IS NULL OR numero_rpps ~ '^\d{11}$'),
    ADD CONSTRAINT chk_prestataires_adel_format CHECK (numero_adel IS NULL OR numero_adel ~ '^\d{9}$'),
    ADD CONSTRAINT chk_prestataires_dates CHECK (date_fin_agrement IS NULL OR date_fin_agrement >= date_agrement),
    ADD CONSTRAINT chk_prestataires_coordinates CHECK (
        (latitude IS NULL AND longitude IS NULL) OR
        (latitude BETWEEN -90 AND 90 AND longitude BETWEEN -180 AND 180)
    );

-- ============================================================
-- POLICES
-- ============================================================
ALTER TABLE polices
    ADD CONSTRAINT chk_polices_numero_format CHECK (numero ~ '^POL-[0-9]{4}-[0-9]{6}$'),
    ADD CONSTRAINT chk_polices_montant_prime CHECK (montant_prime > 0),
    ADD CONSTRAINT chk_polices_dates CHECK (
        date_fin IS NULL OR date_fin >= date_debut
    ),
    ADD CONSTRAINT chk_polices_date_resiliation CHECK (
        date_resiliation IS NULL OR (date_fin IS NOT NULL AND date_resiliation <= date_fin)
    ),
    ADD CONSTRAINT chk_polices_couverture_structure CHECK (
        couverture ? 'garanties' AND couverture ? 'plafonds' AND couverture ? 'franchises'
    ),
    ADD CONSTRAINT chk_polices_assure_xor_famille_xor_groupe CHECK (
        (assure_id IS NOT NULL)::INTEGER +
        (famille_id IS NOT NULL)::INTEGER +
        (groupe_id IS NOT NULL)::INTEGER = 1
    );

-- ============================================================
-- SINISTRES
-- ============================================================
ALTER TABLE sinistres
    ADD CONSTRAINT chk_sinistres_numero_format CHECK (numero ~ '^SIN-[0-9]{4}-[0-9]{6}$'),
    ADD CONSTRAINT chk_sinistres_montants CHECK (montant_reclame IS NULL OR montant_reclame >= 0),
    ADD CONSTRAINT chk_sinistres_montant_accorde CHECK (montant_accorde >= 0 AND montant_accorde <= COALESCE(montant_reclame, montant_accorde)),
    ADD CONSTRAINT chk_sinistres_franchise CHECK (franchise_appliquee >= 0),
    ADD CONSTRAINT chk_sinistres_taux CHECK (taux_remboursement BETWEEN 0 AND 100),
    ADD CONSTRAINT chk_sinistres_dates CHECK (
        date_declaration >= date_sinistre
        AND (date_traitement IS NULL OR date_traitement >= date_declaration)
        AND (date_cloture IS NULL OR date_cloture >= COALESCE(date_traitement, date_declaration))
    );

-- ============================================================
-- CONSULTATIONS
-- ============================================================
ALTER TABLE consultations
    ADD CONSTRAINT chk_consultations_numero_format CHECK (numero ~ '^CON-[0-9]{4}-[0-9]{6}$'),
    ADD CONSTRAINT chk_consultations_duree CHECK (duree_minutes IS NULL OR duree_minutes BETWEEN 5 AND 480),
    ADD CONSTRAINT chk_consultations_dates CHECK (
        (motif_annulation IS NULL AND statut != 'ANNULEE') OR
        (motif_annulation IS NOT NULL AND statut = 'ANNULEE')
    );

-- ============================================================
-- PRESCRIPTIONS
-- ============================================================
ALTER TABLE prescriptions
    ADD CONSTRAINT chk_prescriptions_numero_format CHECK (numero ~ '^PRS-[0-9]{4}-[0-9]{6}$'),
    ADD CONSTRAINT chk_prescriptions_duree CHECK (duree_jours IS NULL OR duree_jours BETWEEN 1 AND 365),
    ADD CONSTRAINT chk_prescriptions_dates CHECK (
        date_fin_validite IS NULL OR date_fin_validite >= date_prescription
    ),
    ADD CONSTRAINT chk_prescriptions_medicaments_structure CHECK (
        jsonb_typeof(medicaments) = 'array'
    );

-- ============================================================
-- PRESTATIONS
-- ============================================================
ALTER TABLE prestations
    ADD CONSTRAINT chk_prestations_numero_format CHECK (numero ~ '^PST-[0-9]{4}-[0-9]{6}$'),
    ADD CONSTRAINT chk_prestations_montant CHECK (montant > 0),
    ADD CONSTRAINT chk_prestations_montant_base CHECK (montant_base_remboursement IS NULL OR montant_base_remboursement > 0),
    ADD CONSTRAINT chk_prestations_taux CHECK (taux_remboursement BETWEEN 0 AND 100),
    ADD CONSTRAINT chk_prestations_montant_rembourse CHECK (
        montant_rembourse >= 0 AND montant_rembourse <= montant
    ),
    ADD CONSTRAINT chk_prestations_dates CHECK (
        date_facturation IS NULL OR date_facturation >= date_prestation
    );

-- ============================================================
-- LIGNES PRESTATION
-- ============================================================
ALTER TABLE lignes_prestation
    ADD CONSTRAINT chk_lignes_quantite CHECK (quantite > 0),
    ADD CONSTRAINT chk_lignes_prix CHECK (prix_unitaire >= 0),
    ADD CONSTRAINT chk_lignes_taux CHECK (taux_remboursement BETWEEN 0 AND 100),
    ADD CONSTRAINT chk_lignes_montant_rembourse CHECK (
        montant_rembourse >= 0 AND montant_rembourse <= montant_total
    );

-- ============================================================
-- PAIEMENTS PRIMES
-- ============================================================
ALTER TABLE paiements_primes
    ADD CONSTRAINT chk_paiements_numero_format CHECK (numero ~ '^PAY-[0-9]{4}-[0-9]{6}$'),
    ADD CONSTRAINT chk_paiements_montant CHECK (montant > 0),
    ADD CONSTRAINT chk_paiements_dates CHECK (
        date_paiement IS NULL OR date_paiement >= date_echeance - INTERVAL '30 days'
    ),
    ADD CONSTRAINT chk_paiements_statut_coherence CHECK (
        (statut = 'VALIDEE' AND date_paiement IS NOT NULL) OR
        (statut != 'VALIDEE')
    );

-- ============================================================
-- AVENANTS
-- ============================================================
ALTER TABLE avenants_contrat
    ADD CONSTRAINT chk_avenants_numero_format CHECK (numero ~ '^AVE-[0-9]{4}-[0-9]{6}$'),
    ADD CONSTRAINT chk_avenants_modifications_structure CHECK (
        jsonb_typeof(modifications) = 'object'
    ),
    ADD CONSTRAINT chk_avenants_dates CHECK (
        date_effet IS NULL OR date_effet >= (SELECT date_debut FROM polices WHERE id = police_id)
    );

-- ============================================================
-- DEMANDES CONTRAT
-- ============================================================
ALTER TABLE demandes_contrat
    ADD CONSTRAINT chk_demandes_numero_format CHECK (numero ~ '^DEM-[0-9]{4}-[0-9]{6}$'),
    ADD CONSTRAINT chk_demandes_pieces_structure CHECK (
        jsonb_typeof(pieces_jointes) = 'array'
    );

-- ============================================================
-- DOCUMENTS MÉDICAUX
-- ============================================================
ALTER TABLE documents_medicaux
    ADD CONSTRAINT chk_documents_taille CHECK (taille IS NULL OR taille > 0),
    ADD CONSTRAINT chk_documents_checksum CHECK (checksum IS NULL OR checksum ~ '^[a-f0-9]{64}$'),
    ADD CONSTRAINT chk_documents_validation CHECK (
        (valide = FALSE AND valide_par_id IS NULL AND date_validation IS NULL) OR
        (valide = TRUE AND valide_par_id IS NOT NULL AND date_validation IS NOT NULL)
    );

-- ============================================================
-- NOTIFICATIONS
-- ============================================================
ALTER TABLE notifications
    ADD CONSTRAINT chk_notifications_lecture CHECK (
        (lue = FALSE AND date_lecture IS NULL) OR
        (lue = TRUE AND date_lecture IS NOT NULL)
    );

-- ============================================================
-- MESSAGES
-- ============================================================
ALTER TABLE messages
    ADD CONSTRAINT chk_messages_lecture CHECK (
        (lu = FALSE AND date_lecture IS NULL) OR
        (lu = TRUE AND date_lecture IS NOT NULL)
    );

-- ============================================================
-- TARIFS
-- ============================================================
ALTER TABLE tarifs
    ADD CONSTRAINT chk_tarifs_code_format CHECK (code ~ '^[A-Z]{3,10}-\d{4,6}$'),
    ADD CONSTRAINT chk_tarifs_montant CHECK (montant >= 0),
    ADD CONSTRAINT chk_tarifs_coefficient CHECK (coefficient > 0),
    ADD CONSTRAINT chk_tarifs_dates CHECK (date_fin IS NULL OR date_fin >= date_debut);

-- ============================================================
-- USER FAMILLES
-- ============================================================
ALTER TABLE user_familles
    ADD CONSTRAINT chk_user_familles_dates CHECK (date_fin IS NULL OR date_fin >= date_debut);

-- ============================================================
-- PATIENT PROVIDER ASSIGNMENT
-- ============================================================
ALTER TABLE patient_provider_assignment
    ADD CONSTRAINT chk_ppa_dates CHECK (valid_to IS NULL OR valid_to >= valid_from);

-- ============================================================
-- PRESTATAIRE SPECIALITES
-- ============================================================
ALTER TABLE prestataire_specialites
    ADD CONSTRAINT chk_prestataire_specialites_date CHECK (
        date_obtention IS NULL OR date_obtention <= CURRENT_DATE
    );

-- ============================================================
-- FAMILLE / GROUPE GARANTIES
-- ============================================================
ALTER TABLE famille_garanties
    ADD CONSTRAINT chk_famille_garanties_taux CHECK (taux_remboursement BETWEEN 0 AND 100),
    ADD CONSTRAINT chk_famille_garanties_plafond CHECK (plafond_annuel IS NULL OR plafond_annuel >= 0),
    ADD CONSTRAINT chk_famille_garanties_franchise CHECK (franchise >= 0);

ALTER TABLE groupe_garanties
    ADD CONSTRAINT chk_groupe_garanties_taux CHECK (taux_remboursement BETWEEN 0 AND 100),
    ADD CONSTRAINT chk_groupe_garanties_plafond CHECK (plafond_annuel IS NULL OR plafond_annuel >= 0),
    ADD CONSTRAINT chk_groupe_garanties_franchise CHECK (franchise >= 0);

-- ============================================================
-- ASSURE MALADIES CHRONIQUES
-- ============================================================
ALTER TABLE assure_maladies_chroniques
    ADD CONSTRAINT chk_assure_maladies_cim10 CHECK (code_cim10 ~ '^[A-Z]\d{2}(\.\d{1,2})?$'),
    ADD CONSTRAINT chk_assure_maladies_dates CHECK (
        date_fin_ald IS NULL OR date_fin_ald >= date_debut_ald
    );

-- ============================================================
-- PRESTATAIRE HORAIRES
-- ============================================================
ALTER TABLE prestataire_horaires
    ADD CONSTRAINT chk_horaires_heures CHECK (heure_fin > heure_debut),
    ADD CONSTRAINT chk_horaires_duree CHECK (duree_standard_min BETWEEN 5 AND 240);

-- ============================================================
-- RENDEZ-VOUS
-- ============================================================
ALTER TABLE rendez_vous
    ADD CONSTRAINT chk_rdv_numero_format CHECK (numero ~ '^RDV-[0-9]{4}-[0-9]{6}$'),
    ADD CONSTRAINT chk_rdv_dates CHECK (date_fin > date_debut),
    ADD CONSTRAINT chk_rdv_duree_coherence CHECK (
        EXTRACT(EPOCH FROM (date_fin - date_debut)) / 60 >= 5
    );

-- ============================================================
-- REMBOURSEMENTS
-- ============================================================
ALTER TABLE remboursements
    ADD CONSTRAINT chk_remboursements_numero_format CHECK (numero ~ '^RMB-[0-9]{4}-[0-9]{6}$'),
    ADD CONSTRAINT chk_remboursements_montant_base CHECK (montant_base > 0),
    ADD CONSTRAINT chk_remboursements_taux CHECK (taux_applique BETWEEN 0 AND 100),
    ADD CONSTRAINT chk_remboursements_franchise CHECK (franchise_appliquee >= 0),
    ADD CONSTRAINT chk_remboursements_plafond CHECK (plafond_applique IS NULL OR plafond_applique >= 0),
    ADD CONSTRAINT chk_remboursements_montant CHECK (
        montant_rembourse >= 0 AND montant_rembourse <= montant_base
    ),
    ADD CONSTRAINT chk_remboursements_dates CHECK (
        date_versement IS NULL OR date_versement >= date_trunc('day', date_traitement)::DATE
    );

-- ============================================================
-- CONSULTATION PRESTATAIRE HISTORY
-- ============================================================
ALTER TABLE consultation_prestataire_history
    ADD CONSTRAINT chk_history_prestataires_diff CHECK (
        ancien_prestataire_id IS NULL OR ancien_prestataire_id != nouveau_prestataire_id
    );

-- ============================================================
-- FOREIGN KEYS EXPLICITES NOMMÉES (pour celles pas définies inline)
-- ============================================================

-- assure_beneficiaires
ALTER TABLE assure_beneficiaires
    ADD CONSTRAINT fk_ab_assure FOREIGN KEY (assure_id) REFERENCES assures(id) ON DELETE CASCADE,
    ADD CONSTRAINT fk_ab_beneficiaire FOREIGN KEY (beneficiaire_id) REFERENCES assures(id) ON DELETE CASCADE;

-- police_beneficiaires
ALTER TABLE police_beneficiaires
    ADD CONSTRAINT fk_pb_police FOREIGN KEY (police_id) REFERENCES polices(id) ON DELETE CASCADE,
    ADD CONSTRAINT fk_pb_assure FOREIGN KEY (assure_id) REFERENCES assures(id) ON DELETE CASCADE;

-- consultation_prestataire_history
ALTER TABLE consultation_prestataire_history
    ADD CONSTRAINT fk_cph_consultation FOREIGN KEY (consultation_id) REFERENCES consultations(id) ON DELETE CASCADE,
    ADD CONSTRAINT fk_cph_ancien_prestataire FOREIGN KEY (ancien_prestataire_id) REFERENCES prestataires(id) ON DELETE SET NULL,
    ADD CONSTRAINT fk_cph_nouveau_prestataire FOREIGN KEY (nouveau_prestataire_id) REFERENCES prestataires(id) ON DELETE RESTRICT,
    ADD CONSTRAINT fk_cph_change_par FOREIGN KEY (change_par_id) REFERENCES users(id) ON DELETE SET NULL;

-- avenant_assures
ALTER TABLE avenant_assures
    ADD CONSTRAINT fk_aa_avenant FOREIGN KEY (avenant_id) REFERENCES avenants_contrat(id) ON DELETE CASCADE,
    ADD CONSTRAINT fk_aa_assure FOREIGN KEY (assure_id) REFERENCES assures(id) ON DELETE CASCADE;

-- prestataire_specialites
ALTER TABLE prestataire_specialites
    ADD CONSTRAINT fk_ps_prestataire FOREIGN KEY (prestataire_id) REFERENCES prestataires(id) ON DELETE CASCADE;

-- famille_garanties
ALTER TABLE famille_garanties
    ADD CONSTRAINT fk_fg_famille FOREIGN KEY (famille_id) REFERENCES familles_assurance(id) ON DELETE CASCADE;

-- groupe_garanties
ALTER TABLE groupe_garanties
    ADD CONSTRAINT fk_gg_groupe FOREIGN KEY (groupe_id) REFERENCES groupes_assurance(id) ON DELETE CASCADE;

-- assure_maladies_chroniques
ALTER TABLE assure_maladies_chroniques
    ADD CONSTRAINT fk_amc_assure FOREIGN KEY (assure_id) REFERENCES assures(id) ON DELETE CASCADE,
    ADD CONSTRAINT fk_amc_medecin FOREIGN KEY (medecin_id) REFERENCES prestataires(id) ON DELETE SET NULL;

-- prestataire_horaires
ALTER TABLE prestataire_horaires
    ADD CONSTRAINT fk_ph_prestataire FOREIGN KEY (prestataire_id) REFERENCES prestataires(id) ON DELETE CASCADE;

-- rendez_vous
ALTER TABLE rendez_vous
    ADD CONSTRAINT fk_rdv_assure FOREIGN KEY (assure_id) REFERENCES assures(id) ON DELETE CASCADE,
    ADD CONSTRAINT fk_rdv_prestataire FOREIGN KEY (prestataire_id) REFERENCES prestataires(id) ON DELETE CASCADE,
    ADD CONSTRAINT fk_rdv_horaire FOREIGN KEY (horaire_id) REFERENCES prestataire_horaires(id) ON DELETE SET NULL,
    ADD CONSTRAINT fk_rdv_updated_by FOREIGN KEY (updated_by) REFERENCES users(id) ON DELETE SET NULL;

-- remboursements
ALTER TABLE remboursements
    ADD CONSTRAINT fk_rb_prestation FOREIGN KEY (prestation_id) REFERENCES prestations(id) ON DELETE RESTRICT,
    ADD CONSTRAINT fk_rb_assure FOREIGN KEY (assure_id) REFERENCES assures(id) ON DELETE RESTRICT,
    ADD CONSTRAINT fk_rb_police FOREIGN KEY (police_id) REFERENCES polices(id) ON DELETE SET NULL,
    ADD CONSTRAINT fk_rb_traite_par FOREIGN KEY (traite_par_id) REFERENCES users(id) ON DELETE SET NULL;

-- message_room_members
ALTER TABLE message_room_members
    ADD CONSTRAINT fk_mrm_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE;

-- documents_medicaux FK additionnelles
ALTER TABLE documents_medicaux
    ADD CONSTRAINT fk_dm_sinistre FOREIGN KEY (sinistre_id) REFERENCES sinistres(id) ON DELETE SET NULL,
    ADD CONSTRAINT fk_dm_demande FOREIGN KEY (demande_contrat_id) REFERENCES demandes_contrat(id) ON DELETE SET NULL;