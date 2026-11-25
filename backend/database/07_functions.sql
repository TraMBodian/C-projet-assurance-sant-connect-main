-- ============================================================
-- 07_functions.sql — Fonctions RPC Supabase (LECTURE SEULE)
-- Recherche, dashboard — PAS de logique métier mutante
-- Logique métier (calculs, éligibilité, workflows) → Backend Services
-- ============================================================

-- ============================================================
-- RECHERCHE ASSURÉS (full-text + filtres) — RPC READ
-- ============================================================
CREATE OR REPLACE FUNCTION search_assures(
    p_query TEXT DEFAULT NULL,
    p_famille_id UUID DEFAULT NULL,
    p_statut assure_statut DEFAULT NULL,
    p_type assure_type DEFAULT NULL,
    p_limit INTEGER DEFAULT 50,
    p_offset INTEGER DEFAULT 0
)
RETURNS TABLE (
    id UUID,
    numero VARCHAR(100),
    nom VARCHAR(255),
    prenom VARCHAR(255),
    email VARCHAR(255),
    telephone VARCHAR(50),
    date_naissance DATE,
    sexe sexe_type,
    lien assure_type,
    statut assure_statut,
    famille_id UUID,
    groupe_id UUID,
    prime_mensuelle NUMERIC(15,2),
    created_at TIMESTAMPTZ
) AS $$
BEGIN
    RETURN QUERY
    SELECT a.id, a.numero, a.nom, a.prenom, a.email, a.telephone,
           a.date_naissance, a.sexe, a.lien, a.statut,
           a.famille_id, a.groupe_id, a.prime_mensuelle, a.created_at
    FROM assures a
    WHERE (p_famille_id IS NULL OR a.famille_id = p_famille_id)
      AND (p_statut IS NULL OR a.statut = p_statut)
      AND (p_type IS NULL OR a.type = p_type)
      AND (p_query IS NULL OR
           a.nom ILIKE '%' || p_query || '%' OR
           a.prenom ILIKE '%' || p_query || '%' OR
           a.numero ILIKE '%' || p_query || '%' OR
           a.email ILIKE '%' || p_query || '%')
      AND a.famille_id = ANY(get_user_famille_ids())
    ORDER BY a.nom, a.prenom
    LIMIT p_limit OFFSET p_offset;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- RECHERCHE PRESTATAIRES (géolocalisation + spécialité) — RPC READ
-- ============================================================
CREATE OR REPLACE FUNCTION search_prestataires(
    p_query TEXT DEFAULT NULL,
    p_type prestataire_type DEFAULT NULL,
    p_specialite VARCHAR(255) DEFAULT NULL,
    p_ville VARCHAR(100) DEFAULT NULL,
    p_code_postal VARCHAR(10) DEFAULT NULL,
    p_latitude NUMERIC(10,8) DEFAULT NULL,
    p_longitude NUMERIC(11,8) DEFAULT NULL,
    p_rayon_km NUMERIC(6,2) DEFAULT 50,
    p_limit INTEGER DEFAULT 50,
    p_offset INTEGER DEFAULT 0
)
RETURNS TABLE (
    id UUID,
    numero VARCHAR(100),
    nom VARCHAR(255),
    type prestataire_type,
    specialite VARCHAR(255),
    email VARCHAR(255),
    telephone VARCHAR(50),
    adresse TEXT,
    ville VARCHAR(100),
    code_postal VARCHAR(10),
    latitude NUMERIC(10,8),
    longitude NUMERIC(11,8),
    conventionne BOOLEAN,
    distance_km NUMERIC(6,2),
    statut entity_status
) AS $$
BEGIN
    RETURN QUERY
    SELECT p.id, p.numero, p.nom, p.type, p.specialite, p.email,
           p.telephone, p.adresse, p.ville, p.code_postal,
           p.latitude, p.longitude, p.conventionne,
           CASE
               WHEN p_latitude IS NOT NULL AND p_longitude IS NOT NULL
                    AND p.latitude IS NOT NULL AND p.longitude IS NOT NULL
               THEN ROUND(
                   6371 * acos(
                       cos(radians(p_latitude)) * cos(radians(p.latitude)) *
                       cos(radians(p.longitude) - radians(p_longitude)) +
                       sin(radians(p_latitude)) * sin(radians(p.latitude))
                   )::numeric, 2
               )
               ELSE NULL
           END AS distance_km,
           p.statut
    FROM prestataires p
    WHERE p.statut = 'ACTIF'
      AND (p_type IS NULL OR p.type = p_type)
      AND (p_specialite IS NULL OR p.specialite ILIKE '%' || p_specialite || '%')
      AND (p_ville IS NULL OR p.ville ILIKE '%' || p_ville || '%')
      AND (p_code_postal IS NULL OR p.code_postal = p_code_postal)
      AND (p_query IS NULL OR
           p.nom ILIKE '%' || p_query || '%' OR
           p.specialite ILIKE '%' || p_query || '%' OR
           p.numero ILIKE '%' || p_query || '%')
      AND (p_latitude IS NULL OR p_longitude IS NULL OR
           (p.latitude IS NOT NULL AND p.longitude IS NOT NULL AND
            6371 * acos(
                cos(radians(p_latitude)) * cos(radians(p.latitude)) *
                cos(radians(p.longitude) - radians(p_longitude)) +
                sin(radians(p_latitude)) * sin(radians(p.latitude))
            ) <= p_rayon_km))
    ORDER BY distance_km NULLS LAST, p.nom
    LIMIT p_limit OFFSET p_offset;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- DASHBOARD ASSURÉ : STATISTIQUES (READ ONLY) — RPC READ
-- ============================================================
CREATE OR REPLACE FUNCTION get_assure_dashboard(p_assure_id UUID)
RETURNS TABLE (
    assure_nom VARCHAR(255),
    assure_prenom VARCHAR(255),
    prime_mensuelle NUMERIC(15,2),
    sinistres_en_cours INTEGER,
    sinistres_annee_courante INTEGER,
    remboursements_en_attente NUMERIC(15,2),
    remboursements_annee_courante NUMERIC(15,2),
    consultations_a_venir INTEGER,
    prescriptions_valides INTEGER,
    garanties_actives JSONB
) AS $$
BEGIN
    RETURN QUERY
    SELECT a.nom, a.prenom, a.prime_mensuelle,
           (SELECT COUNT(*) FROM sinistres s WHERE s.assure_id = a.id AND s.statut IN ('EN_ATTENTE', 'EN_COURS', 'EN_INSTRUCTION'))::INTEGER,
           (SELECT COUNT(*) FROM sinistres s WHERE s.assure_id = a.id AND s.date_sinistre >= DATE_TRUNC('year', CURRENT_DATE))::INTEGER,
           COALESCE((SELECT SUM(r.montant_rembourse) FROM remboursements r WHERE r.assure_id = a.id AND r.statut = 'EN_ATTENTE'), 0),
           COALESCE((SELECT SUM(r.montant_rembourse) FROM remboursements r WHERE r.assure_id = a.id AND r.date_traitement >= DATE_TRUNC('year', CURRENT_DATE)), 0),
           (SELECT COUNT(*) FROM rendez_vous rv WHERE rv.assure_id = a.id AND rv.statut IN ('PLANIFIEE', 'EN_ATTENTE') AND rv.date_debut >= NOW())::INTEGER,
           (SELECT COUNT(*) FROM prescriptions pr WHERE pr.assure_id = a.id AND pr.statut = 'VALIDE' AND (pr.date_fin_validite IS NULL OR pr.date_fin_validite >= CURRENT_DATE))::INTEGER,
           COALESCE(a.garanties, '{}'::JSONB)
    FROM assures a
    WHERE a.id = p_assure_id
      AND a.famille_id = ANY(get_user_famille_ids());
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- DASHBOARD PRESTATAIRE : PATIENTS + RDV + PRESTATIONS — RPC READ
-- ============================================================
CREATE OR REPLACE FUNCTION get_prestataire_dashboard(p_prestataire_id UUID)
RETURNS TABLE (
    patients_actifs INTEGER,
    rdv_aujourd_hui INTEGER,
    rdv_a_venir INTEGER,
    prestations_en_attente INTEGER,
    prestations_mois_courant INTEGER,
    ca_mois_courant NUMERIC(15,2)
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        (SELECT COUNT(DISTINCT assure_id) FROM patient_provider_assignment
         WHERE prestataire_id = p_prestataire_id AND statut = 'ACTIVE'
           AND (valid_to IS NULL OR valid_to >= CURRENT_DATE))::INTEGER,
        (SELECT COUNT(*) FROM rendez_vous rv
         WHERE rv.prestataire_id = p_prestataire_id
           AND rv.date_debut >= CURRENT_DATE
           AND rv.date_debut < CURRENT_DATE + INTERVAL '1 day'
           AND rv.statut IN ('PLANIFIEE', 'EN_ATTENTE'))::INTEGER,
        (SELECT COUNT(*) FROM rendez_vous rv
         WHERE rv.prestataire_id = p_prestataire_id
           AND rv.date_debut >= NOW()
           AND rv.statut IN ('PLANIFIEE', 'EN_ATTENTE'))::INTEGER,
        (SELECT COUNT(*) FROM prestations p
         WHERE p.prestataire_id = p_prestataire_id
           AND p.statut = 'EN_ATTENTE')::INTEGER,
        (SELECT COUNT(*) FROM prestations p
         WHERE p.prestataire_id = p_prestataire_id
           AND p.date_prestation >= DATE_TRUNC('month', CURRENT_DATE)
           AND p.date_prestation < DATE_TRUNC('month', CURRENT_DATE) + INTERVAL '1 month')::INTEGER,
        COALESCE((SELECT SUM(p.montant) FROM prestations p
         WHERE p.prestataire_id = p_prestataire_id
           AND p.date_prestation >= DATE_TRUNC('month', CURRENT_DATE)
           AND p.date_prestation < DATE_TRUNC('month', CURRENT_DATE) + INTERVAL '1 month'
           AND p.statut IN ('VALIDEE', 'FACTUREE', 'REMBOURSEE')), 0);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- EXPORT DONNÉES ASSURÉ (RGPD) — RPC READ
-- ============================================================
CREATE OR REPLACE FUNCTION export_assure_data(p_assure_id UUID)
RETURNS JSONB AS $$
DECLARE
    v_result JSONB := '{}'::JSONB;
BEGIN
    SELECT jsonb_build_object(
        'assure', to_jsonb(a),
        'beneficiaires', COALESCE((SELECT jsonb_agg(to_jsonb(ab)) FROM assure_beneficiaires ab WHERE ab.assure_id = a.id), '[]'),
        'polices', COALESCE((SELECT jsonb_agg(to_jsonb(p)) FROM polices p WHERE p.assure_id = a.id OR p.famille_id = a.famille_id), '[]'),
        'sinistres', COALESCE((SELECT jsonb_agg(to_jsonb(s)) FROM sinistres s WHERE s.assure_id = a.id), '[]'),
        'consultations', COALESCE((SELECT jsonb_agg(to_jsonb(c)) FROM consultations c WHERE c.assure_id = a.id), '[]'),
        'prescriptions', COALESCE((SELECT jsonb_agg(to_jsonb(pr)) FROM prescriptions pr WHERE pr.assure_id = a.id), '[]'),
        'prestations', COALESCE((SELECT jsonb_agg(to_jsonb(pt)) FROM prestations pt WHERE pt.assure_id = a.id), '[]'),
        'documents', COALESCE((SELECT jsonb_agg(to_jsonb(d)) FROM documents_medicaux d WHERE d.assure_id = a.id), '[]'),
        'remboursements', COALESCE((SELECT jsonb_agg(to_jsonb(r)) FROM remboursements r WHERE r.assure_id = a.id), '[]'),
        'paiements', COALESCE((SELECT jsonb_agg(to_jsonb(pay)) FROM paiements_primes pay WHERE pay.assure_id = a.id), '[]'),
        'maladies_chroniques', COALESCE((SELECT jsonb_agg(to_jsonb(mc)) FROM assure_maladies_chroniques mc WHERE mc.assure_id = a.id), '[]')
    ) INTO v_result
    FROM assures a
    WHERE a.id = p_assure_id;

    RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- NETTOYAGE SESSIONS EXPIRÉES (job cron) — MAINTENANCE
-- ============================================================
CREATE OR REPLACE FUNCTION cleanup_expired_sessions()
RETURNS INTEGER AS $$
DECLARE
    v_count INTEGER;
BEGIN
    DELETE FROM active_sessions
    WHERE last_active < NOW() - INTERVAL '30 days';
    GET DIAGNOSTICS v_count = ROW_COUNT;

    DELETE FROM refresh_tokens
    WHERE expires_at < NOW() OR revoked_at IS NOT NULL;
    GET DIAGNOSTICS v_count = v_count + ROW_COUNT;

    RETURN v_count;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- MISE À JOUR STATUTS POLICES (job cron quotidien) — MAINTENANCE
-- ============================================================
CREATE OR REPLACE FUNCTION update_polices_status()
RETURNS INTEGER AS $$
DECLARE
    v_count INTEGER;
BEGIN
    UPDATE polices
    SET statut = 'EXPIREE', updated_at = NOW()
    WHERE statut = 'ACTIVE' AND date_fin IS NOT NULL AND date_fin < CURRENT_DATE;
    GET DIAGNOSTICS v_count = ROW_COUNT;

    UPDATE polices
    SET statut = 'SUSPENDUE', updated_at = NOW()
    WHERE statut = 'ACTIVE' AND date_echeance IS NOT NULL AND date_echeance < CURRENT_DATE;
    GET DIAGNOSTICS v_count = v_count + ROW_COUNT;

    RETURN v_count;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================
-- GRANT EXECUTE SUR FONCTIONS RPC (pour Supabase)
-- ============================================================
GRANT EXECUTE ON FUNCTION search_assures TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION search_prestataires TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION get_assure_dashboard TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION get_prestataire_dashboard TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION export_assure_data TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION cleanup_expired_sessions TO service_role;
GRANT EXECUTE ON FUNCTION update_polices_status TO service_role;