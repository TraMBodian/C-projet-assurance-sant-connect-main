-- ============================================================
-- 03_indexes.sql — Index de performance pour requêtes métier
-- Index composés, partiels, couvrants
-- ============================================================

-- ============================================================
-- USERS
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);
CREATE INDEX IF NOT EXISTS idx_users_status ON users(status);
CREATE INDEX IF NOT EXISTS idx_users_organization ON users(organization);
CREATE INDEX IF NOT EXISTS idx_users_last_login ON users(last_login_at DESC);

-- ============================================================
-- REFRESH TOKENS
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_refresh_tokens_user_id ON refresh_tokens(user_id);
CREATE INDEX IF NOT EXISTS idx_refresh_tokens_expires ON refresh_tokens(expires_at) WHERE revoked_at IS NULL;

-- ============================================================
-- ACTIVE SESSIONS
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_active_sessions_user_id ON active_sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_active_sessions_last_active ON active_sessions(last_active DESC);

-- ============================================================
-- FAMILLES & GROUPES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_familles_numero ON familles_assurance(numero);
CREATE INDEX IF NOT EXISTS idx_familles_contact ON familles_assurance(contact_principal_id);
CREATE INDEX IF NOT EXISTS idx_groupes_numero ON groupes_assurance(numero);
CREATE INDEX IF NOT EXISTS idx_groupes_entreprise ON groupes_assurance(entreprise_siret);
CREATE INDEX IF NOT EXISTS idx_groupes_contact_rh ON groupes_assurance(contact_rh_id);

-- ============================================================
-- ASSURES (table la plus consultée)
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_assures_numero ON assures(numero);
CREATE INDEX IF NOT EXISTS idx_assures_user_id ON assures(user_id);
CREATE INDEX IF NOT EXISTS idx_assures_famille_id ON assures(famille_id);
CREATE INDEX IF NOT EXISTS idx_assures_groupe_id ON assures(groupe_id);
CREATE INDEX IF NOT EXISTS idx_assures_statut ON assures(statut);
CREATE INDEX IF NOT EXISTS idx_assures_type ON assures(type);
CREATE INDEX IF NOT EXISTS idx_assures_nom_prenom ON assures(nom, prenom);
CREATE INDEX IF NOT EXISTS idx_assures_date_naissance ON assures(date_naissance);
-- Index composés pour requêtes fréquentes
CREATE INDEX IF NOT EXISTS idx_assures_famille_statut ON assures(famille_id, statut) WHERE statut != 'RADIE';
CREATE INDEX IF NOT EXISTS idx_assures_groupe_statut ON assures(groupe_id, statut) WHERE statut != 'RADIE';
CREATE INDEX IF NOT EXISTS idx_assures_titulaire_famille ON assures(famille_id, lien) WHERE lien = 'TITULAIRE';

-- ============================================================
-- ASSURE BENEFICIAIRES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_assure_beneficiaires_beneficiaire ON assure_beneficiaires(beneficiaire_id);

-- ============================================================
-- PRESTATAIRES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_prestataires_numero ON prestataires(numero);
CREATE INDEX IF NOT EXISTS idx_prestataires_user_id ON prestataires(user_id);
CREATE INDEX IF NOT EXISTS idx_prestataires_type ON prestataires(type);
CREATE INDEX IF NOT EXISTS idx_prestataires_statut ON prestataires(statut);
CREATE INDEX IF NOT EXISTS idx_prestataires_specialite ON prestataires(specialite);
CREATE INDEX IF NOT EXISTS idx_prestataires_ville ON prestataires(ville);
CREATE INDEX IF NOT EXISTS idx_prestataires_code_postal ON prestataires(code_postal);
CREATE INDEX IF NOT EXISTS idx_prestataires_rpps ON prestataires(numero_rpps);
CREATE INDEX IF NOT EXISTS idx_prestataires_geo ON prestataires(latitude, longitude) WHERE latitude IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_prestataires_type_statut ON prestataires(type, statut) WHERE statut = 'ACTIF';

-- ============================================================
-- POLICES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_polices_numero ON polices(numero);
CREATE INDEX IF NOT EXISTS idx_polices_assure_id ON polices(assure_id);
CREATE INDEX IF NOT EXISTS idx_polices_famille_id ON polices(famille_id);
CREATE INDEX IF NOT EXISTS idx_polices_groupe_id ON polices(groupe_id);
CREATE INDEX IF NOT EXISTS idx_polices_statut ON polices(statut);
CREATE INDEX IF NOT EXISTS idx_polices_type ON polices(type);
CREATE INDEX IF NOT EXISTS idx_polices_date_echeance ON polices(date_echeance) WHERE statut = 'ACTIVE';
CREATE INDEX IF NOT EXISTS idx_polices_date_fin ON polices(date_fin) WHERE date_fin IS NOT NULL;

-- ============================================================
-- POLICE BENEFICIAIRES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_police_beneficiaires_assure ON police_beneficiaires(assure_id);

-- ============================================================
-- SINISTRES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_sinistres_numero ON sinistres(numero);
CREATE INDEX IF NOT EXISTS idx_sinistres_assure_id ON sinistres(assure_id);
CREATE INDEX IF NOT EXISTS idx_sinistres_police_id ON sinistres(police_id);
CREATE INDEX IF NOT EXISTS idx_sinistres_type ON sinistres(type);
CREATE INDEX IF NOT EXISTS idx_sinistres_statut ON sinistres(statut);
CREATE INDEX IF NOT EXISTS idx_sinistres_date_sinistre ON sinistres(date_sinistre DESC);
CREATE INDEX IF NOT EXISTS idx_sinistres_date_declaration ON sinistres(date_declaration DESC);
CREATE INDEX IF NOT EXISTS idx_sinistres_traite_par ON sinistres(traite_par_id);
-- Composés pour dashboard
CREATE INDEX IF NOT EXISTS idx_sinistres_assure_statut ON sinistres(assure_id, statut);
CREATE INDEX IF NOT EXISTS idx_sinistres_assure_date ON sinistres(assure_id, date_sinistre DESC);
CREATE INDEX IF NOT EXISTS idx_sinistres_en_cours ON sinistres(assure_id, date_declaration DESC) WHERE statut IN ('EN_ATTENTE', 'EN_COURS', 'EN_INSTRUCTION');

-- ============================================================
-- CONSULTATIONS
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_consultations_numero ON consultations(numero);
CREATE INDEX IF NOT EXISTS idx_consultations_assure_id ON consultations(assure_id);
CREATE INDEX IF NOT EXISTS idx_consultations_prestataire_id ON consultations(prestataire_id);
CREATE INDEX IF NOT EXISTS idx_consultations_statut ON consultations(statut);
CREATE INDEX IF NOT EXISTS idx_consultations_date ON consultations(date_consultation DESC);
CREATE INDEX IF NOT EXISTS idx_consultations_type ON consultations(type);
-- Composés
CREATE INDEX IF NOT EXISTS idx_consultations_assure_date ON consultations(assure_id, date_consultation DESC);
CREATE INDEX IF NOT EXISTS idx_consultations_prestataire_date ON consultations(prestataire_id, date_consultation DESC);
CREATE INDEX IF NOT EXISTS idx_consultations_a_venir ON consultations(assure_id, date_consultation) WHERE statut IN ('PLANIFIEE', 'EN_ATTENTE');

-- ============================================================
-- CONSULTATION PRESTATAIRE HISTORY
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_consultation_history_consultation ON consultation_prestataire_history(consultation_id);

-- ============================================================
-- PRESCRIPTIONS
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_prescriptions_numero ON prescriptions(numero);
CREATE INDEX IF NOT EXISTS idx_prescriptions_assure_id ON prescriptions(assure_id);
CREATE INDEX IF NOT EXISTS idx_prescriptions_prestataire_id ON prescriptions(prestataire_id);
CREATE INDEX IF NOT EXISTS idx_prescriptions_consultation_id ON prescriptions(consultation_id);
CREATE INDEX IF NOT EXISTS idx_prescriptions_statut ON prescriptions(statut);
CREATE INDEX IF NOT EXISTS idx_prescriptions_date ON prescriptions(date_prescription DESC);
CREATE INDEX IF NOT EXISTS idx_prescriptions_valides ON prescriptions(assure_id, date_fin_validite) WHERE statut = 'VALIDE';

-- ============================================================
-- PRESTATIONS
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_prestations_numero ON prestations(numero);
CREATE INDEX IF NOT EXISTS idx_prestations_assure_id ON prestations(assure_id);
CREATE INDEX IF NOT EXISTS idx_prestations_prestataire_id ON prestations(prestataire_id);
CREATE INDEX IF NOT EXISTS idx_prestations_consultation_id ON prestations(consultation_id);
CREATE INDEX IF NOT EXISTS idx_prestations_prescription_id ON prestations(prescription_id);
CREATE INDEX IF NOT EXISTS idx_prestations_type ON prestations(type);
CREATE INDEX IF NOT EXISTS idx_prestations_statut ON prestations(statut);
CREATE INDEX IF NOT EXISTS idx_prestations_date ON prestations(date_prestation DESC);
CREATE INDEX IF NOT EXISTS idx_prestations_tarif_id ON prestations(tarif_id);
-- Composés
CREATE INDEX IF NOT EXISTS idx_prestations_assure_date ON prestations(assure_id, date_prestation DESC);
CREATE INDEX IF NOT EXISTS idx_prestations_prestataire_date ON prestations(prestataire_id, date_prestation DESC);
CREATE INDEX IF NOT EXISTS idx_prestations_en_attente ON prestations(assure_id, date_prestation DESC) WHERE statut = 'EN_ATTENTE';

-- ============================================================
-- LIGNES PRESTATION
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_lignes_prestation_prestation ON lignes_prestation(prestation_id);
CREATE INDEX IF NOT EXISTS idx_lignes_prestation_prestataire ON lignes_prestation(prestataire_id);
CREATE INDEX IF NOT EXISTS idx_lignes_prestation_prescription ON lignes_prestation(prescription_id);
CREATE INDEX IF NOT EXISTS idx_lignes_prestation_statut ON lignes_prestation(statut);

-- ============================================================
-- PAIEMENTS PRIMES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_paiements_numero ON paiements_primes(numero);
CREATE INDEX IF NOT EXISTS idx_paiements_police_id ON paiements_primes(police_id);
CREATE INDEX IF NOT EXISTS idx_paiements_assure_id ON paiements_primes(assure_id);
CREATE INDEX IF NOT EXISTS idx_paiements_statut ON paiements_primes(statut);
CREATE INDEX IF NOT EXISTS idx_paiements_date_echeance ON paiements_primes(date_echeance);
CREATE INDEX IF NOT EXISTS idx_paiements_date_paiement ON paiements_primes(date_paiement);
CREATE INDEX IF NOT EXISTS idx_paiements_reference ON paiements_primes(reference_transaction);
-- Composés pour relances
CREATE INDEX IF NOT EXISTS idx_paiements_en_retard ON paiements_primes(assure_id, date_echeance) WHERE statut IN ('EN_ATTENTE', 'EN_RETARD');
CREATE INDEX IF NOT EXISTS idx_paiements_a_venir ON paiements_primes(police_id, date_echeance) WHERE statut = 'EN_ATTENTE';

-- ============================================================
-- AVENANTS
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_avenants_numero ON avenants_contrat(numero);
CREATE INDEX IF NOT EXISTS idx_avenants_police_id ON avenants_contrat(police_id);
CREATE INDEX IF NOT EXISTS idx_avenants_statut ON avenants_contrat(statut);
CREATE INDEX IF NOT EXISTS idx_avenants_date_effet ON avenants_contrat(date_effet);

-- ============================================================
-- AVENANT ASSURES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_avenant_assures_assure ON avenant_assures(assure_id);

-- ============================================================
-- DEMANDES CONTRAT
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_demandes_numero ON demandes_contrat(numero);
CREATE INDEX IF NOT EXISTS idx_demandes_statut ON demandes_contrat(statut);
CREATE INDEX IF NOT EXISTS idx_demandes_demandeur ON demandes_contrat(demandeur_id);
CREATE INDEX IF NOT EXISTS idx_demandes_traite_par ON demandes_contrat(traite_par_id);

-- ============================================================
-- DOCUMENTS MÉDICAUX
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_documents_assure_id ON documents_medicaux(assure_id);
CREATE INDEX IF NOT EXISTS idx_documents_consultation_id ON documents_medicaux(consultation_id);
CREATE INDEX IF NOT EXISTS idx_documents_prestation_id ON documents_medicaux(prestation_id);
CREATE INDEX IF NOT EXISTS idx_documents_sinistre_id ON documents_medicaux(sinistre_id);
CREATE INDEX IF NOT EXISTS idx_documents_demande_id ON documents_medicaux(demande_contrat_id);
CREATE INDEX IF NOT EXISTS idx_documents_type ON documents_medicaux(type);
CREATE INDEX IF NOT EXISTS idx_documents_uploaded_by ON documents_medicaux(uploaded_by_id);
CREATE INDEX IF NOT EXISTS idx_documents_valide ON documents_medicaux(valide);
CREATE INDEX IF NOT EXISTS idx_documents_created ON documents_medicaux(created_at DESC);

-- ============================================================
-- NOTIFICATIONS
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_lue ON notifications(lue) WHERE lue = FALSE;
CREATE INDEX IF NOT EXISTS idx_notifications_type ON notifications(type);
CREATE INDEX IF NOT EXISTS idx_notifications_created ON notifications(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_entity ON notifications(entity_type, entity_id);

-- ============================================================
-- MESSAGES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_messages_room_id ON messages(room_id);
CREATE INDEX IF NOT EXISTS idx_messages_sender_id ON messages(sender_id);
CREATE INDEX IF NOT EXISTS idx_messages_created ON messages(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_messages_room_created ON messages(room_id, created_at DESC);

-- ============================================================
-- MESSAGE ROOM MEMBERS
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_room_members_user_id ON message_room_members(user_id);

-- ============================================================
-- AUDIT LOGS
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_audit_action ON audit_logs(action);
CREATE INDEX IF NOT EXISTS idx_audit_entity ON audit_logs(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_audit_user_id ON audit_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_created ON audit_logs(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_user_email ON audit_logs(user_email);

-- ============================================================
-- TARIFS
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_tarifs_code ON tarifs(code);
CREATE INDEX IF NOT EXISTS idx_tarifs_type ON tarifs(type);
CREATE INDEX IF NOT EXISTS idx_tarifs_specialite ON tarifs(specialite);
CREATE INDEX IF NOT EXISTS idx_tarifs_actif ON tarifs(actif) WHERE actif = TRUE;
CREATE INDEX IF NOT EXISTS idx_tarifs_date ON tarifs(date_debut, date_fin);

-- ============================================================
-- USER FAMILLES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_user_familles_famille ON user_familles(famille_id);

-- ============================================================
-- PATIENT PROVIDER ASSIGNMENT
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_ppa_prestataire ON patient_provider_assignment(prestataire_id, statut);
CREATE INDEX IF NOT EXISTS idx_ppa_assure ON patient_provider_assignment(assure_id, statut);
CREATE INDEX IF NOT EXISTS idx_ppa_validite ON patient_provider_assignment(valid_from, valid_to) WHERE statut = 'ACTIVE';

-- ============================================================
-- PRESTATAIRE SPECIALITES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_prestataire_specialites_spec ON prestataire_specialites(specialite);

-- ============================================================
-- FAMILLE/GARANTIES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_famille_garanties_code ON famille_garanties(code_garantie);

-- ============================================================
-- GROUPE/GARANTIES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_groupe_garanties_code ON groupe_garanties(code_garantie);

-- ============================================================
-- ASSURE MALADIES CHRONIQUES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_assure_maladies_cim10 ON assure_maladies_chroniques(code_cim10);
CREATE INDEX IF NOT EXISTS idx_assure_maladies_ald ON assure_maladies_chroniques(assure_id) WHERE ald_exoneree = TRUE;

-- ============================================================
-- PRESTATAIRE HORAIRES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_prestataire_horaires_prestataire ON prestataire_horaires(prestataire_id, jour_semaine);

-- ============================================================
-- RENDEZ-VOUS
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_rdv_numero ON rendez_vous(numero);
CREATE INDEX IF NOT EXISTS idx_rdv_assure_id ON rendez_vous(assure_id);
CREATE INDEX IF NOT EXISTS idx_rdv_prestataire_id ON rendez_vous(prestataire_id);
CREATE INDEX IF NOT EXISTS idx_rdv_statut ON rendez_vous(statut);
CREATE INDEX IF NOT EXISTS idx_rdv_date_debut ON rendez_vous(date_debut);
CREATE INDEX IF NOT EXISTS idx_rdv_horaire_id ON rendez_vous(horaire_id);
-- Composés
CREATE INDEX IF NOT EXISTS idx_rdv_assure_date ON rendez_vous(assure_id, date_debut DESC);
CREATE INDEX IF NOT EXISTS idx_rdv_prestataire_date ON rendez_vous(prestataire_id, date_debut);
CREATE INDEX IF NOT EXISTS idx_rdv_a_venir ON rendez_vous(assure_id, date_debut) WHERE statut IN ('PLANIFIEE', 'EN_ATTENTE');

-- ============================================================
-- REMBOURSEMENTS
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_remboursements_numero ON remboursements(numero);
CREATE INDEX IF NOT EXISTS idx_remboursements_prestation ON remboursements(prestation_id);
CREATE INDEX IF NOT EXISTS idx_remboursements_assure_id ON remboursements(assure_id);
CREATE INDEX IF NOT EXISTS idx_remboursements_police_id ON remboursements(police_id);
CREATE INDEX IF NOT EXISTS idx_remboursements_statut ON remboursements(statut);
CREATE INDEX IF NOT EXISTS idx_remboursements_date_traitement ON remboursements(date_traitement DESC);
CREATE INDEX IF NOT EXISTS idx_remboursements_assure_date ON remboursements(assure_id, date_traitement DESC);