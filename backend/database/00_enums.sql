-- ============================================================
-- 00_enums.sql — Types ENUM pour assurance santé
-- Compatible PostgreSQL / Supabase
-- ============================================================

-- Rôles utilisateurs
CREATE TYPE user_role AS ENUM (
    'SUPER_ADMIN',
    'ADMIN',
    'GESTIONNAIRE',
    'ASSURE',
    'PRESTATAIRE',
    'MEDECIN',
    'PHARMACIEN',
    'LABORATOIRE'
);

-- Statuts génériques
CREATE TYPE entity_status AS ENUM (
    'ACTIF',
    'INACTIF',
    'SUSPENDU',
    'ARCHIVE',
    'EN_ATTENTE',
    'VALIDE',
    'REJETE'
);

-- Statut assuré
CREATE TYPE assure_statut AS ENUM (
    'ACTIF',
    'INACTIF',
    'SUSPENDU',
    'RADIE',
    'EN_ATTENTE_VALIDATION',
    'EN_COURS_RENOUVELLEMENT'
);

-- Type d'assuré (lien avec le titulaire)
CREATE TYPE assure_type AS ENUM (
    'TITULAIRE',
    'CONJOINT',
    'ENFANT',
    'PARENT',
    'AUTRE'
);

-- Sexe
CREATE TYPE sexe_type AS ENUM (
    'M',
    'F',
    'AUTRE',
    'NON_COMMUNIQUE'
);

-- Type de prestataire
CREATE TYPE prestataire_type AS ENUM (
    'MEDECIN_GENERALISTE',
    'MEDECIN_SPECIALISTE',
    'CHIRURGIEN',
    'DENTISTE',
    'OPHTALMOLOGUE',
    'PHARMACIE',
    'LABORATOIRE_ANALYSES',
    'CENTRE_IMAGERIE',
    'CENTRE_RADIOTHERAPIE',
    'CLINIQUE',
    'HOPITAL',
    'CENTRE_SANTE',
    'INFIRMIER',
    'KINESITHERAPEUTE',
    'ORTHOPHONISTE',
    'PSYCHOLOGUE',
    'AUTRE'
);

-- Type de police/contrat
CREATE TYPE police_type AS ENUM (
    'INDIVIDUELLE',
    'FAMILIALE',
    'GROUPE',
    'ENTREPRISE',
    'ETUDIANT',
    'SENIOR'
);

-- Statut police
CREATE TYPE police_statut AS ENUM (
    'ACTIVE',
    'SUSPENDUE',
    'RESILIEE',
    'EXPIREE',
    'EN_ATTENTE',
    'EN_COURS_RENOUVELLEMENT'
);

-- Type de sinistre
CREATE TYPE sinistre_type AS ENUM (
    'HOSPITALISATION',
    'CONSULTATION',
    'PHARMACIE',
    'ANALYSES',
    'IMAGERIE',
    'DENTAIRE',
    'OPTIQUE',
    'MATERNITE',
    'MALADIE_CHRONIQUE',
    'ACCIDENT',
    'AUTRE'
);

-- Statut sinistre
CREATE TYPE sinistre_statut AS ENUM (
    'EN_ATTENTE',
    'EN_COURS',
    'EN_INSTRUCTION',
    'ACCEPTE',
    'PARTIELLEMENT_ACCEPTE',
    'REJETE',
    'CLOTURE',
    'EN_RECOURS'
);

-- Type de consultation
CREATE TYPE consultation_type AS ENUM (
    'PRESENTIEL',
    'TELECONSULTATION',
    'URGENCE',
    'DOMICILE',
    'SUIVI'
);

-- Statut consultation
CREATE TYPE consultation_statut AS ENUM (
    'PLANIFIEE',
    'EN_COURS',
    'TERMINEE',
    'ANNULEE',
    'REPORTEE',
    'EN_ATTENTE'
);

-- Type de prestation
CREATE TYPE prestation_type AS ENUM (
    'CONSULTATION',
    'ACTE_MEDICAL',
    'CHIRURGIE',
    'ANALYSES',
    'IMAGERIE',
    'PHARMACIE',
    'HOSPITALISATION',
    'SOINS_INFIRMIERS',
    'KINESITHERAPIE',
    'ORTHOPHONIE',
    'PSYCHOTHERAPIE',
    'MATERIEL_MEDICAL',
    'TRANSPORT_SANITAIRE',
    'AUTRE'
);

-- Statut prestation
CREATE TYPE prestation_statut AS ENUM (
    'EN_ATTENTE',
    'VALIDEE',
    'REJETEE',
    'EN_COURS',
    'TERMINEE',
    'FACTUREE',
    'REMBOURSEE'
);

-- Type de paiement
CREATE TYPE paiement_type AS ENUM (
    'PRIME_MENSUELLE',
    'PRIME_TRIMESTRIELLE',
    'PRIME_ANNUELLE',
    'PENALITE_RETARD',
    'FRAIS_DOSIER',
    'REMBOURSEMENT',
    'AVANCE_FRAIS'
);

-- Moyen de paiement
CREATE TYPE moyen_paiement AS ENUM (
    'VIREMENT',
    'PRELEVEMENT',
    'CARTE_BANCAIRE',
    'CHEQUE',
    'ESPECES',
    'VIREMENT_INSTANTANE',
    'PAYPAL',
    'STRIPE',
    'AUTRE'
);

-- Statut paiement
CREATE TYPE paiement_statut AS ENUM (
    'EN_ATTENTE',
    'EN_COURS',
    'VALIDEE',
    'ECHOUÉ',
    'REMBOURSEE',
    'ANNULEE',
    'EN_RETARD'
);

-- Type de document
CREATE TYPE document_type AS ENUM (
    'ORDONNANCE',
    'COMPTE_RENDU',
    'RESULTAT_ANALYSES',
    'IMAGERIE',
    'FACTURE',
    'DEVIS',
    'CERTIFICAT_MEDICAL',
    'ARRET_TRAVAIL',
    'CARTE_VITALE',
    'PIECE_IDENTITE',
    'JUSTIFICATIF_DOMICILE',
    'RIB',
    'AUTRE'
);

-- Type de notification
CREATE TYPE notification_type AS ENUM (
    'INFO',
    'ALERTE',
    'RAPPEL',
    'VALIDATION',
    'REJET',
    'PAIEMENT',
    'REMBOURSEMENT',
    'RENOUVELLEMENT',
    'SYSTEME'
);

-- Type d'avenant
CREATE TYPE avenant_type AS ENUM (
    'MODIFICATION_GARANTIES',
    'MODIFICATION_PRIME',
    'AJOUT_BENEFICIAIRE',
    'RETRAIT_BENEFICIAIRE',
    'CHANGEMENT_ADRESSE',
    'CHANGEMENT_RIB',
    'SUSPENSION_TEMPORAIRE',
    'REACTIVATION',
    'AUTRE'
);

-- Statut demande contrat
CREATE TYPE demande_contrat_statut AS ENUM (
    'NOUVELLE',
    'EN_INSTRUCTION',
    'ACCEPTEE',
    'REJETEE',
    'EN_ATTENTE_PIECES',
    'ANNULEE'
);

-- Source d'assignation patient-prestataire
CREATE TYPE assignment_source AS ENUM (
    'DECLARATION_MEDECIN_TRAITANT',
    'CHOIX_LIBRE',
    'RESEAU_PARTENAIRE',
    'AFFECTATION_ADMIN',
    'URGENCE',
    'TRANSFERT'
);

-- Statut assignation
CREATE TYPE assignment_statut AS ENUM (
    'ACTIVE',
    'EXPIREE',
    'REVOQUEE',
    'EN_ATTENTE'
);