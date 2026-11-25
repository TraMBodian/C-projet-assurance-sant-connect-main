-- ============================================================
-- 08_seed_data.sql — Données de référence (tarifs, formules, statuts)
-- À exécuter après création du schéma
-- ============================================================

-- ============================================================
-- TARIFS DE RÉFÉRENCE (base CCAM/NGAP simplifiée)
-- ============================================================
INSERT INTO tarifs (code, libelle, description, montant, type, specialite, coefficient) VALUES
-- Consultations
('CONS-MG-001', 'Consultation médecin généraliste', 'Consultation de base', 25.00, 'CONSULTATION', 'MEDECIN_GENERALISTE', 1.00),
('CONS-MS-001', 'Consultation médecin spécialiste', 'Consultation spécialisée', 30.00, 'CONSULTATION', 'MEDECIN_SPECIALISTE', 1.20),
('CONS-PED-001', 'Consultation pédiatre', 'Enfant < 16 ans', 30.00, 'CONSULTATION', 'MEDECIN_SPECIALISTE', 1.20),
('CONS-GYN-001', 'Consultation gynécologue', 'Suivi gynécologique', 30.00, 'CONSULTATION', 'MEDECIN_SPECIALISTE', 1.20),
('CONS-DENT-001', 'Consultation chirurgien-dentiste', 'Examen bucco-dentaire', 23.00, 'CONSULTATION', 'DENTISTE', 1.00),
('CONS-OPH-001', 'Consultation ophtalmologue', 'Examen vue', 30.00, 'CONSULTATION', 'OPHTALMOLOGUE', 1.20),
('CONS-PSY-001', 'Consultation psychiatre/psychologue', 'Suivi santé mentale', 40.00, 'CONSULTATION', 'PSYCHOLOGUE', 1.50),

-- Téléconsultations
('TEL-MG-001', 'Téléconsultation médecin généraliste', 'À distance', 25.00, 'CONSULTATION', 'MEDECIN_GENERALISTE', 1.00),
('TEL-MS-001', 'Téléconsultation spécialiste', 'À distance', 30.00, 'CONSULTATION', 'MEDECIN_SPECIALISTE', 1.20),

-- Urgences
('URG-001', 'Consultation urgences', 'Service urgences hospitalier', 50.00, 'CONSULTATION', 'HOPITAL', 2.00),
('URG-SAMU-001', 'Intervention SAMU/SMUR', 'Transport + soin', 150.00, 'ACTE_MEDICAL', 'HOPITAL', 1.00),

-- Actes médicaux
('ACT-ECG-001', 'Électrocardiogramme', 'ECG repos', 20.00, 'ACTE_MEDICAL', 'MEDECIN_SPECIALISTE', 1.00),
('ACT-SPIRO-001', 'Spirométrie', 'Fonction respiratoire', 35.00, 'ACTE_MEDICAL', 'MEDECIN_SPECIALISTE', 1.00),
('ACT-DERM-001', 'Acte dermatologie', 'Cryothérapie, biopsie', 45.00, 'ACTE_MEDICAL', 'MEDECIN_SPECIALISTE', 1.50),

-- Chirurgie (bases)
('CHIR-APP-001', 'Appendicectomie', 'Chirurgie urgence', 800.00, 'CHIRURGIE', 'CHIRURGIEN', 1.00),
('CHIR-HER-001', 'Cure hernie inguinale', 'Chirurgie programmée', 600.00, 'CHIRURGIE', 'CHIRURGIEN', 1.00),
('CHIR-CAT-001', 'Chirurgie cataracte', 'Par œil', 400.00, 'CHIRURGIE', 'OPHTALMOLOGUE', 1.00),

-- Analyses (biologie)
('LAB-NFS-001', 'Numération formule sanguine', 'NFS', 12.00, 'ANALYSES', 'LABORATOIRE_ANALYSES', 1.00),
('LAB-BIO-001', 'Bilan biologique standard', 'Glycémie, créatinine, lipidique', 25.00, 'ANALYSES', 'LABORATOIRE_ANALYSES', 1.00),
('LAB-TSH-001', 'TSH seule', 'Thyroïde', 10.00, 'ANALYSES', 'LABORATOIRE_ANALYSES', 1.00),
('LAB-HBA1C-001', 'Hémoglobine glyquée HbA1c', 'Diabète', 15.00, 'ANALYSES', 'LABORATOIRE_ANALYSES', 1.00),
('LAB-CRP-001', 'CRP', 'Inflammation', 8.00, 'ANALYSES', 'LABORATOIRE_ANALYSES', 1.00),

-- Imagerie
('IMG-RAD-001', 'Radiographie standard', '1 incidence', 25.00, 'IMAGERIE', 'CENTRE_IMAGERIE', 1.00),
('IMG-RAD-002', 'Radiographie 2 incidences', 'Standard', 35.00, 'IMAGERIE', 'CENTRE_IMAGERIE', 1.00),
('IMG-ECHO-001', 'Échographie abdominale', 'Complète', 55.00, 'IMAGERIE', 'CENTRE_IMAGERIE', 1.00),
('IMG-ECHO-002', 'Échographie pelvienne', 'Gynéco/obstétrique', 55.00, 'IMAGERIE', 'CENTRE_IMAGERIE', 1.00),
('IMG-ECHO-003', 'Échographie thyroïde', 'Cervicale', 45.00, 'IMAGERIE', 'CENTRE_IMAGERIE', 1.00),
('IMG-SCAN-001', 'Scanner (TDML) sans injection', '1 région', 80.00, 'IMAGERIE', 'CENTRE_IMAGERIE', 1.00),
('IMG-SCAN-002', 'Scanner avec injection', '1 région', 120.00, 'IMAGERIE', 'CENTRE_IMAGERIE', 1.50),
('IMG-IRM-001', 'IRM sans injection', '1 région', 150.00, 'IMAGERIE', 'CENTRE_IMAGERIE', 1.00),
('IMG-IRM-002', 'IRM avec injection', '1 région', 200.00, 'IMAGERIE', 'CENTRE_IMAGERIE', 1.30),
('IMG-MAM-001', 'Mammographie bilatérale', 'Dépistage', 60.00, 'IMAGERIE', 'CENTRE_IMAGERIE', 1.00),
('IMG-OST-001', 'Ostéodensitométrie', 'Densitométrie osseuse', 45.00, 'IMAGERIE', 'CENTRE_IMAGERIE', 1.00),

-- Pharmacie (bases remboursement)
('PHAR-MED-001', 'Médicament remboursable 65%', 'Taux standard', 0.00, 'PHARMACIE', 'PHARMACIE', 0.65),
('PHAR-MED-002', 'Médicament remboursable 30%', 'Service médical rendu modéré', 0.00, 'PHARMACIE', 'PHARMACIE', 0.30),
('PHAR-MED-003', 'Médicament remboursable 15%', 'SMR faible', 0.00, 'PHARMACIE', 'PHARMACIE', 0.15),
('PHAR-MED-004', 'Médicament non remboursable', 'Hors liste', 0.00, 'PHARMACIE', 'PHARMACIE', 0.00),
('PHAR-DISP-001', 'Dispositif médical remboursable', 'Pansements, orthèses', 0.00, 'MATERIEL_MEDICAL', 'PHARMACIE', 0.65),

-- Dentaire
('DENT-SCA-001', 'Détartrage', '1 par an remboursé', 28.92, 'ACTE_MEDICAL', 'DENTISTE', 1.00),
('DENT-CAR-001', 'Soin carie 1 face', 'Composite', 25.00, 'ACTE_MEDICAL', 'DENTISTE', 1.00),
('DENT-CAR-002', 'Soin carie 2 faces', 'Composite', 45.00, 'ACTE_MEDICAL', 'DENTISTE', 1.00),
('DENT-DEV-001', 'Dévitalisation molaire', 'Traitement canalaire', 80.00, 'ACTE_MEDICAL', 'DENTISTE', 1.00),
('DENT-COU-001', 'Couronne céramique', 'Prothèse fixe', 350.00, 'ACTE_MEDICAL', 'DENTISTE', 1.00),

-- Optique
('OPT-VER-001', 'Verres unifocaux', 'Classe A (100% santé)', 0.00, 'MATERIEL_MEDICAL', 'OPHTALMOLOGUE', 1.00),
('OPT-VER-002', 'Verres progressifs', 'Classe A', 0.00, 'MATERIEL_MEDICAL', 'OPHTALMOLOGUE', 1.00),
('OPT-MON-001', 'Monture classe A', '100% santé', 0.00, 'MATERIEL_MEDICAL', 'OPHTALMOLOGUE', 1.00),
('OPT-LENT-001', 'Lentilles de contact', 'Annuel', 0.00, 'MATERIEL_MEDICAL', 'OPHTALMOLOGUE', 0.60),

-- Kinésithérapie
('KIN-REED-001', 'Séance rééducation', 'Par séance', 16.13, 'KINESITHERAPIE', 'KINESITHERAPEUTE', 1.00),
('KIN-DRAIN-001', 'Drainage lymphatique', 'Séance', 18.00, 'KINESITHERAPIE', 'KINESITHERAPEUTE', 1.00),
('KIN-RESP-001', 'Rééducation respiratoire', 'Séance', 20.00, 'KINESITHERAPIE', 'KINESITHERAPEUTE', 1.00),

-- Orthophonie
('ORT-BIL-001', 'Bilan orthophonique', 'Initial', 60.00, 'ORTHOPHONIE', 'ORTHOPHONISTE', 1.00),
('ORT-SEA-001', 'Séance orthophonie', 'Rééducation', 25.00, 'ORTHOPHONIE', 'ORTHOPHONISTE', 1.00),

-- Transport
('TRS-VSL-001', 'Transport VSL', 'Aller simple < 50km', 60.00, 'TRANSPORT_SANITAIRE', 'AUTRE', 1.00),
('TRS-AMB-001', 'Transport ambulance', 'Aller simple', 120.00, 'TRANSPORT_SANITAIRE', 'AUTRE', 1.00),
('TRS-TAX-001', 'Transport taxi conventionné', 'Sur prescription', 45.00, 'TRANSPORT_SANITAIRE', 'AUTRE', 1.00),

-- Hospitalisation
('HOS-JOUR-001', 'Hospitalisation complète', 'Par jour (soins)', 800.00, 'HOSPITALISATION', 'HOPITAL', 1.00),
('HOS-CHIR-001', 'Hospitalisation chirurgie', 'Forfait séjour', 1200.00, 'HOSPITALISATION', 'HOPITAL', 1.00),
('HOS-MAT-001', 'Hospitalisation maternité', 'Accouchement', 1500.00, 'HOSPITALISATION', 'HOPITAL', 1.00),
('HOS-PSY-001', 'Hospitalisation psychiatrie', 'Par jour', 600.00, 'HOSPITALISATION', 'HOPITAL', 1.00),

-- Soins infirmiers
('INF-INJ-001', 'Injection sous-cutanée/IM', 'À domicile', 8.00, 'SOINS_INFIRMIERS', 'INFIRMIER', 1.00),
('INF-PAN-001', 'Pansement simple', 'À domicile', 12.00, 'SOINS_INFIRMIERS', 'INFIRMIER', 1.00),
('INF-PAN-002', 'Pansement complexe', 'À domicile', 25.00, 'SOINS_INFIRMIERS', 'INFIRMIER', 1.00),
('INF-PERF-001', 'Perfusion', 'À domicile', 35.00, 'SOINS_INFIRMIERS', 'INFIRMIER', 1.00)
ON CONFLICT (code) DO UPDATE SET
    libelle = EXCLUDED.libelle,
    montant = EXCLUDED.montant,
    coefficient = EXCLUDED.coefficient,
    actif = TRUE,
    updated_at = NOW();

-- ============================================================
-- FORMULES TYPE FAMILLE (exemples)
-- ============================================================
INSERT INTO famille_garanties (famille_id, code_garantie, libelle, taux_remboursement, plafond_annuel, franchise, actif)
SELECT f.id, g.code, g.libelle, g.taux, g.plafond, g.franchise, TRUE
FROM familles_assurance f
CROSS JOIN (VALUES
    ('HOSP', 'Hospitalisation', 100.00, 50000.00, 0.00),
    ('CONS', 'Consultations', 70.00, 500.00, 0.00),
    ('PHAR', 'Pharmacie', 65.00, 1000.00, 0.00),
    ('DENT', 'Dentaire', 70.00, 500.00, 50.00),
    ('OPTI', 'Optique', 70.00, 300.00, 50.00),
    ('ANAL', 'Analyses', 70.00, 300.00, 0.00),
    ('IMAG', 'Imagerie', 70.00, 500.00, 0.00),
    ('KINE', 'Kinésithérapie', 70.00, 1000.00, 0.00),
    ('ORTH', 'Orthophonie', 70.00, 500.00, 0.00),
    ('TRAN', 'Transport', 65.00, 300.00, 0.00),
    ('MATE', 'Matériel médical', 65.00, 500.00, 0.00)
) AS g(code, libelle, taux, plafond, franchise)
WHERE NOT EXISTS (SELECT 1 FROM famille_garanties fg WHERE fg.famille_id = f.id);

-- ============================================================
-- FORMULES TYPE GROUPE (entreprise)
-- ============================================================
INSERT INTO groupe_garanties (groupe_id, code_garantie, libelle, taux_remboursement, plafond_annuel, franchise, actif)
SELECT g.id, gar.code, gar.libelle, gar.taux, gar.plafond, gar.franchise, TRUE
FROM groupes_assurance g
CROSS JOIN (VALUES
    ('HOSP', 'Hospitalisation', 100.00, 100000.00, 0.00),
    ('CONS', 'Consultations', 80.00, 1000.00, 0.00),
    ('PHAR', 'Pharmacie', 80.00, 2000.00, 0.00),
    ('DENT', 'Dentaire', 80.00, 1000.00, 0.00),
    ('OPTI', 'Optique', 80.00, 500.00, 0.00),
    ('ANAL', 'Analyses', 80.00, 500.00, 0.00),
    ('IMAG', 'Imagerie', 80.00, 1000.00, 0.00),
    ('KINE', 'Kinésithérapie', 80.00, 2000.00, 0.00),
    ('ORTH', 'Orthophonie', 80.00, 1000.00, 0.00),
    ('TRAN', 'Transport', 80.00, 500.00, 0.00),
    ('MATE', 'Matériel médical', 80.00, 1000.00, 0.00),
    ('PSY', 'Psychologie', 70.00, 500.00, 0.00),
    ('PREV', 'Prévention', 100.00, 200.00, 0.00)
) AS gar(code, libelle, taux, plafond, franchise)
WHERE NOT EXISTS (SELECT 1 FROM groupe_garanties gg WHERE gg.groupe_id = g.id);

-- ============================================================
-- UTILISATEURS SYSTÈME (pour triggers, jobs)
-- ============================================================
INSERT INTO users (id, email, password_hash, full_name, role, status, email_verified, created_at)
VALUES
    ('00000000-0000-0000-0000-000000000001', 'system@assurance-sante.com', '$2b$12$systemhash', 'Système Automatisé', 'SUPER_ADMIN', 'ACTIF', TRUE, NOW()),
    ('00000000-0000-0000-0000-000000000002', 'cron@assurance-sante.com', '$2b$12$cronhash', 'Job Cron', 'SUPER_ADMIN', 'ACTIF', TRUE, NOW())
ON CONFLICT (id) DO NOTHING;

-- ============================================================
-- MALADIES CHRONIQUES (ALD) - Codes CIM-10 principaux
-- ============================================================
-- Note: à insérer par assuré via assure_maladies_chroniques
-- Table de référence pour validation
CREATE TABLE IF NOT EXISTS ref_maladies_chroniques (
    code_cim10 VARCHAR(20) PRIMARY KEY,
    libelle VARCHAR(255) NOT NULL,
    ald_numero INTEGER,
    exoneree_par_defaut BOOLEAN DEFAULT TRUE
);

INSERT INTO ref_maladies_chroniques (code_cim10, libelle, ald_numero, exoneree_par_defaut) VALUES
('E10', 'Diabète insulinodépendant', 1, TRUE),
('E11', 'Diabète non insulinodépendant', 2, TRUE),
('I10', 'Hypertension artérielle essentielle', 3, TRUE),
('I25', 'Cardiopathie ischémique chronique', 4, TRUE),
('J45', 'Asthme', 5, TRUE),
('J44', 'BPCO', 6, TRUE),
('C00-C97', 'Cancers (tous sites)', 7, TRUE),
('G35', 'Sclérose en plaques', 8, TRUE),
('G40', 'Épilepsie', 9, TRUE),
('M05-M06', 'Polyarthrite rhumatoïde', 10, TRUE),
('N18', 'Insuffisance rénale chronique', 11, TRUE),
('K50', 'Maladie de Crohn', 12, TRUE),
('K51', 'Rectocolite hémorragique', 13, TRUE),
('D56', 'Thalassémie', 14, TRUE),
('D57', 'Drépanocytose', 15, TRUE),
('E84', 'Mucoviscidose', 16, TRUE),
('F20', 'Schizophrénie', 17, TRUE),
('F31', 'Trouble bipolaire', 18, TRUE),
('G20', 'Maladie de Parkinson', 19, TRUE),
('G30', 'Maladie d''Alzheimer', 20, TRUE)
ON CONFLICT (code_cim10) DO UPDATE SET
    libelle = EXCLUDED.libelle,
    ald_numero = EXCLUDED.ald_numero;

-- ============================================================
-- SPÉCIALITÉS MÉDICALES (référence)
-- ============================================================
CREATE TABLE IF NOT EXISTS ref_specialites (
    code VARCHAR(50) PRIMARY KEY,
    libelle VARCHAR(255) NOT NULL,
    categorie VARCHAR(100)
);

INSERT INTO ref_specialites (code, libelle, categorie) VALUES
('MEDECINE_GENERALE', 'Médecine générale', 'Premier recours'),
('CARDIOLOGIE', 'Cardiologie', 'Spécialité organe'),
('DERMATOLOGIE', 'Dermatologie', 'Spécialité organe'),
('ENDOCRINOLOGIE', 'Endocrinologie', 'Spécialité organe'),
('GASTROENTEROLOGIE', 'Gastro-entérologie', 'Spécialité organe'),
('GYNECOLOGIE', 'Gynécologie médicale', 'Spécialité organe'),
('HEMATOLOGIE', 'Hématologie', 'Spécialité organe'),
('NEPHROLOGIE', 'Néphrologie', 'Spécialité organe'),
('NEUROLOGIE', 'Neurologie', 'Spécialité organe'),
('OPHTALMOLOGIE', 'Ophtalmologie', 'Spécialité organe'),
('ORL', 'Oto-rhino-laryngologie', 'Spécialité organe'),
('PEDIATRIE', 'Pédiatrie', 'Spécialité population'),
('PNEUMOLOGIE', 'Pneumologie', 'Spécialité organe'),
('PSYCHIATRIE', 'Psychiatrie', 'Spécialité organe'),
('RHEUMATOLOGIE', 'Rhumatologie', 'Spécialité organe'),
('UROLOGIE', 'Urologie', 'Spécialité organe'),
('CHIRURGIE_GENERALE', 'Chirurgie générale', 'Chirurgie'),
('CHIRURGIE_ORTHOPEDIQUE', 'Chirurgie orthopédique', 'Chirurgie'),
('CHIRURGIE_VISCERALE', 'Chirurgie viscérale', 'Chirurgie'),
('CHIRURGIE_CARDIAQUE', 'Chirurgie cardiaque', 'Chirurgie'),
('CHIRURGIE_THORACIQUE', 'Chirurgie thoracique', 'Chirurgie'),
('CHIRURGIE_PLASTIQUE', 'Chirurgie plastique', 'Chirurgie'),
('ANESTHESIE_REANIMATION', 'Anesthésie-réanimation', 'Transversale'),
('RADIOLOGIE', 'Radiologie/Imagerie', 'Transversale'),
('ANATOMIE_PATHOLOGIQUE', 'Anatomopathologie', 'Transversale'),
('BIOLOGIE_MEDICALE', 'Biologie médicale', 'Transversale'),
('MEDECINE_NUCLEAIRE', 'Médecine nucléaire', 'Transversale'),
('MEDECINE_TRAVAIL', 'Médecine du travail', 'Spécialité population'),
('MEDECINE_LEGALE', 'Médecine légale', 'Transversale'),
('GERIATRIE', 'Gériatrie', 'Spécialité population'),
('SOINS_PALLIATIFS', 'Soins palliatifs', 'Transversale')
ON CONFLICT (code) DO NOTHING;