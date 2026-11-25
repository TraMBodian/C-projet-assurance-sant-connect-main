-- ============================================================
-- 05_rls_policies.sql — Row Level Security Supabase
-- Activé sur TOUTES les tables, policies selon rôle et périmètre
-- ============================================================

-- ============================================================
-- ACTIVATION RLS SUR TOUTES LES TABLES
-- ============================================================
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE refresh_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE active_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE familles_assurance ENABLE ROW LEVEL SECURITY;
ALTER TABLE groupes_assurance ENABLE ROW LEVEL SECURITY;
ALTER TABLE assures ENABLE ROW LEVEL SECURITY;
ALTER TABLE assure_beneficiaires ENABLE ROW LEVEL SECURITY;
ALTER TABLE prestataires ENABLE ROW LEVEL SECURITY;
ALTER TABLE polices ENABLE ROW LEVEL SECURITY;
ALTER TABLE police_beneficiaires ENABLE ROW LEVEL SECURITY;
ALTER TABLE sinistres ENABLE ROW LEVEL SECURITY;
ALTER TABLE consultations ENABLE ROW LEVEL SECURITY;
ALTER TABLE prescriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE prestations ENABLE ROW LEVEL SECURITY;
ALTER TABLE lignes_prestation ENABLE ROW LEVEL SECURITY;
ALTER TABLE paiements_primes ENABLE ROW LEVEL SECURITY;
ALTER TABLE avenants_contrat ENABLE ROW LEVEL SECURITY;
ALTER TABLE avenant_assures ENABLE ROW LEVEL SECURITY;
ALTER TABLE demandes_contrat ENABLE ROW LEVEL SECURITY;
ALTER TABLE documents_medicaux ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE tarifs ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_familles ENABLE ROW LEVEL SECURITY;
ALTER TABLE patient_provider_assignment ENABLE ROW LEVEL SECURITY;
ALTER TABLE prestataire_specialites ENABLE ROW LEVEL SECURITY;
ALTER TABLE famille_garanties ENABLE ROW LEVEL SECURITY;
ALTER TABLE groupe_garanties ENABLE ROW LEVEL SECURITY;
ALTER TABLE assure_maladies_chroniques ENABLE ROW LEVEL SECURITY;
ALTER TABLE prestataire_horaires ENABLE ROW LEVEL SECURITY;
ALTER TABLE rendez_vous ENABLE ROW LEVEL SECURITY;
ALTER TABLE remboursements ENABLE ROW LEVEL SECURITY;
ALTER TABLE consultation_prestataire_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE message_room_members ENABLE ROW LEVEL SECURITY;

-- ============================================================
-- FONCTIONS UTILITAIRES RLS
-- ============================================================

-- Vérifie si l'utilisateur courant est admin
CREATE OR REPLACE FUNCTION is_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM users
        WHERE id = auth.uid()
        AND role IN ('SUPER_ADMIN', 'ADMIN', 'GESTIONNAIRE')
        AND status = 'ACTIF'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Vérifie si l'utilisateur est prestataire
CREATE OR REPLACE FUNCTION is_prestataire()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM users
        WHERE id = auth.uid()
        AND role IN ('PRESTATAIRE', 'MEDECIN', 'PHARMACIEN', 'LABORATOIRE')
        AND status = 'ACTIF'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Vérifie si l'utilisateur est assuré
CREATE OR REPLACE FUNCTION is_assure()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM users
        WHERE id = auth.uid()
        AND role = 'ASSURE'
        AND status = 'ACTIF'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Récupère les famille_ids accessibles par l'utilisateur
CREATE OR REPLACE FUNCTION get_user_famille_ids()
RETURNS UUID[] AS $$
DECLARE
    v_familles UUID[];
BEGIN
    SELECT ARRAY_AGG(famille_id) INTO v_familles
    FROM user_familles
    WHERE user_id = auth.uid()
    AND (date_fin IS NULL OR date_fin >= CURRENT_DATE);
    RETURN COALESCE(v_familles, '{}');
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Récupère les assure_ids accessibles par l'utilisateur (via familles)
CREATE OR REPLACE FUNCTION get_user_assure_ids()
RETURNS UUID[] AS $$
DECLARE
    v_assures UUID[];
BEGIN
    SELECT ARRAY_AGG(id) INTO v_assures
    FROM assures
    WHERE famille_id = ANY(get_user_famille_ids())
    AND statut != 'RADIE';
    RETURN COALESCE(v_assures, '{}');
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Récupère le prestataire_id de l'utilisateur connecté
CREATE OR REPLACE FUNCTION get_current_prestataire_id()
RETURNS UUID AS $$
DECLARE
    v_prestataire_id UUID;
BEGIN
    SELECT id INTO v_prestataire_id
    FROM prestataires
    WHERE user_id = auth.uid()
    AND statut = 'ACTIF'
    LIMIT 1;
    RETURN v_prestataire_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- POLICIES USERS
-- ============================================================
-- User voit son propre profil + admins voient tout
CREATE POLICY "users_select_own" ON users
    FOR SELECT USING (id = auth.uid() OR is_admin());

CREATE POLICY "users_update_own" ON users
    FOR UPDATE USING (id = auth.uid() OR is_admin())
    WITH CHECK (id = auth.uid() OR is_admin());

CREATE POLICY "users_insert_admin" ON users
    FOR INSERT WITH CHECK (is_admin());

CREATE POLICY "users_delete_admin" ON users
    FOR DELETE USING (is_admin());

-- ============================================================
-- POLICIES REFRESH TOKENS
-- ============================================================
CREATE POLICY "refresh_tokens_own" ON refresh_tokens
    FOR ALL USING (user_id = auth.uid() OR is_admin());

-- ============================================================
-- POLICIES ACTIVE SESSIONS
-- ============================================================
CREATE POLICY "active_sessions_own" ON active_sessions
    FOR ALL USING (user_id = auth.uid() OR is_admin());

-- ============================================================
-- POLICIES FAMILLES
-- ============================================================
CREATE POLICY "familles_select_member" ON familles_assurance
    FOR SELECT USING (
        id = ANY(get_user_famille_ids()) OR is_admin()
    );

CREATE POLICY "familles_modify_admin" ON familles_assurance
    FOR INSERT, UPDATE, DELETE USING (is_admin());

-- ============================================================
-- POLICIES GROUPES
-- ============================================================
CREATE POLICY "groupes_select_member" ON groupes_assurance
    FOR SELECT USING (
        contact_rh_id = auth.uid() OR is_admin()
    );

CREATE POLICY "groupes_modify_admin" ON groupes_assurance
    FOR INSERT, UPDATE, DELETE USING (is_admin());

-- ============================================================
-- POLICIES ASSURES
-- ============================================================
-- Assuré voit sa famille, admin voit tout, prestataire voit ses patients assignés
CREATE POLICY "assures_select_family" ON assures
    FOR SELECT USING (
        famille_id = ANY(get_user_famille_ids())
        OR id IN (SELECT assure_id FROM patient_provider_assignment WHERE prestataire_id = get_current_prestataire_id() AND statut = 'ACTIVE')
        OR is_admin()
    );

CREATE POLICY "assures_insert_admin" ON assures
    FOR INSERT WITH CHECK (is_admin());

CREATE POLICY "assures_update_family_admin" ON assures
    FOR UPDATE USING (
        famille_id = ANY(get_user_famille_ids())
        OR is_admin()
    ) WITH CHECK (
        famille_id = ANY(get_user_famille_ids())
        OR is_admin()
    );

CREATE POLICY "assures_delete_admin" ON assures
    FOR DELETE USING (is_admin());

-- ============================================================
-- POLICIES ASSURE BENEFICIAIRES
-- ============================================================
CREATE POLICY "assure_beneficiaires_select" ON assure_beneficiaires
    FOR SELECT USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR is_admin()
    );

CREATE POLICY "assure_beneficiaires_modify" ON assure_beneficiaires
    FOR ALL USING (is_admin());

-- ============================================================
-- POLICIES PRESTATAIRES
-- ============================================================
CREATE POLICY "prestataires_select_public" ON prestataires
    FOR SELECT USING (statut = 'ACTIF' OR user_id = auth.uid() OR is_admin());

CREATE POLICY "prestataires_select_own" ON prestataires
    FOR SELECT USING (user_id = auth.uid() OR is_admin());

CREATE POLICY "prestataires_modify_own_admin" ON prestataires
    FOR INSERT, UPDATE, DELETE USING (user_id = auth.uid() OR is_admin());

-- ============================================================
-- POLICIES POLICES
-- ============================================================
CREATE POLICY "polices_select_family" ON polices
    FOR SELECT USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR famille_id = ANY(get_user_famille_ids())
        OR is_admin()
    );

CREATE POLICY "polices_modify_admin" ON polices
    FOR INSERT, UPDATE, DELETE USING (is_admin());

-- ============================================================
-- POLICIES POLICE BENEFICIAIRES
-- ============================================================
CREATE POLICY "police_beneficiaires_select" ON police_beneficiaires
    FOR SELECT USING (
        police_id IN (SELECT id FROM polices WHERE assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR famille_id = ANY(get_user_famille_ids()))
        OR is_admin()
    );

CREATE POLICY "police_beneficiaires_modify" ON police_beneficiaires
    FOR ALL USING (is_admin());

-- ============================================================
-- POLICIES SINISTRES
-- ============================================================
CREATE POLICY "sinistres_select_family" ON sinistres
    FOR SELECT USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR is_admin()
    );

CREATE POLICY "sinistres_insert_family" ON sinistres
    FOR INSERT WITH CHECK (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR is_admin()
    );

CREATE POLICY "sinistres_update_family_admin" ON sinistres
    FOR UPDATE USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR is_admin()
    ) WITH CHECK (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR is_admin()
    );

CREATE POLICY "sinistres_delete_admin" ON sinistres
    FOR DELETE USING (is_admin());

-- ============================================================
-- POLICIES CONSULTATIONS
-- ============================================================
CREATE POLICY "consultations_select_family_prestataire" ON consultations
    FOR SELECT USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR prestataire_id = get_current_prestataire_id()
        OR is_admin()
    );

CREATE POLICY "consultations_insert_family_prestataire" ON consultations
    FOR INSERT WITH CHECK (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR prestataire_id = get_current_prestataire_id()
        OR is_admin()
    );

CREATE POLICY "consultations_update_family_prestataire" ON consultations
    FOR UPDATE USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR prestataire_id = get_current_prestataire_id()
        OR is_admin()
    ) WITH CHECK (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR prestataire_id = get_current_prestataire_id()
        OR is_admin()
    );

CREATE POLICY "consultations_delete_admin" ON consultations
    FOR DELETE USING (is_admin());

-- ============================================================
-- POLICIES PRESCRIPTIONS
-- ============================================================
CREATE POLICY "prescriptions_select_family_prestataire" ON prescriptions
    FOR SELECT USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR prestataire_id = get_current_prestataire_id()
        OR is_admin()
    );

CREATE POLICY "prescriptions_insert_prestataire" ON prescriptions
    FOR INSERT WITH CHECK (
        prestataire_id = get_current_prestataire_id()
        OR is_admin()
    );

CREATE POLICY "prescriptions_update_prestataire" ON prescriptions
    FOR UPDATE USING (
        prestataire_id = get_current_prestataire_id()
        OR is_admin()
    ) WITH CHECK (
        prestataire_id = get_current_prestataire_id()
        OR is_admin()
    );

CREATE POLICY "prescriptions_delete_admin" ON prescriptions
    FOR DELETE USING (is_admin());

-- ============================================================
-- POLICIES PRESTATIONS
-- ============================================================
CREATE POLICY "prestations_select_family_prestataire" ON prestations
    FOR SELECT USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR prestataire_id = get_current_prestataire_id()
        OR is_admin()
    );

CREATE POLICY "prestations_insert_prestataire" ON prestations
    FOR INSERT WITH CHECK (
        prestataire_id = get_current_prestataire_id()
        OR is_admin()
    );

CREATE POLICY "prestations_update_prestataire" ON prestations
    FOR UPDATE USING (
        prestataire_id = get_current_prestataire_id()
        OR is_admin()
    ) WITH CHECK (
        prestataire_id = get_current_prestataire_id()
        OR is_admin()
    );

CREATE POLICY "prestations_delete_admin" ON prestations
    FOR DELETE USING (is_admin());

-- ============================================================
-- POLICIES LIGNES PRESTATION
-- ============================================================
CREATE POLICY "lignes_prestation_select" ON lignes_prestation
    FOR SELECT USING (
        prestation_id IN (SELECT id FROM prestations WHERE assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR prestataire_id = get_current_prestataire_id())
        OR is_admin()
    );

CREATE POLICY "lignes_prestation_modify_prestataire" ON lignes_prestation
    FOR INSERT, UPDATE, DELETE USING (
        prestataire_id = get_current_prestataire_id()
        OR is_admin()
    );

-- ============================================================
-- POLICIES PAIEMENTS PRIMES
-- ============================================================
CREATE POLICY "paiements_select_family" ON paiements_primes
    FOR SELECT USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR is_admin()
    );

CREATE POLICY "paiements_insert_admin" ON paiements_primes
    FOR INSERT WITH CHECK (is_admin());

CREATE POLICY "paiements_update_admin" ON paiements_primes
    FOR UPDATE USING (is_admin());

CREATE POLICY "paiements_delete_admin" ON paiements_primes
    FOR DELETE USING (is_admin());

-- ============================================================
-- POLICIES AVENANTS
-- ============================================================
CREATE POLICY "avenants_select_family" ON avenants_contrat
    FOR SELECT USING (
        police_id IN (SELECT id FROM polices WHERE assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR famille_id = ANY(get_user_famille_ids()))
        OR is_admin()
    );

CREATE POLICY "avenants_modify_admin" ON avenants_contrat
    FOR INSERT, UPDATE, DELETE USING (is_admin());

-- ============================================================
-- POLICIES AVENANT ASSURES
-- ============================================================
CREATE POLICY "avenant_assures_select" ON avenant_assures
    FOR SELECT USING (
        avenant_id IN (SELECT id FROM avenants_contrat WHERE police_id IN (SELECT id FROM polices WHERE assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR famille_id = ANY(get_user_famille_ids())))
        OR is_admin()
    );

CREATE POLICY "avenant_assures_modify" ON avenant_assures
    FOR ALL USING (is_admin());

-- ============================================================
-- POLICIES DEMANDES CONTRAT
-- ============================================================
CREATE POLICY "demandes_select_own_admin" ON demandes_contrat
    FOR SELECT USING (demandeur_id = auth.uid() OR is_admin());

CREATE POLICY "demandes_insert_own" ON demandes_contrat
    FOR INSERT WITH CHECK (demandeur_id = auth.uid() OR is_admin());

CREATE POLICY "demandes_update_admin" ON demandes_contrat
    FOR UPDATE USING (is_admin());

CREATE POLICY "demandes_delete_admin" ON demandes_contrat
    FOR DELETE USING (is_admin());

-- ============================================================
-- POLICIES DOCUMENTS MÉDICAUX
-- ============================================================
CREATE POLICY "documents_select_family_prestataire" ON documents_medicaux
    FOR SELECT USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR uploaded_by_id = auth.uid()
        OR (consultation_id IN (SELECT id FROM consultations WHERE prestataire_id = get_current_prestataire_id()))
        OR (prestation_id IN (SELECT id FROM prestations WHERE prestataire_id = get_current_prestataire_id()))
        OR is_admin()
    );

CREATE POLICY "documents_insert_family_prestataire" ON documents_medicaux
    FOR INSERT WITH CHECK (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR uploaded_by_id = auth.uid()
        OR is_admin()
    );

CREATE POLICY "documents_update_own_admin" ON documents_medicaux
    FOR UPDATE USING (
        uploaded_by_id = auth.uid()
        OR is_admin()
    ) WITH CHECK (
        uploaded_by_id = auth.uid()
        OR is_admin()
    );

CREATE POLICY "documents_delete_admin" ON documents_medicaux
    FOR DELETE USING (is_admin());

-- ============================================================
-- POLICIES NOTIFICATIONS
-- ============================================================
CREATE POLICY "notifications_select_own" ON notifications
    FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "notifications_insert_system" ON notifications
    FOR INSERT WITH CHECK (true); -- Système insère

CREATE POLICY "notifications_update_own" ON notifications
    FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());

-- ============================================================
-- POLICIES MESSAGES
-- ============================================================
CREATE POLICY "messages_select_room_member" ON messages
    FOR SELECT USING (
        room_id IN (SELECT room_id FROM message_room_members WHERE user_id = auth.uid())
        OR is_admin()
    );

CREATE POLICY "messages_insert_room_member" ON messages
    FOR INSERT WITH CHECK (
        sender_id = auth.uid()
        AND room_id IN (SELECT room_id FROM message_room_members WHERE user_id = auth.uid())
    );

-- ============================================================
-- POLICIES AUDIT LOGS
-- ============================================================
CREATE POLICY "audit_logs_admin_only" ON audit_logs
    FOR SELECT USING (is_admin());

-- ============================================================
-- POLICIES TARIFS
-- ============================================================
CREATE POLICY "tarifs_select_public" ON tarifs
    FOR SELECT USING (actif = TRUE OR is_admin());

CREATE POLICY "tarifs_modify_admin" ON tarifs
    FOR INSERT, UPDATE, DELETE USING (is_admin());

-- ============================================================
-- POLICIES USER FAMILLES
-- ============================================================
CREATE POLICY "user_familles_select_own" ON user_familles
    FOR SELECT USING (user_id = auth.uid() OR is_admin());

CREATE POLICY "user_familles_modify_admin" ON user_familles
    FOR INSERT, UPDATE, DELETE USING (is_admin());

-- ============================================================
-- POLICIES PATIENT PROVIDER ASSIGNMENT
-- ============================================================
CREATE POLICY "ppa_select_prestataire_admin" ON patient_provider_assignment
    FOR SELECT USING (
        prestataire_id = get_current_prestataire_id()
        OR assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR is_admin()
    );

CREATE POLICY "ppa_modify_admin" ON patient_provider_assignment
    FOR INSERT, UPDATE, DELETE USING (is_admin());

-- ============================================================
-- POLICIES PRESTATAIRE SPECIALITES
-- ============================================================
CREATE POLICY "prestataire_specialites_select" ON prestataire_specialites
    FOR SELECT USING (
        prestataire_id IN (SELECT id FROM prestataires WHERE user_id = auth.uid() OR statut = 'ACTIF')
        OR is_admin()
    );

CREATE POLICY "prestataire_specialites_modify_own" ON prestataire_specialites
    FOR INSERT, UPDATE, DELETE USING (
        prestataire_id IN (SELECT id FROM prestataires WHERE user_id = auth.uid())
        OR is_admin()
    );

-- ============================================================
-- POLICIES FAMILLE GARANTIES
-- ============================================================
CREATE POLICY "famille_garanties_select" ON famille_garanties
    FOR SELECT USING (
        famille_id = ANY(get_user_famille_ids())
        OR is_admin()
    );

CREATE POLICY "famille_garanties_modify" ON famille_garanties
    FOR ALL USING (is_admin());

-- ============================================================
-- POLICIES GROUPE GARANTIES
-- ============================================================
CREATE POLICY "groupe_garanties_select" ON groupe_garanties
    FOR SELECT USING (is_admin());

CREATE POLICY "groupe_garanties_modify" ON groupe_garanties
    FOR ALL USING (is_admin());

-- ============================================================
-- POLICIES ASSURE MALADIES CHRONIQUES
-- ============================================================
CREATE POLICY "assure_maladies_select" ON assure_maladies_chroniques
    FOR SELECT USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR is_admin()
    );

CREATE POLICY "assure_maladies_modify" ON assure_maladies_chroniques
    FOR INSERT, UPDATE, DELETE USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR is_admin()
    );

-- ============================================================
-- POLICIES PRESTATAIRE HORAIRES
-- ============================================================
CREATE POLICY "prestataire_horaires_select" ON prestataire_horaires
    FOR SELECT USING (
        prestataire_id IN (SELECT id FROM prestataires WHERE user_id = auth.uid() OR statut = 'ACTIF')
        OR is_admin()
    );

CREATE POLICY "prestataire_horaires_modify" ON prestataire_horaires
    FOR INSERT, UPDATE, DELETE USING (
        prestataire_id IN (SELECT id FROM prestataires WHERE user_id = auth.uid())
        OR is_admin()
    );

-- ============================================================
-- POLICIES RENDEZ-VOUS
-- ============================================================
CREATE POLICY "rdv_select_family_prestataire" ON rendez_vous
    FOR SELECT USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR prestataire_id = get_current_prestataire_id()
        OR is_admin()
    );

CREATE POLICY "rdv_insert_family" ON rendez_vous
    FOR INSERT WITH CHECK (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR is_admin()
    );

CREATE POLICY "rdv_update_family_prestataire" ON rendez_vous
    FOR UPDATE USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR prestataire_id = get_current_prestataire_id()
        OR is_admin()
    ) WITH CHECK (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR prestataire_id = get_current_prestataire_id()
        OR is_admin()
    );

CREATE POLICY "rdv_delete_admin" ON rendez_vous
    FOR DELETE USING (is_admin());

-- ============================================================
-- POLICIES REMBOURSEMENTS
-- ============================================================
CREATE POLICY "remboursements_select_family" ON remboursements
    FOR SELECT USING (
        assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
        OR is_admin()
    );

CREATE POLICY "remboursements_modify_admin" ON remboursements
    FOR INSERT, UPDATE, DELETE USING (is_admin());

-- ============================================================
-- POLICIES CONSULTATION HISTORY
-- ============================================================
CREATE POLICY "consultation_history_select" ON consultation_prestataire_history
    FOR SELECT USING (
        consultation_id IN (SELECT id FROM consultations WHERE assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR prestataire_id = get_current_prestataire_id())
        OR is_admin()
    );

CREATE POLICY "consultation_history_modify" ON consultation_prestataire_history
    FOR ALL USING (is_admin());

-- ============================================================
-- POLICIES MESSAGE ROOM MEMBERS
-- ============================================================
CREATE POLICY "room_members_select_own" ON message_room_members
    FOR SELECT USING (user_id = auth.uid() OR is_admin());

CREATE POLICY "room_members_modify" ON message_room_members
    FOR INSERT, UPDATE, DELETE USING (
        user_id = auth.uid()
        OR is_admin()
    );