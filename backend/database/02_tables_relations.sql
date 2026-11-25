-- ============================================================
-- 02_tables_relations.sql — Tables de liaison, cardinalités explicites
-- FK nommées, ON DELETE appropriés
-- ============================================================

-- ============================================================
-- ASSURE ↔ POLICE (N:M via polices.assure_id déjà FK)
-- Mais une police peut concerner plusieurs assures (famille/groupe)
-- Table de liaison pour bénéficiaires d'une police
-- ============================================================
CREATE TABLE police_beneficiaires (
    police_id   UUID NOT NULL REFERENCES polices(id) ON DELETE CASCADE,
    assure_id   UUID NOT NULL REFERENCES assures(id) ON DELETE CASCADE,
    lien        assure_type NOT NULL DEFAULT 'TITULAIRE',
    date_debut  DATE NOT NULL DEFAULT CURRENT_DATE,
    date_fin    DATE,
    PRIMARY KEY (police_id, assure_id)
);

-- ============================================================
-- SINISTRE ↔ DOCUMENTS (1:N via documents_medicaux.sinistre_id)
-- Ajout FK explicite
-- ============================================================
ALTER TABLE documents_medicaux
    ADD COLUMN IF NOT EXISTS sinistre_id UUID REFERENCES sinistres(id) ON DELETE SET NULL;

-- ============================================================
-- CONSULTATION ↔ PRESTATAIRE (déjà FK)
-- Mais ajout table historique pour traçabilité changements prestataire
-- ============================================================
CREATE TABLE consultation_prestataire_history (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    consultation_id     UUID NOT NULL REFERENCES consultations(id) ON DELETE CASCADE,
    ancien_prestataire_id UUID REFERENCES prestataires(id) ON DELETE SET NULL,
    nouveau_prestataire_id UUID NOT NULL REFERENCES prestataires(id) ON DELETE RESTRICT,
    motif_changement    TEXT,
    change_par_id       UUID REFERENCES users(id),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================
-- PRESTATION ↔ TARIF (N:1)
-- ============================================================
ALTER TABLE prestations
    ADD COLUMN IF NOT EXISTS tarif_id UUID REFERENCES tarifs(id) ON DELETE SET NULL;

ALTER TABLE lignes_prestation
    ADD COLUMN IF NOT EXISTS tarif_id UUID REFERENCES tarifs(id) ON DELETE SET NULL;

-- ============================================================
-- AVENANT ↔ ASSURES CONCERNÉS (N:M)
-- ============================================================
CREATE TABLE avenant_assures (
    avenant_id  UUID NOT NULL REFERENCES avenants_contrat(id) ON DELETE CASCADE,
    assure_id   UUID NOT NULL REFERENCES assures(id) ON DELETE CASCADE,
    PRIMARY KEY (avenant_id, assure_id)
);

-- ============================================================
-- DEMANDE CONTRAT ↔ PIÈCES JOINTES (1:N via documents)
-- ============================================================
ALTER TABLE documents_medicaux
    ADD COLUMN IF NOT EXISTS demande_contrat_id UUID REFERENCES demandes_contrat(id) ON DELETE SET NULL;

-- ============================================================
-- NOTIFICATION ↔ ENTITÉ LIÉE (polymorphique via JSONB)
-- ============================================================
ALTER TABLE notifications
    ADD COLUMN IF NOT EXISTS entity_type VARCHAR(100),
    ADD COLUMN IF NOT EXISTS entity_id UUID;

-- ============================================================
-- MESSAGE ROOM MEMBERS (pour chat multi-participants)
-- ============================================================
CREATE TABLE message_room_members (
    room_id     VARCHAR(255) NOT NULL,
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role        VARCHAR(50) NOT NULL DEFAULT 'MEMBER',
    joined_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    left_at     TIMESTAMPTZ,
    PRIMARY KEY (room_id, user_id)
);

-- ============================================================
-- PRESTATAIRE ↔ SPÉCIALITÉS (N:M)
-- ============================================================
CREATE TABLE prestataire_specialites (
    prestataire_id UUID NOT NULL REFERENCES prestataires(id) ON DELETE CASCADE,
    specialite     VARCHAR(100) NOT NULL,
    certificat     VARCHAR(255),
    date_obtention DATE,
    PRIMARY KEY (prestataire_id, specialite)
);

-- ============================================================
-- FAMILLE ↔ GARANTIES (configuration par famille)
-- ============================================================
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

-- ============================================================
-- GROUPE ↔ GARANTIES (configuration par groupe)
-- ============================================================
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

-- ============================================================
-- ASSURE ↔ MALADIES CHRONIQUES (N:M pour ALD)
-- ============================================================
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

-- ============================================================
-- PRESTATAIRE ↔ HORAIRES (disponibilités)
-- ============================================================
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

-- ============================================================
-- RENDEZ-VOUS (agenda)
-- ============================================================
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

-- ============================================================
-- REMBOURSEMENTS (détail par prestation)
-- ============================================================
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
-- CONTRAINTES DE CARDINALITÉ (vérifications métier)
-- ============================================================

-- Un assuré = 1 seul titulaire par famille
CREATE UNIQUE INDEX IF NOT EXISTS uq_titulaire_famille
    ON assures (famille_id) WHERE lien = 'TITULAIRE' AND statut != 'RADIE';

-- Une police active par assuré/famille/groupe à la fois
CREATE UNIQUE INDEX IF NOT EXISTS uq_police_active_assure
    ON polices (assure_id) WHERE statut = 'ACTIVE' AND assure_id IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_police_active_famille
    ON polices (famille_id) WHERE statut = 'ACTIVE' AND famille_id IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_police_active_groupe
    ON polices (groupe_id) WHERE statut = 'ACTIVE' AND groupe_id IS NOT NULL;

-- Un RDV par créneau prestataire
CREATE UNIQUE INDEX IF NOT EXISTS uq_rdv_creneau
    ON rendez_vous (prestataire_id, date_debut) WHERE statut IN ('PLANIFIEE', 'EN_COURS');