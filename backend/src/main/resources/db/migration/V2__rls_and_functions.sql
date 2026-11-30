-- ============================================================
-- Flyway V2 — RLS, Triggers d'intégrité, Functions RPC (read-only)
-- S'exécute APRÈS V1__complete_schema.sql
-- LOGIQUE MÉTIER DANS BACKEND SERVICES (Java)
-- ============================================================

-- ============================================================
-- SHIM AUTH SUPABASE (dev local sans Supabase)
-- En production Supabase fournit déjà le schéma auth et auth.uid().
-- Ici on les crée de façon idempotente pour que les RLS ci-dessous
-- puissent référencer auth.uid() sur un Postgres local.
-- ============================================================
CREATE SCHEMA IF NOT EXISTS auth;
CREATE OR REPLACE FUNCTION auth.uid() RETURNS uuid
LANGUAGE sql STABLE AS $$
    SELECT NULL::uuid;
$$;

-- Rôles Supabase (dev local) pour les GRANT EXECUTE ci-dessous.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN CREATE ROLE anon; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN CREATE ROLE authenticated; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN CREATE ROLE service_role; END IF;
END $$;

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
-- POLICIES RLS (sélection essentielles)
-- ============================================================

-- Users
CREATE POLICY "users_select_own" ON users FOR SELECT USING (id = auth.uid() OR is_admin());
CREATE POLICY "users_update_own" ON users FOR UPDATE USING (id = auth.uid() OR is_admin()) WITH CHECK (id = auth.uid() OR is_admin());
CREATE POLICY "users_insert_admin" ON users FOR INSERT WITH CHECK (is_admin());

-- Refresh tokens
CREATE POLICY "refresh_tokens_own" ON refresh_tokens FOR ALL USING (user_id = auth.uid() OR is_admin());

-- Active sessions
CREATE POLICY "active_sessions_own" ON active_sessions FOR ALL USING (user_id = auth.uid() OR is_admin());

-- Familles
CREATE POLICY "familles_select_member" ON familles_assurance FOR SELECT USING (id = ANY(get_user_famille_ids()) OR is_admin());
CREATE POLICY "familles_modify_admin" ON familles_assurance FOR ALL USING (is_admin());

-- Groupes
CREATE POLICY "groupes_select_member" ON groupes_assurance FOR SELECT USING (contact_rh_id = auth.uid() OR is_admin());
CREATE POLICY "groupes_modify_admin" ON groupes_assurance FOR ALL USING (is_admin());

-- Assures
CREATE POLICY "assures_select_family" ON assures FOR SELECT USING (
    famille_id = ANY(get_user_famille_ids())
    OR id IN (SELECT assure_id FROM patient_provider_assignment WHERE prestataire_id = get_current_prestataire_id() AND statut = 'ACTIVE')
    OR is_admin()
);
CREATE POLICY "assures_insert_admin" ON assures FOR INSERT WITH CHECK (is_admin());
CREATE POLICY "assures_update_family_admin" ON assures FOR UPDATE USING (
    famille_id = ANY(get_user_famille_ids()) OR is_admin()
) WITH CHECK (famille_id = ANY(get_user_famille_ids()) OR is_admin());

-- Prestataires
CREATE POLICY "prestataires_select_public" ON prestataires FOR SELECT USING (statut = 'ACTIF' OR user_id = auth.uid() OR is_admin());
CREATE POLICY "prestataires_modify_own_admin" ON prestataires FOR ALL USING (user_id = auth.uid() OR is_admin());

-- Polices
CREATE POLICY "polices_select_family" ON polices FOR SELECT USING (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
    OR famille_id = ANY(get_user_famille_ids())
    OR is_admin()
);
CREATE POLICY "polices_modify_admin" ON polices FOR ALL USING (is_admin());

-- Sinistres
CREATE POLICY "sinistres_select_family" ON sinistres FOR SELECT USING (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR is_admin()
);
CREATE POLICY "sinistres_insert_family" ON sinistres FOR INSERT WITH CHECK (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR is_admin()
);
CREATE POLICY "sinistres_update_family_admin" ON sinistres FOR UPDATE USING (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR is_admin()
) WITH CHECK (assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR is_admin());

-- Consultations
CREATE POLICY "consultations_select_family_prestataire" ON consultations FOR SELECT USING (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
    OR prestataire_id = get_current_prestataire_id()
    OR is_admin()
);
CREATE POLICY "consultations_insert_family_prestataire" ON consultations FOR INSERT WITH CHECK (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
    OR prestataire_id = get_current_prestataire_id()
    OR is_admin()
);
CREATE POLICY "consultations_update_family_prestataire" ON consultations FOR UPDATE USING (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
    OR prestataire_id = get_current_prestataire_id()
    OR is_admin()
) WITH CHECK (assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR prestataire_id = get_current_prestataire_id() OR is_admin());

-- Prescriptions
CREATE POLICY "prescriptions_select_family_prestataire" ON prescriptions FOR SELECT USING (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
    OR prestataire_id = get_current_prestataire_id()
    OR is_admin()
);
CREATE POLICY "prescriptions_insert_prestataire" ON prescriptions FOR INSERT WITH CHECK (prestataire_id = get_current_prestataire_id() OR is_admin());
CREATE POLICY "prescriptions_update_prestataire" ON prescriptions FOR UPDATE USING (prestataire_id = get_current_prestataire_id() OR is_admin()) WITH CHECK (prestataire_id = get_current_prestataire_id() OR is_admin());

-- Prestations
CREATE POLICY "prestations_select_family_prestataire" ON prestations FOR SELECT USING (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
    OR prestataire_id = get_current_prestataire_id()
    OR is_admin()
);
CREATE POLICY "prestations_insert_prestataire" ON prestations FOR INSERT WITH CHECK (prestataire_id = get_current_prestataire_id() OR is_admin());
CREATE POLICY "prestations_update_prestataire" ON prestations FOR UPDATE USING (prestataire_id = get_current_prestataire_id() OR is_admin()) WITH CHECK (prestataire_id = get_current_prestataire_id() OR is_admin());

-- Paiements
CREATE POLICY "paiements_select_family" ON paiements_primes FOR SELECT USING (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR is_admin()
);
CREATE POLICY "paiements_modify_admin" ON paiements_primes FOR ALL USING (is_admin());

-- Documents
CREATE POLICY "documents_select_family_prestataire" ON documents_medicaux FOR SELECT USING (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
    OR uploaded_by_id = auth.uid()
    OR (consultation_id IN (SELECT id FROM consultations WHERE prestataire_id = get_current_prestataire_id()))
    OR (prestation_id IN (SELECT id FROM prestations WHERE prestataire_id = get_current_prestataire_id()))
    OR is_admin()
);
CREATE POLICY "documents_insert_family_prestataire" ON documents_medicaux FOR INSERT WITH CHECK (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
    OR uploaded_by_id = auth.uid()
    OR is_admin()
);

-- Notifications
CREATE POLICY "notifications_select_own" ON notifications FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "notifications_insert_system" ON notifications FOR INSERT WITH CHECK (true);
CREATE POLICY "notifications_update_own" ON notifications FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());

-- Messages
CREATE POLICY "messages_select_room_member" ON messages FOR SELECT USING (
    room_id IN (SELECT room_id FROM message_room_members WHERE user_id = auth.uid()) OR is_admin()
);
CREATE POLICY "messages_insert_room_member" ON messages FOR INSERT WITH CHECK (
    sender_id = auth.uid() AND room_id IN (SELECT room_id FROM message_room_members WHERE user_id = auth.uid())
);

-- Audit logs
CREATE POLICY "audit_logs_admin_only" ON audit_logs FOR SELECT USING (is_admin());

-- Tarifs
CREATE POLICY "tarifs_select_public" ON tarifs FOR SELECT USING (actif = TRUE OR is_admin());
CREATE POLICY "tarifs_modify_admin" ON tarifs FOR ALL USING (is_admin());

-- User familles
CREATE POLICY "user_familles_select_own" ON user_familles FOR SELECT USING (user_id = auth.uid() OR is_admin());
CREATE POLICY "user_familles_modify_admin" ON user_familles FOR ALL USING (is_admin());

-- Patient provider assignment
CREATE POLICY "ppa_select_prestataire_admin" ON patient_provider_assignment FOR SELECT USING (
    prestataire_id = get_current_prestataire_id()
    OR assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
    OR is_admin()
);
CREATE POLICY "ppa_modify_admin" ON patient_provider_assignment FOR ALL USING (is_admin());

-- Rendez-vous
CREATE POLICY "rdv_select_family_prestataire" ON rendez_vous FOR SELECT USING (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
    OR prestataire_id = get_current_prestataire_id()
    OR is_admin()
);
CREATE POLICY "rdv_insert_family" ON rendez_vous FOR INSERT WITH CHECK (assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR is_admin());
CREATE POLICY "rdv_update_family_prestataire" ON rendez_vous FOR UPDATE USING (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids()))
    OR prestataire_id = get_current_prestataire_id()
    OR is_admin()
) WITH CHECK (assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR prestataire_id = get_current_prestataire_id() OR is_admin());

-- Remboursements
CREATE POLICY "remboursements_select_family" ON remboursements FOR SELECT USING (
    assure_id IN (SELECT id FROM assures WHERE famille_id = ANY(get_user_famille_ids())) OR is_admin()
);
CREATE POLICY "remboursements_modify_admin" ON remboursements FOR ALL USING (is_admin());

-- ============================================================
-- TRIGGERS & FONCTIONS D'INTÉGRITÉ (pas de logique métier)
-- ============================================================

-- Trigger updated_at générique
CREATE OR REPLACE FUNCTION trigger_set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION trigger_set_updated_by()
RETURNS TRIGGER AS $$
DECLARE
    current_user_id UUID;
BEGIN
    current_user_id := NULLIF(current_setting('app.current_user_id', true), '')::UUID;
    IF current_user_id IS NOT NULL THEN
        NEW.updated_by = current_user_id;
    END IF;
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger audit
CREATE OR REPLACE FUNCTION trigger_audit_log()
RETURNS TRIGGER AS $$
DECLARE
    current_user_id UUID;
    current_user_email VARCHAR(255);
    current_ip INET;
    v_action VARCHAR(50);
    v_old JSONB;
    v_new JSONB;
BEGIN
    current_user_id := NULLIF(current_setting('app.current_user_id', true), '')::UUID;
    current_user_email := NULLIF(current_setting('app.current_user_email', true), '');
    current_ip := NULLIF(current_setting('app.current_ip', true), '')::INET;

    CASE TG_OP
        WHEN 'INSERT' THEN v_action := 'CREATE'; v_old := NULL; v_new := to_jsonb(NEW);
        WHEN 'UPDATE' THEN v_action := 'UPDATE'; v_old := to_jsonb(OLD); v_new := to_jsonb(NEW);
        WHEN 'DELETE' THEN v_action := 'DELETE'; v_old := to_jsonb(OLD); v_new := NULL;
    END CASE;

    INSERT INTO audit_logs (action, entity_type, entity_id, old_values, new_values, user_id, user_email, ip_address)
    VALUES (v_action, TG_TABLE_NAME, COALESCE(NEW.id, OLD.id), v_old, v_new, current_user_id, current_user_email, current_ip);

    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Validation email
CREATE OR REPLACE FUNCTION validate_email_format()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.email IS NOT NULL AND NEW.email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
        RAISE EXCEPTION 'Format email invalide: %', NEW.email;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Validation dates
CREATE OR REPLACE FUNCTION validate_date_range()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.date_fin IS NOT NULL AND NEW.date_debut IS NOT NULL AND NEW.date_fin < NEW.date_debut THEN
        RAISE EXCEPTION 'date_fin ne peut pas être antérieure à date_debut';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Calcul montant ligne (déterministes)
CREATE OR REPLACE FUNCTION calculate_ligne_montant()
RETURNS TRIGGER AS $$
BEGIN
    NEW.montant_total := NEW.quantite * NEW.prix_unitaire;
    NEW.montant_rembourse := ROUND(NEW.montant_total * COALESCE(NEW.taux_remboursement, 100) / 100, 2);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Génération numéro
CREATE OR REPLACE FUNCTION generate_numero()
RETURNS TRIGGER AS $$
DECLARE
    v_numero VARCHAR(100);
    v_year VARCHAR(4);
    v_seq INTEGER;
    v_prefix VARCHAR := TG_ARGV[0];
    v_table VARCHAR := TG_ARGV[1];
    v_column VARCHAR := TG_ARGV[2];
BEGIN
    IF NEW.numero IS NULL OR NEW.numero = '' THEN
        v_year := TO_CHAR(CURRENT_DATE, 'YYYY');
        EXECUTE format('SELECT COALESCE(MAX(CAST(SUBSTRING(%I FROM %L) AS INTEGER)), 0) + 1 FROM %I WHERE %I LIKE %L',
            v_column, v_prefix || v_year || '%', v_table, v_column, v_prefix || v_year || '%')
        INTO v_seq;
        v_numero := v_prefix || v_year || LPAD(v_seq::TEXT, 6, '0');
        NEW.numero := v_numero;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Triggers updated_at
CREATE TRIGGER trg_users_updated_at BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();
CREATE TRIGGER trg_familles_updated_at BEFORE UPDATE ON familles_assurance FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();
CREATE TRIGGER trg_groupes_updated_at BEFORE UPDATE ON groupes_assurance FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();
CREATE TRIGGER trg_assures_updated_at BEFORE UPDATE ON assures FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();
CREATE TRIGGER trg_prestataires_updated_at BEFORE UPDATE ON prestataires FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();
CREATE TRIGGER trg_polices_updated_at BEFORE UPDATE ON polices FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();
CREATE TRIGGER trg_sinistres_updated_at BEFORE UPDATE ON sinistres FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();
CREATE TRIGGER trg_consultations_updated_at BEFORE UPDATE ON consultations FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();
CREATE TRIGGER trg_prescriptions_updated_at BEFORE UPDATE ON prescriptions FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();
CREATE TRIGGER trg_prestations_updated_at BEFORE UPDATE ON prestations FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();
CREATE TRIGGER trg_lignes_prestation_updated_at BEFORE UPDATE ON lignes_prestation FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();
CREATE TRIGGER trg_paiements_updated_at BEFORE UPDATE ON paiements_primes FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();
CREATE TRIGGER trg_avenants_updated_at BEFORE UPDATE ON avenants_contrat FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();
CREATE TRIGGER trg_demandes_updated_at BEFORE UPDATE ON demandes_contrat FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();
CREATE TRIGGER trg_documents_updated_at BEFORE UPDATE ON documents_medicaux FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();
CREATE TRIGGER trg_tarifs_updated_at BEFORE UPDATE ON tarifs FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();
CREATE TRIGGER trg_ppa_updated_at BEFORE UPDATE ON patient_provider_assignment FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();
CREATE TRIGGER trg_rdv_updated_at BEFORE UPDATE ON rendez_vous FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();
CREATE TRIGGER trg_remboursements_updated_at BEFORE UPDATE ON remboursements FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();

-- Triggers validation email
CREATE TRIGGER trg_users_validate_email BEFORE INSERT OR UPDATE ON users FOR EACH ROW EXECUTE FUNCTION validate_email_format();
CREATE TRIGGER trg_assures_validate_email BEFORE INSERT OR UPDATE ON assures FOR EACH ROW EXECUTE FUNCTION validate_email_format();
CREATE TRIGGER trg_prestataires_validate_email BEFORE INSERT OR UPDATE ON prestataires FOR EACH ROW EXECUTE FUNCTION validate_email_format();

-- Triggers validation dates
CREATE TRIGGER trg_assures_validate_dates BEFORE INSERT OR UPDATE ON assures FOR EACH ROW EXECUTE FUNCTION validate_date_range();
CREATE TRIGGER trg_polices_validate_dates BEFORE INSERT OR UPDATE ON polices FOR EACH ROW EXECUTE FUNCTION validate_date_range();
CREATE TRIGGER trg_rdv_validate_dates BEFORE INSERT OR UPDATE ON rendez_vous FOR EACH ROW EXECUTE FUNCTION validate_date_range();

-- Triggers calcul montants lignes
CREATE TRIGGER trg_lignes_prestation_calculate BEFORE INSERT OR UPDATE ON lignes_prestation FOR EACH ROW EXECUTE FUNCTION calculate_ligne_montant();

-- Triggers génération numéro
CREATE TRIGGER trg_assures_numero BEFORE INSERT ON assures FOR EACH ROW EXECUTE FUNCTION generate_numero('ASS', 'assures', 'numero');
CREATE TRIGGER trg_prestataires_numero BEFORE INSERT ON prestataires FOR EACH ROW EXECUTE FUNCTION generate_numero('PRE', 'prestataires', 'numero');
CREATE TRIGGER trg_familles_numero BEFORE INSERT ON familles_assurance FOR EACH ROW EXECUTE FUNCTION generate_numero('FAM', 'familles_assurance', 'numero');
CREATE TRIGGER trg_groupes_numero BEFORE INSERT ON groupes_assurance FOR EACH ROW EXECUTE FUNCTION generate_numero('GRP', 'groupes_assurance', 'numero');
CREATE TRIGGER trg_polices_numero BEFORE INSERT ON polices FOR EACH ROW EXECUTE FUNCTION generate_numero('POL', 'polices', 'numero');
CREATE TRIGGER trg_sinistres_numero BEFORE INSERT ON sinistres FOR EACH ROW EXECUTE FUNCTION generate_numero('SIN', 'sinistres', 'numero');
CREATE TRIGGER trg_consultations_numero BEFORE INSERT ON consultations FOR EACH ROW EXECUTE FUNCTION generate_numero('CON', 'consultations', 'numero');
CREATE TRIGGER trg_prescriptions_numero BEFORE INSERT ON prescriptions FOR EACH ROW EXECUTE FUNCTION generate_numero('PRS', 'prescriptions', 'numero');
CREATE TRIGGER trg_prestations_numero BEFORE INSERT ON prestations FOR EACH ROW EXECUTE FUNCTION generate_numero('PST', 'prestations', 'numero');
CREATE TRIGGER trg_paiements_numero BEFORE INSERT ON paiements_primes FOR EACH ROW EXECUTE FUNCTION generate_numero('PAY', 'paiements_primes', 'numero');
CREATE TRIGGER trg_avenants_numero BEFORE INSERT ON avenants_contrat FOR EACH ROW EXECUTE FUNCTION generate_numero('AVE', 'avenants_contrat', 'numero');
CREATE TRIGGER trg_demandes_numero BEFORE INSERT ON demandes_contrat FOR EACH ROW EXECUTE FUNCTION generate_numero('DEM', 'demandes_contrat', 'numero');
CREATE TRIGGER trg_rdv_numero BEFORE INSERT ON rendez_vous FOR EACH ROW EXECUTE FUNCTION generate_numero('RDV', 'rendez_vous', 'numero');
CREATE TRIGGER trg_remboursements_numero BEFORE INSERT ON remboursements FOR EACH ROW EXECUTE FUNCTION generate_numero('RMB', 'remboursements', 'numero');

-- Triggers audit (tables critiques)
CREATE TRIGGER trg_users_audit AFTER INSERT OR UPDATE OR DELETE ON users FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();
CREATE TRIGGER trg_assures_audit AFTER INSERT OR UPDATE OR DELETE ON assures FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();
CREATE TRIGGER trg_prestataires_audit AFTER INSERT OR UPDATE OR DELETE ON prestataires FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();
CREATE TRIGGER trg_polices_audit AFTER INSERT OR UPDATE OR DELETE ON polices FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();
CREATE TRIGGER trg_sinistres_audit AFTER INSERT OR UPDATE OR DELETE ON sinistres FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();
CREATE TRIGGER trg_prestations_audit AFTER INSERT OR UPDATE OR DELETE ON prestations FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();
CREATE TRIGGER trg_paiements_audit AFTER INSERT OR UPDATE OR DELETE ON paiements_primes FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();
CREATE TRIGGER trg_documents_audit AFTER INSERT OR UPDATE OR DELETE ON documents_medicaux FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();
CREATE TRIGGER trg_ppa_audit AFTER INSERT OR UPDATE OR DELETE ON patient_provider_assignment FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();

-- ============================================================
-- FONCTIONS RPC READ-ONLY (pour Supabase)
-- ============================================================

CREATE OR REPLACE FUNCTION search_assures(
    p_query TEXT DEFAULT NULL, p_famille_id UUID DEFAULT NULL,
    p_statut assure_statut DEFAULT NULL, p_type assure_type DEFAULT NULL,
    p_limit INTEGER DEFAULT 50, p_offset INTEGER DEFAULT 0
)
RETURNS TABLE (id UUID, numero VARCHAR(100), nom VARCHAR(255), prenom VARCHAR(255),
    email VARCHAR(255), telephone VARCHAR(50), date_naissance DATE, sexe sexe_type,
    lien assure_type, statut assure_statut, famille_id UUID, groupe_id UUID,
    prime_mensuelle NUMERIC(15,2), created_at TIMESTAMPTZ) AS $$
BEGIN
    RETURN QUERY
    SELECT a.id, a.numero, a.nom, a.prenom, a.email, a.telephone, a.date_naissance,
           a.sexe, a.lien, a.statut, a.famille_id, a.groupe_id, a.prime_mensuelle, a.created_at
    FROM assures a
    WHERE (p_famille_id IS NULL OR a.famille_id = p_famille_id)
      AND (p_statut IS NULL OR a.statut = p_statut)
      AND (p_type IS NULL OR a.type = p_type)
      AND (p_query IS NULL OR a.nom ILIKE '%'||p_query||'%' OR a.prenom ILIKE '%'||p_query||'%' OR a.numero ILIKE '%'||p_query||'%' OR a.email ILIKE '%'||p_query||'%')
      AND a.famille_id = ANY(get_user_famille_ids())
    ORDER BY a.nom, a.prenom LIMIT p_limit OFFSET p_offset;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION get_assure_dashboard(p_assure_id UUID)
RETURNS TABLE (assure_nom VARCHAR(255), assure_prenom VARCHAR(255), prime_mensuelle NUMERIC(15,2),
    sinistres_en_cours INTEGER, sinistres_annee INTEGER, remboursements_attente NUMERIC(15,2),
    remboursements_annee NUMERIC(15,2), consultations_a_venir INTEGER, prescriptions_valides INTEGER,
    garanties_actives JSONB) AS $$
BEGIN
    RETURN QUERY
    SELECT a.nom, a.prenom, a.prime_mensuelle,
           (SELECT COUNT(*) FROM sinistres s WHERE s.assure_id = a.id AND s.statut IN ('EN_ATTENTE','EN_COURS','EN_INSTRUCTION'))::INTEGER,
           (SELECT COUNT(*) FROM sinistres s WHERE s.assure_id = a.id AND s.date_sinistre >= DATE_TRUNC('year', CURRENT_DATE))::INTEGER,
           COALESCE((SELECT SUM(r.montant_rembourse) FROM remboursements r WHERE r.assure_id = a.id AND r.statut = 'EN_ATTENTE'), 0),
           COALESCE((SELECT SUM(r.montant_rembourse) FROM remboursements r WHERE r.assure_id = a.id AND r.date_traitement >= DATE_TRUNC('year', CURRENT_DATE)), 0),
           (SELECT COUNT(*) FROM rendez_vous rv WHERE rv.assure_id = a.id AND rv.statut IN ('PLANIFIEE','EN_ATTENTE') AND rv.date_debut >= NOW())::INTEGER,
           (SELECT COUNT(*) FROM prescriptions pr WHERE pr.assure_id = a.id AND pr.statut = 'VALIDE' AND (pr.date_fin_validite IS NULL OR pr.date_fin_validite >= CURRENT_DATE))::INTEGER,
           COALESCE(a.garanties, '{}'::JSONB)
    FROM assures a WHERE a.id = p_assure_id AND a.famille_id = ANY(get_user_famille_ids());
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION cleanup_expired_sessions() RETURNS INTEGER AS $$
DECLARE v_count INTEGER; v_tmp INTEGER; BEGIN
    DELETE FROM active_sessions WHERE last_active < NOW() - INTERVAL '30 days'; GET DIAGNOSTICS v_count = ROW_COUNT;
    DELETE FROM refresh_tokens WHERE expires_at < NOW() OR revoked_at IS NOT NULL; GET DIAGNOSTICS v_tmp = ROW_COUNT;
    v_count := v_count + v_tmp;
    RETURN v_count;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION update_polices_status() RETURNS INTEGER AS $$
DECLARE v_count INTEGER; v_tmp INTEGER; BEGIN
    UPDATE polices SET statut='EXPIREE', updated_at=NOW() WHERE statut='ACTIVE' AND date_fin IS NOT NULL AND date_fin<CURRENT_DATE; GET DIAGNOSTICS v_count=ROW_COUNT;
    UPDATE polices SET statut='SUSPENDUE', updated_at=NOW() WHERE statut='ACTIVE' AND date_echeance IS NOT NULL AND date_echeance<CURRENT_DATE; GET DIAGNOSTICS v_tmp=ROW_COUNT;
    v_count := v_count + v_tmp;
    RETURN v_count;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION search_assures TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION get_assure_dashboard TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION cleanup_expired_sessions TO service_role;
GRANT EXECUTE ON FUNCTION update_polices_status TO service_role;

-- ============================================================
-- SEED DATA (tarifs de référence)
-- ============================================================
INSERT INTO tarifs (code, libelle, description, montant, type, specialite, coefficient) VALUES
('CONS-MG-001','Consultation médecin généraliste','Consultation de base',25.00,'CONSULTATION','MEDECIN_GENERALISTE',1.00),
('CONS-MS-001','Consultation médecin spécialiste','Consultation spécialisée',30.00,'CONSULTATION','MEDECIN_SPECIALISTE',1.20),
('CONS-DENT-001','Consultation chirurgien-dentiste','Examen bucco-dentaire',23.00,'CONSULTATION','DENTISTE',1.00),
('CONS-OPH-001','Consultation ophtalmologue','Examen vue',30.00,'CONSULTATION','OPHTALMOLOGUE',1.20),
('TEL-MG-001','Téléconsultation médecin généraliste','À distance',25.00,'CONSULTATION','MEDECIN_GENERALISTE',1.00),
('LAB-NFS-001','Numération formule sanguine','NFS',12.00,'ANALYSES','LABORATOIRE_ANALYSES',1.00),
('LAB-BIO-001','Bilan biologique standard','Glycémie, créatinine, lipidique',25.00,'ANALYSES','LABORATOIRE_ANALYSES',1.00),
('IMG-RAD-001','Radiographie standard','1 incidence',25.00,'IMAGERIE','CENTRE_IMAGERIE',1.00),
('IMG-ECHO-001','Échographie abdominale','Complète',55.00,'IMAGERIE','CENTRE_IMAGERIE',1.00),
('IMG-SCAN-001','Scanner sans injection','1 région',80.00,'IMAGERIE','CENTRE_IMAGERIE',1.00),
('IMG-IRM-001','IRM sans injection','1 région',150.00,'IMAGERIE','CENTRE_IMAGERIE',1.00),
('DENT-SCA-001','Détartrage','1 par an remboursé',28.92,'ACTE_MEDICAL','DENTISTE',1.00),
('DENT-CAR-001','Soin carie 1 face','Composite',25.00,'ACTE_MEDICAL','DENTISTE',1.00),
('KIN-REED-001','Séance rééducation','Par séance',16.13,'KINESITHERAPIE','KINESITHERAPEUTE',1.00),
('ORT-SEA-001','Séance orthophonie','Rééducation',25.00,'ORTHOPHONIE','ORTHOPHONISTE',1.00),
('TRS-VSL-001','Transport VSL','Aller simple < 50km',60.00,'TRANSPORT_SANITAIRE','AUTRE',1.00),
('HOS-JOUR-001','Hospitalisation complète','Par jour (soins)',800.00,'HOSPITALISATION','HOPITAL',1.00),
('INF-INJ-001','Injection sous-cutanée/IM','À domicile',8.00,'SOINS_INFIRMIERS','INFIRMIER',1.00),
('PHAR-MED-001','Médicament remboursable 65%','Taux standard',0.00,'PHARMACIE','PHARMACIE',0.65),
('PHAR-MED-002','Médicament remboursable 30%','SMR modéré',0.00,'PHARMACIE','PHARMACIE',0.30)
ON CONFLICT (code) DO UPDATE SET libelle=EXCLUDED.libelle, montant=EXCLUDED.montant, coefficient=EXCLUDED.coefficient, actif=TRUE, updated_at=NOW();

-- Utilisateurs système
INSERT INTO users (id, email, password_hash, full_name, role, status, email_verified, created_at) VALUES
('00000000-0000-0000-0000-000000000001','system@assurance-sante.com','$2b$12$systemhash','Système Automatisé','SUPER_ADMIN','ACTIF',TRUE,NOW()),
('00000000-0000-0000-0000-000000000002','cron@assurance-sante.com','$2b$12$cronhash','Job Cron','SUPER_ADMIN','ACTIF',TRUE,NOW())
ON CONFLICT (id) DO NOTHING;

-- Table référence maladies chroniques
CREATE TABLE IF NOT EXISTS ref_maladies_chroniques (
    code_cim10 VARCHAR(20) PRIMARY KEY, libelle VARCHAR(255) NOT NULL,
    ald_numero INTEGER, exoneree_par_defaut BOOLEAN DEFAULT TRUE
);
INSERT INTO ref_maladies_chroniques (code_cim10, libelle, ald_numero, exoneree_par_defaut) VALUES
('E10','Diabète insulinodépendant',1,TRUE),('E11','Diabète non insulinodépendant',2,TRUE),
('I10','Hypertension artérielle essentielle',3,TRUE),('I25','Cardiopathie ischémique chronique',4,TRUE),
('J45','Asthme',5,TRUE),('J44','BPCO',6,TRUE),('C00-C97','Cancers',7,TRUE),
('G35','Sclérose en plaques',8,TRUE),('G40','Épilepsie',9,TRUE),
('M05-M06','Polyarthrite rhumatoïde',10,TRUE),('N18','Insuffisance rénale chronique',11,TRUE),
('K50','Maladie de Crohn',12,TRUE),('K51','Rectocolite hémorragique',13,TRUE),
('D56','Thalassémie',14,TRUE),('D57','Drépanocytose',15,TRUE),
('E84','Mucoviscidose',16,TRUE),('F20','Schizophrénie',17,TRUE),
('F31','Trouble bipolaire',18,TRUE),('G20','Maladie de Parkinson',19,TRUE),
('G30','Maladie d''Alzheimer',20,TRUE)
ON CONFLICT (code_cim10) DO UPDATE SET libelle=EXCLUDED.libelle, ald_numero=EXCLUDED.ald_numero;