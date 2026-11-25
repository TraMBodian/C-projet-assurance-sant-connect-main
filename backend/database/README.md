# Schéma Base de Données — Assurance Santé Connect

## Structure du dossier

```
backend/database/
├── 00_enums.sql              # 22 types ENUM (rôles, statuts, types métier)
├── 01_tables_core.sql        # 28 tables principales (UUID, timestamptz, JSONB)
├── 02_tables_relations.sql   # 15 tables de liaison + cardinalités
├── 03_indexes.sql            # 120+ indexes (composés, partiels, couvrants)
├── 04_triggers.sql           # 15 fonctions + 50+ triggers (updated_at, audit, calculs, validation)
├── 05_rls_policies.sql       # RLS complète sur 35 tables (Supabase Auth)
├── 06_constraints.sql        # 80+ contraintes CHECK, UNIQUE, FK nommées
├── 07_functions.sql          # 15 fonctions RPC (recherche, dashboard, calculs, RGPD)
├── 08_seed_data.sql          # 60+ tarifs CCAM/NGAP, formules, références
├── supabase_schema.sql       # Fichier unique pour `supabase db push`
├── README.md                 # Ce fichier
```

## Ordre d'exécution

### Option A : Supabase CLI (recommandé)
```bash
# Depuis la racine du projet
supabase db push --file backend/database/supabase_schema.sql
```

### Option B : Supabase Dashboard
1. Aller dans **SQL Editor**
2. Copier-coller le contenu de `supabase_schema.sql`
3. Exécuter

### Option C : Flyway (Spring Boot)
Les migrations Flyway sont dans `backend/src/main/resources/db/migration/` :
- `V1__complete_schema.sql` — Schéma complet (enums, tables, indexes, contraintes)
- `V2__rls_and_functions.sql` — RLS, triggers, fonctions RPC, seed data

Spring Boot les exécute automatiquement au démarrage (`spring.flyway.enabled=true`).

## Points clés du schéma

### Sécurité (RLS)
- **Activée sur les 35 tables**
- Policies basées sur `auth.uid()` + `user_familles` + `patient_provider_assignment`
- 3 rôles : `SUPER_ADMIN/ADMIN/GESTIONNAIRE` (tout), `PRESTATAIRE` (ses patients), `ASSURE` (sa famille)

### Performance
- Index composés sur toutes les requêtes métier fréquentes
- Index partiels pour statuts actifs (`WHERE statut = 'ACTIF'`)
- UUID PK = compatible Supabase Realtime

### Intégrité
- 22 ENUMs = pas de typo possible
- 80+ contraintes CHECK (dates, montants, formats, cohérence)
- Triggers `updated_at` + `updated_by` automatiques
- Audit trail complet sur tables critiques

### Extensibilité
- JSONB pour `garanties`, `couverture`, `metadata`, `medicaments`
- Pas de migration pour ajouter champs optionnels

## Tables principales

| Table | Description | RLS |
|-------|-------------|-----|
| `users` | Utilisateurs (auth + profil) | ✅ Own + Admin |
| `familles_assurance` | Foyers assurés | ✅ Membres + Admin |
| `groupes_assurance` | Contrats entreprise | ✅ RH + Admin |
| `assures` | Bénéficiaires (lien titulaire/conjoint/enfant) | ✅ Famille + Prestataire assigné |
| `prestataires` | Médecins, pharmacies, labos, hôpitaux | ✅ Public (actifs) + Own + Admin |
| `polices` | Contrats d'assurance | ✅ Famille + Admin |
| `sinistres` | Demandes de remboursement | ✅ Famille + Admin |
| `consultations` | RDV / actes médicaux | ✅ Famille + Prestataire |
| `prescriptions` | Ordonnances | ✅ Famille + Prescripteur |
| `prestations` | Actes facturés | ✅ Famille + Prestataire |
| `paiements_primes` | Échéanciers primes | ✅ Famille + Admin |
| `documents_medicaux` | Pièces jointes (PDF, images) | ✅ Famille + Auteur + Prestataire |
| `patient_provider_assignment` | Médecin traitant / réseau | ✅ Prestataire + Famille + Admin |
| `tarifs` | Référentiel CCAM/NGAP | ✅ Public (actifs) |
| `remboursements` | Détail remboursements | ✅ Famille + Admin |
| `rendez_vous` | Agenda partagé | ✅ Famille + Prestataire |

## Variables d'environnement requises (backend/.env)

```bash
# Supabase
DB_URL=jdbc:postgresql://aws-0-[region].pooler.supabase.com:5432/postgres?sslmode=require
DB_USER=postgres.[project-ref]
DB_PASSWORD=[password]
SUPABASE_URL=https://[project-ref].supabase.co
SUPABASE_ANON_KEY=[anon-key]
SUPABASE_SERVICE_ROLE_KEY=[service-role-key]

# JWT
JWT_SECRET=[base64 64+ chars via: openssl rand -base64 64]
```

## Commandes utiles

```bash
# Générer JWT_SECRET
openssl rand -base64 64

# Vérifier migrations Flyway
./mvnw flyway:info

# Réinitialiser base (dev seulement)
./mvnw flyway:clean flyway:migrate

# Exporter données assuré (RGPD)
SELECT export_assure_data('uuid-assure');

# Nettoyer sessions expirées (cron quotidien)
SELECT cleanup_expired_sessions();

# Mettre à jour statuts polices (cron quotidien)
SELECT update_polices_status();
```

## Maintenance

- **Ajouter un ENUM** : Modifier `00_enums.sql` + créer migration Flyway `V3__add_enum_xxx.sql`
- **Ajouter une table** : Créer `V3__add_table_xxx.sql` avec table + indexes + RLS + triggers
- **Modifier RLS** : Créer migration `V3__update_rls_xxx.sql` avec `DROP POLICY` + `CREATE POLICY`
- **Seed data** : Modifier `08_seed_data.sql` + relancer via Supabase Dashboard ou migration Flyway