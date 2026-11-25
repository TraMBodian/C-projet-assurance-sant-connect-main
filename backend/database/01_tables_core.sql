-- ============================================================
-- 01_tables_core.sql — Tables principales
-- UUID PK, timestamptz, JSONB pour extensibilité
-- ============================================================

-- Extension UUID
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================================
-- USERS & AUTH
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

-- ============================================================
-- FAMILLES & GROUPES
-- ============================================================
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

-- ============================================================
-- ASSURES (bénéficiaires)
-- ============================================================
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

-- ============================================================
-- PRESTATAIRES
-- ============================================================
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

-- ============================================================
-- POLICES (CONTRATS)
-- ============================================================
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

-- ============================================================
-- SINISTRES
-- ============================================================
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

-- ============================================================
-- CONSULTATIONS
-- ============================================================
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

-- ============================================================
-- PRESCRIPTIONS
-- ============================================================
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

-- ============================================================
-- PRESTATIONS
-- ============================================================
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

-- ============================================================
-- LIGNES PRESTATION
-- ============================================================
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

-- ============================================================
-- PAIEMENTS PRIMES
-- ============================================================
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

-- ============================================================
-- AVENANTS CONTRAT
-- ============================================================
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

-- ============================================================
-- DEMANDES CONTRAT
-- ============================================================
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

-- ============================================================
-- DOCUMENTS MÉDICAUX
-- ============================================================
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
    uploaded_by_id      UUID REFERENCES users(id),
    valide              BOOLEAN NOT NULL DEFAULT FALSE,
    valide_par_id       UUID REFERENCES users(id),
    date_validation     TIMESTAMPTZ,
    metadata            JSONB DEFAULT '{}',
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================
-- NOTIFICATIONS
-- ============================================================
CREATE TABLE notifications (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    titre           VARCHAR(255) NOT NULL,
    message         TEXT NOT NULL,
    type            notification_type NOT NULL DEFAULT 'INFO',
    lue             BOOLEAN NOT NULL DEFAULT FALSE,
    date_lecture    TIMESTAMPTZ,
    lien            VARCHAR(500),
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================
-- MESSAGES (CHAT)
-- ============================================================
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

-- ============================================================
-- AUDIT LOGS
-- ============================================================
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

-- ============================================================
-- TARIFS DE RÉFÉRENCE
-- ============================================================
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

-- ============================================================
-- USER ↔ FAMILLES (pour RLS)
-- ============================================================
CREATE TABLE user_familles (
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    famille_id  UUID NOT NULL REFERENCES familles_assurance(id) ON DELETE CASCADE,
    role        VARCHAR(50) NOT NULL DEFAULT 'MEMBRE',
    date_debut  DATE NOT NULL DEFAULT CURRENT_DATE,
    date_fin    DATE,
    PRIMARY KEY (user_id, famille_id)
);

-- ============================================================
-- PATIENT ↔ PRESTATAIRE ASSIGNMENT
-- ============================================================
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