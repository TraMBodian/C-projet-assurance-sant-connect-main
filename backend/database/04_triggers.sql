-- ============================================================
-- 04_triggers.sql — Triggers d'intégrité structurelle uniquement
-- updated_at, updated_by, numero auto, validation, audit
-- LOGIQUE MÉTIER DÉPLACÉE VERS BACKEND SERVICES
-- ============================================================

-- ============================================================
-- FONCTION GÉNÉRIQUE updated_at
-- ============================================================
CREATE OR REPLACE FUNCTION trigger_set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- FONCTION GÉNÉRIQUE updated_by (depuis variable de session)
-- ============================================================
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

-- ============================================================
-- FONCTION AUDIT GÉNÉRIQUE
-- ============================================================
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
        WHEN 'INSERT' THEN
            v_action := 'CREATE';
            v_old := NULL;
            v_new := to_jsonb(NEW);
        WHEN 'UPDATE' THEN
            v_action := 'UPDATE';
            v_old := to_jsonb(OLD);
            v_new := to_jsonb(NEW);
        WHEN 'DELETE' THEN
            v_action := 'DELETE';
            v_old := to_jsonb(OLD);
            v_new := NULL;
    END CASE;

    INSERT INTO audit_logs (action, entity_type, entity_id, old_values, new_values, user_id, user_email, ip_address)
    VALUES (v_action, TG_TABLE_NAME, COALESCE(NEW.id, OLD.id), v_old, v_new, current_user_id, current_user_email, current_ip);

    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- FONCTION VALIDATION EMAIL
-- ============================================================
CREATE OR REPLACE FUNCTION validate_email_format()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.email IS NOT NULL AND NEW.email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
        RAISE EXCEPTION 'Format email invalide: %', NEW.email;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- FONCTION VALIDATION DATES (date_fin >= date_debut)
-- ============================================================
CREATE OR REPLACE FUNCTION validate_date_range()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.date_fin IS NOT NULL AND NEW.date_debut IS NOT NULL AND NEW.date_fin < NEW.date_debut THEN
        RAISE EXCEPTION 'date_fin (%) ne peut pas être antérieure à date_debut (%)', NEW.date_fin, NEW.date_debut;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- FONCTION CALCUL MONTANT LIGNE (qté × prix) — DÉTERMINISTE
-- ============================================================
CREATE OR REPLACE FUNCTION calculate_ligne_montant()
RETURNS TRIGGER AS $$
BEGIN
    NEW.montant_total := NEW.quantite * NEW.prix_unitaire;
    NEW.montant_rembourse := ROUND(NEW.montant_total * COALESCE(NEW.taux_remboursement, 100) / 100, 2);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- FONCTION GÉNÉRATION NUMÉRO UNIQUE (annuel séquentiel)
-- ============================================================
CREATE OR REPLACE FUNCTION generate_numero(prefix VARCHAR, table_name VARCHAR, column_name VARCHAR)
RETURNS TRIGGER AS $$
DECLARE
    v_numero VARCHAR(100);
    v_year VARCHAR(4);
    v_seq INTEGER;
BEGIN
    IF NEW.numero IS NULL OR NEW.numero = '' THEN
        v_year := TO_CHAR(CURRENT_DATE, 'YYYY');
        EXECUTE format('SELECT COALESCE(MAX(CAST(SUBSTRING(%I FROM %L) AS INTEGER)), 0) + 1 FROM %I WHERE %I LIKE %L',
            column_name, prefix || v_year || '%', table_name, column_name, prefix || v_year || '%')
        INTO v_seq;
        v_numero := prefix || v_year || LPAD(v_seq::TEXT, 6, '0');
        NEW.numero := v_numero;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- TRIGGERS updated_at (toutes tables avec updated_at)
-- ============================================================

CREATE TRIGGER trg_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();

CREATE TRIGGER trg_familles_updated_at
    BEFORE UPDATE ON familles_assurance
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER trg_groupes_updated_at
    BEFORE UPDATE ON groupes_assurance
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER trg_assures_updated_at
    BEFORE UPDATE ON assures
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();

CREATE TRIGGER trg_prestataires_updated_at
    BEFORE UPDATE ON prestataires
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();

CREATE TRIGGER trg_polices_updated_at
    BEFORE UPDATE ON polices
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();

CREATE TRIGGER trg_sinistres_updated_at
    BEFORE UPDATE ON sinistres
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();

CREATE TRIGGER trg_consultations_updated_at
    BEFORE UPDATE ON consultations
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();

CREATE TRIGGER trg_prescriptions_updated_at
    BEFORE UPDATE ON prescriptions
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();

CREATE TRIGGER trg_prestations_updated_at
    BEFORE UPDATE ON prestations
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();

CREATE TRIGGER trg_lignes_prestation_updated_at
    BEFORE UPDATE ON lignes_prestation
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER trg_paiements_updated_at
    BEFORE UPDATE ON paiements_primes
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();

CREATE TRIGGER trg_avenants_updated_at
    BEFORE UPDATE ON avenants_contrat
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER trg_demandes_updated_at
    BEFORE UPDATE ON demandes_contrat
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER trg_documents_updated_at
    BEFORE UPDATE ON documents_medicaux
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER trg_tarifs_updated_at
    BEFORE UPDATE ON tarifs
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER trg_ppa_updated_at
    BEFORE UPDATE ON patient_provider_assignment
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER trg_prestataire_horaires_updated_at
    BEFORE UPDATE ON prestataire_horaires
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER trg_rdv_updated_at
    BEFORE UPDATE ON rendez_vous
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();

CREATE TRIGGER trg_remboursements_updated_at
    BEFORE UPDATE ON remboursements
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_by();

-- ============================================================
-- TRIGGERS VALIDATION EMAIL
-- ============================================================
CREATE TRIGGER trg_users_validate_email
    BEFORE INSERT OR UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION validate_email_format();

CREATE TRIGGER trg_assures_validate_email
    BEFORE INSERT OR UPDATE ON assures
    FOR EACH ROW EXECUTE FUNCTION validate_email_format();

CREATE TRIGGER trg_prestataires_validate_email
    BEFORE INSERT OR UPDATE ON prestataires
    FOR EACH ROW EXECUTE FUNCTION validate_email_format();

-- ============================================================
-- TRIGGERS VALIDATION DATES
-- ============================================================
CREATE TRIGGER trg_assures_validate_dates
    BEFORE INSERT OR UPDATE ON assures
    FOR EACH ROW EXECUTE FUNCTION validate_date_range();

CREATE TRIGGER trg_polices_validate_dates
    BEFORE INSERT OR UPDATE ON polices
    FOR EACH ROW EXECUTE FUNCTION validate_date_range();

CREATE TRIGGER trg_avenants_validate_dates
    BEFORE INSERT OR UPDATE ON avenants_contrat
    FOR EACH ROW EXECUTE FUNCTION validate_date_range();

CREATE TRIGGER trg_rdv_validate_dates
    BEFORE INSERT OR UPDATE ON rendez_vous
    FOR EACH ROW EXECUTE FUNCTION validate_date_range();

CREATE TRIGGER trg_ppa_validate_dates
    BEFORE INSERT OR UPDATE ON patient_provider_assignment
    FOR EACH ROW EXECUTE FUNCTION validate_date_range();

-- ============================================================
-- TRIGGERS CALCUL MONTANTS LIGNES (déterministes)
-- ============================================================
CREATE TRIGGER trg_lignes_prestation_calculate
    BEFORE INSERT OR UPDATE ON lignes_prestation
    FOR EACH ROW EXECUTE FUNCTION calculate_ligne_montant();

-- ============================================================
-- TRIGGERS GÉNÉRATION NUMÉRO
-- ============================================================
CREATE TRIGGER trg_users_numero
    BEFORE INSERT ON users
    FOR EACH ROW EXECUTE FUNCTION generate_numero('USR', 'users', 'numero');

CREATE TRIGGER trg_assures_numero
    BEFORE INSERT ON assures
    FOR EACH ROW EXECUTE FUNCTION generate_numero('ASS', 'assures', 'numero');

CREATE TRIGGER trg_prestataires_numero
    BEFORE INSERT ON prestataires
    FOR EACH ROW EXECUTE FUNCTION generate_numero('PRE', 'prestataires', 'numero');

CREATE TRIGGER trg_familles_numero
    BEFORE INSERT ON familles_assurance
    FOR EACH ROW EXECUTE FUNCTION generate_numero('FAM', 'familles_assurance', 'numero');

CREATE TRIGGER trg_groupes_numero
    BEFORE INSERT ON groupes_assurance
    FOR EACH ROW EXECUTE FUNCTION generate_numero('GRP', 'groupes_assurance', 'numero');

CREATE TRIGGER trg_polices_numero
    BEFORE INSERT ON polices
    FOR EACH ROW EXECUTE FUNCTION generate_numero('POL', 'polices', 'numero');

CREATE TRIGGER trg_sinistres_numero
    BEFORE INSERT ON sinistres
    FOR EACH ROW EXECUTE FUNCTION generate_numero('SIN', 'sinistres', 'numero');

CREATE TRIGGER trg_consultations_numero
    BEFORE INSERT ON consultations
    FOR EACH ROW EXECUTE FUNCTION generate_numero('CON', 'consultations', 'numero');

CREATE TRIGGER trg_prescriptions_numero
    BEFORE INSERT ON prescriptions
    FOR EACH ROW EXECUTE FUNCTION generate_numero('PRS', 'prescriptions', 'numero');

CREATE TRIGGER trg_prestations_numero
    BEFORE INSERT ON prestations
    FOR EACH ROW EXECUTE FUNCTION generate_numero('PST', 'prestations', 'numero');

CREATE TRIGGER trg_paiements_numero
    BEFORE INSERT ON paiements_primes
    FOR EACH ROW EXECUTE FUNCTION generate_numero('PAY', 'paiements_primes', 'numero');

CREATE TRIGGER trg_avenants_numero
    BEFORE INSERT ON avenants_contrat
    FOR EACH ROW EXECUTE FUNCTION generate_numero('AVE', 'avenants_contrat', 'numero');

CREATE TRIGGER trg_demandes_numero
    BEFORE INSERT ON demandes_contrat
    FOR EACH ROW EXECUTE FUNCTION generate_numero('DEM', 'demandes_contrat', 'numero');

CREATE TRIGGER trg_rdv_numero
    BEFORE INSERT ON rendez_vous
    FOR EACH ROW EXECUTE FUNCTION generate_numero('RDV', 'rendez_vous', 'numero');

CREATE TRIGGER trg_remboursements_numero
    BEFORE INSERT ON remboursements
    FOR EACH ROW EXECUTE FUNCTION generate_numero('RMB', 'remboursements', 'numero');

-- ============================================================
-- TRIGGERS AUDIT (tables critiques uniquement)
-- ============================================================
CREATE TRIGGER trg_users_audit
    AFTER INSERT OR UPDATE OR DELETE ON users
    FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();

CREATE TRIGGER trg_assures_audit
    AFTER INSERT OR UPDATE OR DELETE ON assures
    FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();

CREATE TRIGGER trg_prestataires_audit
    AFTER INSERT OR UPDATE OR DELETE ON prestataires
    FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();

CREATE TRIGGER trg_polices_audit
    AFTER INSERT OR UPDATE OR DELETE ON polices
    FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();

CREATE TRIGGER trg_sinistres_audit
    AFTER INSERT OR UPDATE OR DELETE ON sinistres
    FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();

CREATE TRIGGER trg_consultations_audit
    AFTER INSERT OR UPDATE OR DELETE ON consultations
    FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();

CREATE TRIGGER trg_prestations_audit
    AFTER INSERT OR UPDATE OR DELETE ON prestations
    FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();

CREATE TRIGGER trg_paiements_audit
    AFTER INSERT OR UPDATE OR DELETE ON paiements_primes
    FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();

CREATE TRIGGER trg_avenants_audit
    AFTER INSERT OR UPDATE OR DELETE ON avenants_contrat
    FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();

CREATE TRIGGER trg_documents_audit
    AFTER INSERT OR UPDATE OR DELETE ON documents_medicaux
    FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();

CREATE TRIGGER trg_ppa_audit
    AFTER INSERT OR UPDATE OR DELETE ON patient_provider_assignment
    FOR EACH ROW EXECUTE FUNCTION trigger_audit_log();