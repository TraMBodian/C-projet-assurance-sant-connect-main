-- ============================================================
-- Flyway V1 — Schéma complet assurance santé (Supabase/PostgreSQL)
-- Remplace V1__initial_schema.sql + V2__patient_provider_assignment.sql
-- À placer dans backend/src/main/resources/db/migration/
-- ============================================================

-- Extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================================
-- ENUMS
-- ============================================================
CREATE TYPE user_role AS ENUM (
    'SUPER_ADMIN', 'ADMIN', 'GESTIONNAIRE', 'ASSURE',
    'PRESTATAIRE', 'MEDECIN', 'PHARMACIEN', 'LABORATOIRE'
);
CREATE TYPE entity_status AS ENUM (
    'ACTIF', 'INACTIF', 'SUSPENDU', 'ARCHIVE', 'EN_ATTENTE', 'VALIDE', 'REJETE'
);
CREATE TYPE assure_statut AS ENUM (
    'ACTIF', 'INACTIF', 'SUSPENDU', 'RADIE', 'EN_ATTENTE_VALIDATION', 'EN_COURS_RENOUVELLEMENT'
);
CREATE TYPE assure_type AS ENUM (
    'TITULAIRE', 'CONJOINT', 'ENFANT', 'PARENT', 'AUTRE'
);
CREATE TYPE sexe_type AS ENUM ('M', 'F', 'AUTRE', 'NON_COMMUNIQUE');
CREATE TYPE prestataire_type AS ENUM (
    'MEDECIN_GENERALISTE', 'MEDECIN_SPECIALISTE', 'CHIRURGIEN', 'DENTISTE',
    'OPHTALMOLOGUE', 'PHARMACIE', 'LABORATOIRE_ANALYSES', 'CENTRE_IMAGERIE',
    'CENTRE_RADIOTHERAPIE', 'CLINIQUE', 'HOPITAL', 'CENTRE_SANTE',
    'INFIRMIER', 'KINESITHERAPEUTE', 'ORTHOPHONISTE', 'PSYCHOLOGUE', 'AUTRE'
);
CREATE TYPE police_type AS ENUM (
    'INDIVIDUELLE', 'FAMILIALE', 'GROUPE', 'ENTREPRISE', 'ETUDIANT', 'SENIOR'
);
CREATE TYPE police_statut AS ENUM (
    'ACTIVE', 'SUSPENDUE', 'RESILIEE', 'EXPIREE', 'EN_ATTENTE', 'EN_COURS_RENOUVELLEMENT'
);
CREATE TYPE sinistre_type AS ENUM (
    'HOSPITALISATION', 'CONSULTATION', 'PHARMACIE', 'ANALYSES', 'IMAGERIE',
    'DENTAIRE', 'OPTIQUE', 'MATERNITE', 'MALADIE_CHRONIQUE', 'ACCIDENT', 'AUTRE'
);
CREATE TYPE sinistre_statut AS ENUM (
    'EN_ATTENTE', 'EN_COURS', 'EN_INSTRUCTION', 'ACCEPTE', 'PARTIELLEMENT_ACCEPTE',
    'REJETE', 'CLOTURE', 'EN_RECOURS'
);
CREATE TYPE consultation_type AS ENUM (
    'PRESENTIEL', 'TELECONSULTATION', 'URGENCE', 'DOMICILE', 'SUIVI'
);
CREATE TYPE consultation_statut AS ENUM (
    'PLANIFIEE', 'EN_COURS', 'TERMINEE', 'ANNULEE', 'REPORTEE', 'EN_ATTENTE'
);
CREATE TYPE prestation_type AS ENUM (
    'CONSULTATION', 'ACTE_MEDICAL', 'CHIRURGIE', 'ANALYSES', 'IMAGERIE',
    'PHARMACIE', 'HOSPITALISATION', 'SOINS_INFIRMIERS', 'KINESITHERAPIE',
    'ORTHOPHONIE', 'PSYCHOTHERAPIE', 'MATERIEL_MEDICAL', 'TRANSPORT_SANITAIRE', 'AUTRE'
);
CREATE TYPE prestation_statut AS ENUM (
    'EN_ATTENTE', 'VALIDEE', 'REJETEE', 'EN_COURS', 'TERMINEE', 'FACTUREE', 'REMBOURSEE'
);
CREATE TYPE paiement_type AS ENUM (
    'PRIME_MENSUELLE', 'PRIME_TRIMESTRIELLE', 'PRIME_ANNUELLE',
    'PENALITE_RETARD', 'FRAIS_DOSIER', 'REMBOURSEMENT', 'AVANCE_FRAIS'
);
CREATE TYPE moyen_paiement AS ENUM (
    'VIREMENT', 'PRELEVEMENT', 'CARTE_BANCAIRE', 'CHEQUE', 'ESPECES',
    'VIREMENT_INSTANTANE', 'PAYPAL', 'STRIPE', 'AUTRE'
);
CREATE TYPE paiement_statut AS ENUM (
    'EN_ATTENTE', 'EN_COURS', 'VALIDEE', 'ECHOUÉ', 'REMBOURSEE', 'ANNULEE', 'EN_RETARD'
);
CREATE TYPE document_type AS ENUM (
    'ORDONNANCE', 'COMPTE_RENDU', 'RESULTAT_ANALYSES', 'IMAGERIE', 'FACTURE',
    'DEVIS', 'CERTIFICAT_MEDICAL', 'ARRET_TRAVAIL', 'CARTE_VITALE',
    'PIECE_IDENTITE', 'JUSTIFICATIF_DOMICILE', 'RIB', 'AUTRE'
);
CREATE TYPE notification_type AS ENUM (
    'INFO', 'ALERTE', 'RAPPEL', 'VALIDATION', 'REJET', 'PAIEMENT',
    'REMBOURSEMENT', 'RENOUVELLEMENT', 'SYSTEME'
);
CREATE TYPE avenant_type AS ENUM (
    'MODIFICATION_GARANTIES', 'MODIFICATION_PRIME', 'AJOUT_BENEFICIAIRE',
    'RETRAIT_BENEFICIAIRE', 'CHANGEMENT_ADRESSE', 'CHANGEMENT_RIB',
    'SUSPENSION_TEMPORAIRE', 'REACTIVATION', 'AUTRE'
);
CREATE TYPE demande_contrat_statut AS ENUM (
    'NOUVELLE', 'EN_INSTRUCTION', 'ACCEPTEE', 'REJETEE', 'EN_ATTENTE_PIECES', 'ANNULEE'
);
CREATE TYPE assignment_source AS ENUM (
    'DECLARATION_MEDECIN_TRAITANT', 'CHOIX_LIBRE', 'RESEAU_PARTENAIRE',
    'AFFECTATION_ADMIN', 'URGENCE', 'TRANSFERT'
);
CREATE TYPE assignment_statut AS ENUM (
    'ACTIVE', 'EXPIREE', 'REVOQUEE', 'EN_ATTENTE'
);

-- ============================================================
-- TABLES CORE
-- ============================================================
CREATE TABLE users (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email           VARCHAR(255) NOT NULL UNIQUE,
    password_hash   VARCHAR(255) NOT NULL,
    full_name       VARCHAR(255),
    role            user_role NOT NULL DEFAULT 'ASSURE',
    organization    VARCHAR(255),
    telephone       VARCHAR(50),
    adresse         TEXT,
    date_naissance  DATE,
    sexe            sexe_type,
    status          entity_status NOT NULL DEFAULT 'EN_ATTENTE',
    email_verified  BOOLEAN NOT NULL DEFAULT FALSE,
    last_login_at   TIMESTAMPTZ,
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by      UUID REFERENCES users(id)
);

CREATE TABLE refresh_tokens (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    token_hash      VARCHAR(512) NOT NULL UNIQUE,
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    expires_at      TIMESTAMPTZ NOT NULL,
    revoked_at      TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE active_sessions (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    device_info     JSONB,
    ip_address      INET,
    last_active     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE familles_assurance (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero          VARCHAR(100) NOT NULL UNIQUE,
    nom             VARCHAR(255),
    formule         VARCHAR(100),
    adresse_facturation TEXT,
    contact_principal_id UUID REFERENCES users(id),
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE groupes_assurance (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero          VARCHAR(100) NOT NULL UNIQUE,
    nom             VARCHAR(255),
    formule         VARCHAR(100),
    entreprise_nom  VARCHAR(255),
    entreprise_siret VARCHAR(14),
    contact_rh_id   UUID REFERENCES users(id),
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE assures (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero          VARCHAR(100) NOT NULL UNIQUE,
    user_id         UUID REFERENCES users(id) ON DELETE SET NULL,
    famille_id      UUID REFERENCES familles_assurance(id) ON DELETE SET NULL,
    groupe_id       UUID REFERENCES groupes_assurance(id) ON DELETE SET NULL,
    nom             VARCHAR(255) NOT NULL,
    prenom          VARCHAR(255) NOT NULL,
    email           VARCHAR(255),
    telephone       VARCHAR(50),
    adresse         TEXT,
    date_naissance  DATE NOT NULL,
    sexe            sexe_type NOT NULL DEFAULT 'NON_COMMUNIQUE',
    piece_identite  VARCHAR(255),
    lien            assure_type NOT NULL DEFAULT 'TITULAIRE',
    date_adhesion   DATE NOT NULL DEFAULT CURRENT_DATE,
    salaire         NUMERIC(15,2),
    garanties       JSONB DEFAULT '{}',
    prime_mensuelle NUMERIC(15,2),
    date_debut      DATE NOT NULL DEFAULT CURRENT_DATE,
    date_fin        DATE,
    photo_url       TEXT,
    statut          assure_statut NOT NULL DEFAULT 'EN_ATTENTE_VALIDATION',
    type            assure_type NOT NULL DEFAULT 'TITULAIRE',
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by      UUID REFERENCES users(id)
);

CREATE TABLE assure_beneficiaires (
    assure_id       UUID NOT NULL REFERENCES assures(id) ON DELETE CASCADE,
    beneficiaire_id UUID NOT NULL REFERENCES assures(id) ON DELETE CASCADE,
    lien            assure_type NOT NULL,
    date_debut      DATE NOT NULL DEFAULT CURRENT_DATE,
    date_fin        DATE,
    PRIMARY KEY (assure_id, beneficiaire_id)
);

CREATE TABLE prestataires (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero          VARCHAR(100) NOT NULL UNIQUE,
    user_id         UUID REFERENCES users(id) ON DELETE SET NULL,
    nom             VARCHAR(255) NOT NULL,
    type            prestataire_type NOT NULL,
    specialite      VARCHAR(255),
    email           VARCHAR(255),
    telephone       VARCHAR(50),
    adresse         TEXT,
    code_postal     VARCHAR(10),
    ville           VARCHAR(100),
    pays            VARCHAR(100) DEFAULT 'France',
    latitude        NUMERIC(10,8),
    longitude       NUMERIC(11,8),
    conventionne    BOOLEAN NOT NULL DEFAULT TRUE,
    numero_rpps     VARCHAR(20),
    numero_adel     VARCHAR(20),
    tarif_reference JSONB DEFAULT '{}',
    statut          entity_status NOT NULL DEFAULT 'EN_ATTENTE',
    date_agrement   DATE,
    date_fin_agrement DATE,
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by      UUID REFERENCES users(id)
);

CREATE TABLE polices (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero          VARCHAR(100) NOT NULL UNIQUE,
    type            police_type NOT NULL,
    assure_id       UUID REFERENCES assures(id) ON DELETE SET NULL,
    famille_id      UUID REFERENCES familles_assurance(id) ON DELETE SET NULL,
    groupe_id       UUID REFERENCES groupes_assurance(id) ON DELETE SET NULL,
    couverture      JSONB NOT NULL DEFAULT '{}',
    montant_prime   NUMERIC(15,2) NOT NULL,
    periodicite     VARCHAR(20) NOT NULL DEFAULT 'MENSUELLE',
    date_echeance   DATE,
    statut          police_statut NOT NULL DEFAULT 'EN_ATTENTE',
    date_debut      DATE NOT NULL DEFAULT CURRENT_DATE,
    date_fin        DATE,
    date_resiliation DATE,
    motif_resiliation TEXT,
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by      UUID REFERENCES users(id)
);

CREATE TABLE sinistres (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero              VARCHAR(100) NOT NULL UNIQUE,
    type                sinistre_type NOT NULL,
    assure_id           UUID NOT NULL REFERENCES assures(id) ON DELETE RESTRICT,
    police_id           UUID REFERENCES polices(id) ON DELETE SET NULL,
    description         TEXT,
    montant_reclame     NUMERIC(15,2),
    montant_accorde     NUMERIC(15,2) DEFAULT 0,
    franchise_appliquee NUMERIC(15,2) DEFAULT 0,
    taux_remboursement  NUMERIC(5,2) DEFAULT 100.00,
    statut              sinistre_statut NOT NULL DEFAULT 'EN_ATTENTE',
    date_sinistre       DATE NOT NULL,
    date_declaration    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    date_traitement     TIMESTAMPTZ,
    date_cloture        TIMESTAMPTZ,
    traite_par_id       UUID REFERENCES users(id),
    commentaire_interne TEXT,
    metadata            JSONB DEFAULT '{}',
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by          UUID REFERENCES users(id)
);

CREATE TABLE consultations (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero              VARCHAR(100) NOT NULL UNIQUE,
    type                consultation_type NOT NULL DEFAULT 'PRESENTIEL',
    assure_id           UUID NOT NULL REFERENCES assures(id) ON DELETE RESTRICT,
    prestataire_id      UUID NOT NULL REFERENCES prestataires(id) ON DELETE RESTRICT,
    motif               TEXT,
    diagnostic          TEXT,
    notes               TEXT,
    statut              consultation_statut NOT NULL DEFAULT 'PLANIFIEE',
    motif_annulation    TEXT,
    date_consultation   TIMESTAMPTZ NOT NULL,
    duree_minutes       INTEGER,
    lieu                VARCHAR(255),
    metadata            JSONB DEFAULT '{}',
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by          UUID REFERENCES users(id)
);

CREATE TABLE prescriptions (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero              VARCHAR(100) NOT NULL UNIQUE,
    assure_id           UUID NOT NULL REFERENCES assures(id) ON DELETE RESTRICT,
    prestataire_id      UUID NOT NULL REFERENCES prestataires(id) ON DELETE RESTRICT,
    consultation_id     UUID REFERENCES consultations(id) ON DELETE SET NULL,
    medicaments         JSONB NOT NULL DEFAULT '[]',
    posologie           TEXT,
    duree_jours         INTEGER,
    notes               TEXT,
    statut              entity_status NOT NULL DEFAULT 'EN_ATTENTE',
    date_prescription   DATE NOT NULL DEFAULT CURRENT_DATE,
    date_fin_validite   DATE,
    metadata            JSONB DEFAULT '{}',
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by          UUID REFERENCES users(id)
);

CREATE TABLE prestations (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero              VARCHAR(100) NOT NULL UNIQUE,
    type                prestation_type NOT NULL,
    assure_id           UUID NOT NULL REFERENCES assures(id) ON DELETE RESTRICT,
    prestataire_id      UUID NOT NULL REFERENCES prestataires(id) ON DELETE RESTRICT,
    consultation_id     UUID REFERENCES consultations(id) ON DELETE SET NULL,
    prescription_id     UUID REFERENCES prescriptions(id) ON DELETE SET NULL,
    description         TEXT,
    montant             NUMERIC(15,2) NOT NULL,
    montant_base_remboursement NUMERIC(15,2),
    taux_remboursement  NUMERIC(5,2) DEFAULT 100.00,
    montant_rembourse   NUMERIC(15,2) DEFAULT 0,
    statut              prestation_statut NOT NULL DEFAULT 'EN_ATTENTE',
    date_prestation     DATE NOT NULL,
    date_facturation    DATE,
    numero_facture      VARCHAR(100),
    metadata            JSONB DEFAULT '{}',
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by          UUID REFERENCES users(id)
);

CREATE TABLE lignes_prestation (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    prestation_id       UUID NOT NULL REFERENCES prestations(id) ON DELETE CASCADE,
    prestataire_id      UUID REFERENCES prestataires(id) ON DELETE SET NULL,
    prescription_id     UUID REFERENCES prescriptions(id) ON DELETE SET NULL,
    designation         VARCHAR(255) NOT NULL,
    code_acte           VARCHAR(50),
    quantite            INTEGER NOT NULL DEFAULT 1,
    prix_unitaire       NUMERIC(15,2) NOT NULL,
    montant_total       NUMERIC(15,2) GENERATED ALWAYS AS (quantite * prix_unitaire) STORED,
    taux_remboursement  NUMERIC(5,2) DEFAULT 100.00,
    montant_rembourse   NUMERIC(15,2) DEFAULT 0,
    statut              entity_status NOT NULL DEFAULT 'EN_ATTENTE',
    metadata            JSONB DEFAULT '{}',
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE paiements_primes (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero                  VARCHAR(100) NOT NULL UNIQUE,
    type                    paiement_type NOT NULL DEFAULT 'PRIME_MENSUELLE',
    police_id               UUID NOT NULL REFERENCES polices(id) ON DELETE RESTRICT,
    assure_id               UUID NOT NULL REFERENCES assures(id) ON DELETE RESTRICT,
    montant                 NUMERIC(15,2) NOT NULL,
    date_echeance           DATE NOT NULL,
    date_paiement           DATE,
    statut                  paiement_statut NOT NULL DEFAULT 'EN_ATTENTE',
    moyen_paiement          moyen_paiement,
    reference_transaction   VARCHAR(255),
    reference_externe       VARCHAR(255),
    notes                   TEXT,
    metadata                JSONB DEFAULT '{}',
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by              UUID REFERENCES users(id)
);

CREATE TABLE avenants_contrat (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero          VARCHAR(100) NOT NULL UNIQUE,
    type            avenant_type NOT NULL,
    police_id       UUID NOT NULL REFERENCES polices(id) ON DELETE RESTRICT,
    description     TEXT,
    modifications   JSONB NOT NULL DEFAULT '{}',
    statut          entity_status NOT NULL DEFAULT 'EN_ATTENTE',
    commentaire     TEXT,
    demande_par_id  UUID REFERENCES users(id),
    valide_par_id   UUID REFERENCES users(id),
    date_effet      DATE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE demandes_contrat (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero          VARCHAR(100) NOT NULL UNIQUE,
    type            police_type NOT NULL,
    description     TEXT,
    statut          demande_contrat_statut NOT NULL DEFAULT 'NOUVELLE',
    commentaire     TEXT,
    police_id       UUID REFERENCES polices(id) ON DELETE SET NULL,
    demandeur_id    UUID REFERENCES users(id),
    assures_concernes UUID[] DEFAULT '{}',
    pieces_jointes  JSONB DEFAULT '[]',
    traite_par_id   UUID REFERENCES users(id),
    date_traitement TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE documents_medicaux (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nom                 VARCHAR(255) NOT NULL,
    type                document_type NOT NULL DEFAULT 'AUTRE',
    content_type        VARCHAR(100),
    taille              BIGINT,
    chemin              VARCHAR(500) NOT NULL,
    checksum            VARCHAR(64),
    description         TEXT,
    assure_id           UUID REFERENCES assures(id) ON DELETE CASCADE,
    consultation_id     UUID REFERENCES consultations(id) ON DELETE SET NULL,
    prestation_id       UUID REFERENCES prestations(id) ON DELETE SET NULL,
    sinistre_id         UUID REFERENCES sinistres(id) ON DELETE SET NULL,
    demande_contrat_id  UUID REFERENCES demandes_contrat(id) ON DELETE SET NULL,
    uploaded_by_id      UUID REFERENCES users(id),
    valide              BOOLEAN NOT NULL DEFAULT FALSE,
    valide_par_id       UUID REFERENCES users(id),
    date_validation     TIMESTAMPTZ,
    metadata            JSONB DEFAULT '{}',
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE notifications (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    titre           VARCHAR(255) NOT NULL,
    message         TEXT NOT NULL,
    type            notification_type NOT NULL DEFAULT 'INFO',
    lue             BOOLEAN NOT NULL DEFAULT FALSE,
    date_lecture    TIMESTAMPTZ,
    lien            VARCHAR(500),
    entity_type     VARCHAR(100),
    entity_id       UUID,
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE messages (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    contenu         TEXT NOT NULL,
    room_id         VARCHAR(255) NOT NULL,
    sender_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    lu              BOOLEAN NOT NULL DEFAULT FALSE,
    date_lecture    TIMESTAMPTZ,
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE audit_logs (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    action          VARCHAR(255) NOT NULL,
    entity_type     VARCHAR(100) NOT NULL,
    entity_id       UUID,
    old_values      JSONB,
    new_values      JSONB,
    user_id         UUID REFERENCES users(id),
    user_email      VARCHAR(255),
    ip_address      INET,
    user_agent      TEXT,
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE tarifs (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code            VARCHAR(100) NOT NULL UNIQUE,
    libelle         VARCHAR(255) NOT NULL,
    description     TEXT,
    montant         NUMERIC(15,2) NOT NULL,
    type            prestation_type NOT NULL,
    specialite      VARCHAR(100),
    coefficient     NUMERIC(5,2) DEFAULT 1.00,
    actif           BOOLEAN NOT NULL DEFAULT TRUE,
    date_debut      DATE NOT NULL DEFAULT CURRENT_DATE,
    date_fin        DATE,
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE user_familles (
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    famille_id  UUID NOT NULL REFERENCES familles_assurance(id) ON DELETE CASCADE,
    role        VARCHAR(50) NOT NULL DEFAULT 'MEMBRE',
    date_debut  DATE NOT NULL DEFAULT CURRENT_DATE,
    date_fin    DATE,
    PRIMARY KEY (user_id, famille_id)
);

CREATE TABLE patient_provider_assignment (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    assure_id           UUID NOT NULL REFERENCES assures(id) ON DELETE CASCADE,
    prestataire_id      UUID NOT NULL REFERENCES prestataires(id) ON DELETE CASCADE,
    statut              assignment_statut NOT NULL DEFAULT 'ACTIVE',
    source              assignment_source NOT NULL,
    granted_by_id       UUID REFERENCES users(id),
    valid_from          DATE NOT NULL DEFAULT CURRENT_DATE,
    valid_to            DATE,
    metadata            JSONB DEFAULT '{}',
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_ppa UNIQUE (assure_id, prestataire_id, valid_from)
);

-- ============================================================
-- TABLES RELATIONS
-- ============================================================
CREATE TABLE police_beneficiaires (
    police_id   UUID NOT NULL REFERENCES polices(id) ON DELETE CASCADE,
    assure_id   UUID NOT NULL REFERENCES assures(id) ON DELETE CASCADE,
    lien        assure_type NOT NULL DEFAULT 'TITULAIRE',
    date_debut  DATE NOT NULL DEFAULT CURRENT_DATE,
    date_fin    DATE,
    PRIMARY KEY (police_id, assure_id)
);

CREATE TABLE consultation_prestataire_history (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    consultation_id     UUID NOT NULL REFERENCES consultations(id) ON DELETE CASCADE,
    ancien_prestataire_id UUID REFERENCES prestataires(id) ON DELETE SET NULL,
    nouveau_prestataire_id UUID NOT NULL REFERENCES prestataires(id) ON DELETE RESTRICT,
    motif_changement    TEXT,
    change_par_id       UUID REFERENCES users(id),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE prestations
    ADD COLUMN IF NOT EXISTS tarif_id UUID REFERENCES tarifs(id) ON DELETE SET NULL;

ALTER TABLE lignes_prestation
    ADD COLUMN IF NOT EXISTS tarif_id UUID REFERENCES tarifs(id) ON DELETE SET NULL;

CREATE TABLE avenant_assures (
    avenant_id  UUID NOT NULL REFERENCES avenants_contrat(id) ON DELETE CASCADE,
    assure_id   UUID NOT NULL REFERENCES assures(id) ON DELETE CASCADE,
    PRIMARY KEY (avenant_id, assure_id)
);

CREATE TABLE message_room_members (
    room_id     VARCHAR(255) NOT NULL,
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role        VARCHAR(50) NOT NULL DEFAULT 'MEMBER',
    joined_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    left_at     TIMESTAMPTZ,
    PRIMARY KEY (room_id, user_id)
);

CREATE TABLE prestataire_specialites (
    prestataire_id UUID NOT NULL REFERENCES prestataires(id) ON DELETE CASCADE,
    specialite     VARCHAR(100) NOT NULL,
    certificat     VARCHAR(255),
    date_obtention DATE,
    PRIMARY KEY (prestataire_id, specialite)
);

CREATE TABLE famille_garanties (
    famille_id      UUID NOT NULL REFERENCES familles_assurance(id) ON DELETE CASCADE,
    code_garantie   VARCHAR(100) NOT NULL,
    libelle         VARCHAR(255) NOT NULL,
    taux_remboursement NUMERIC(5,2) DEFAULT 100.00,
    plafond_annuel  NUMERIC(15,2),
    franchise       NUMERIC(15,2) DEFAULT 0,
    actif           BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY (famille_id, code_garantie)
);

CREATE TABLE groupe_garanties (
    groupe_id       UUID NOT NULL REFERENCES groupes_assurance(id) ON DELETE CASCADE,
    code_garantie   VARCHAR(100) NOT NULL,
    libelle         VARCHAR(255) NOT NULL,
    taux_remboursement NUMERIC(5,2) DEFAULT 100.00,
    plafond_annuel  NUMERIC(15,2),
    franchise       NUMERIC(15,2) DEFAULT 0,
    actif           BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY (groupe_id, code_garantie)
);

CREATE TABLE assure_maladies_chroniques (
    assure_id       UUID NOT NULL REFERENCES assures(id) ON DELETE CASCADE,
    code_cim10      VARCHAR(20) NOT NULL,
    libelle         VARCHAR(255) NOT NULL,
    date_diagnostic DATE NOT NULL,
    medecin_id      UUID REFERENCES prestataires(id) ON DELETE SET NULL,
    ald_exoneree    BOOLEAN NOT NULL DEFAULT FALSE,
    date_debut_ald  DATE,
    date_fin_ald    DATE,
    metadata        JSONB DEFAULT '{}',
    PRIMARY KEY (assure_id, code_cim10)
);

CREATE TABLE prestataire_horaires (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    prestataire_id      UUID NOT NULL REFERENCES prestataires(id) ON DELETE CASCADE,
    jour_semaine        INTEGER NOT NULL CHECK (jour_semaine BETWEEN 1 AND 7),
    heure_debut         TIME NOT NULL,
    heure_fin           TIME NOT NULL,
    type_rdv            consultation_type DEFAULT 'PRESENTIEL',
    duree_standard_min  INTEGER DEFAULT 20,
    actif               BOOLEAN NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE rendez_vous (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero              VARCHAR(100) NOT NULL UNIQUE,
    assure_id           UUID NOT NULL REFERENCES assures(id) ON DELETE CASCADE,
    prestataire_id      UUID NOT NULL REFERENCES prestataires(id) ON DELETE CASCADE,
    horaire_id          UUID REFERENCES prestataire_horaires(id) ON DELETE SET NULL,
    type                consultation_type NOT NULL DEFAULT 'PRESENTIEL',
    statut              consultation_statut NOT NULL DEFAULT 'PLANIFIEE',
    motif               TEXT,
    date_debut          TIMESTAMPTZ NOT NULL,
    date_fin            TIMESTAMPTZ NOT NULL,
    notes               TEXT,
    rappel_envoye       BOOLEAN NOT NULL DEFAULT FALSE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by          UUID REFERENCES users(id)
);

CREATE TABLE remboursements (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    numero                  VARCHAR(100) NOT NULL UNIQUE,
    prestation_id           UUID NOT NULL REFERENCES prestations(id) ON DELETE RESTRICT,
    assure_id               UUID NOT NULL REFERENCES assures(id) ON DELETE RESTRICT,
    police_id               UUID REFERENCES polices(id) ON DELETE SET NULL,
    montant_base            NUMERIC(15,2) NOT NULL,
    taux_applique           NUMERIC(5,2) NOT NULL,
    franchise_appliquee     NUMERIC(15,2) DEFAULT 0,
    plafond_applique        NUMERIC(15,2),
    montant_rembourse       NUMERIC(15,2) NOT NULL,
    statut                  entity_status NOT NULL DEFAULT 'EN_ATTENTE',
    date_traitement         TIMESTAMPTZ,
    date_versement          DATE,
    reference_virement      VARCHAR(255),
    traite_par_id           UUID REFERENCES users(id),
    metadata                JSONB DEFAULT '{}',
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================
-- INDEXES
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);
CREATE INDEX IF NOT EXISTS idx_assures_numero ON assures(numero);
CREATE INDEX IF NOT EXISTS idx_assures_famille_id ON assures(famille_id);
CREATE INDEX IF NOT EXISTS idx_assures_groupe_id ON assures(groupe_id);
CREATE INDEX IF NOT EXISTS idx_assures_statut ON assures(statut);
CREATE INDEX IF NOT EXISTS idx_assures_famille_statut ON assures(famille_id, statut) WHERE statut != 'RADIE';
CREATE INDEX IF NOT EXISTS idx_prestataires_numero ON prestataires(numero);
CREATE INDEX IF NOT EXISTS idx_prestataires_user_id ON prestataires(user_id);
CREATE INDEX IF NOT EXISTS idx_prestataires_type_statut ON prestataires(type, statut) WHERE statut = 'ACTIF';
CREATE INDEX IF NOT EXISTS idx_polices_numero ON polices(numero);
CREATE INDEX IF NOT EXISTS idx_polices_assure_id ON polices(assure_id);
CREATE INDEX IF NOT EXISTS idx_polices_famille_id ON polices(famille_id);
CREATE INDEX IF NOT EXISTS idx_polices_statut ON polices(statut);
CREATE INDEX IF NOT EXISTS idx_sinistres_numero ON sinistres(numero);
CREATE INDEX IF NOT EXISTS idx_sinistres_assure_id ON sinistres(assure_id);
CREATE INDEX IF NOT EXISTS idx_sinistres_statut ON sinistres(statut);
CREATE INDEX IF NOT EXISTS idx_sinistres_assure_statut ON sinistres(assure_id, statut);
CREATE INDEX IF NOT EXISTS idx_consultations_assure_id ON consultations(assure_id);
CREATE INDEX IF NOT EXISTS idx_consultations_prestataire_id ON consultations(prestataire_id);
CREATE INDEX IF NOT EXISTS idx_consultations_date ON consultations(date_consultation DESC);
CREATE INDEX IF NOT EXISTS idx_prescriptions_assure_id ON prescriptions(assure_id);
CREATE INDEX IF NOT EXISTS idx_prescriptions_prestataire_id ON prescriptions(prestataire_id);
CREATE INDEX IF NOT EXISTS idx_prestations_assure_id ON prestations(assure_id);
CREATE INDEX IF NOT EXISTS idx_prestations_prestataire_id ON prestations(prestataire_id);
CREATE INDEX IF NOT EXISTS idx_prestations_statut ON prestations(statut);
CREATE INDEX IF NOT EXISTS idx_paiements_police_id ON paiements_primes(police_id);
CREATE INDEX IF NOT EXISTS idx_paiements_assure_id ON paiements_primes(assure_id);
CREATE INDEX IF NOT EXISTS idx_paiements_statut ON paiements_primes(statut);
CREATE INDEX IF NOT EXISTS idx_paiements_en_retard ON paiements_primes(assure_id, date_echeance) WHERE statut IN ('EN_ATTENTE', 'EN_RETARD');
CREATE INDEX IF NOT EXISTS idx_documents_assure_id ON documents_medicaux(assure_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_lue ON notifications(lue) WHERE lue = FALSE;
CREATE INDEX IF NOT EXISTS idx_messages_room_id ON messages(room_id);
CREATE INDEX IF NOT EXISTS idx_audit_entity ON audit_logs(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_audit_created ON audit_logs(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_tarifs_code ON tarifs(code);
CREATE INDEX IF NOT EXISTS idx_tarifs_actif ON tarifs(actif) WHERE actif = TRUE;
CREATE INDEX IF NOT EXISTS idx_ppa_prestataire ON patient_provider_assignment(prestataire_id, statut);
CREATE INDEX IF NOT EXISTS idx_ppa_assure ON patient_provider_assignment(assure_id, statut);
CREATE INDEX IF NOT EXISTS idx_rdv_assure_id ON rendez_vous(assure_id);
CREATE INDEX IF NOT EXISTS idx_rdv_prestataire_id ON rendez_vous(prestataire_id);
CREATE INDEX IF NOT EXISTS idx_rdv_date_debut ON rendez_vous(date_debut);
CREATE INDEX IF NOT EXISTS idx_remboursements_assure_id ON remboursements(assure_id);
CREATE INDEX IF NOT EXISTS idx_remboursements_prestation ON remboursements(prestation_id);

-- Contraintes d'unicité métier
CREATE UNIQUE INDEX IF NOT EXISTS uq_titulaire_famille ON assures (famille_id) WHERE lien = 'TITULAIRE' AND statut != 'RADIE';
CREATE UNIQUE INDEX IF NOT EXISTS uq_police_active_assure ON polices (assure_id) WHERE statut = 'ACTIVE' AND assure_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS uq_police_active_famille ON polices (famille_id) WHERE statut = 'ACTIVE' AND famille_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS uq_rdv_creneau ON rendez_vous (prestataire_id, date_debut) WHERE statut IN ('PLANIFIEE', 'EN_COURS');