-- ============================================================
-- supabase_schema.sql — Schéma complet pour Supabase
-- Concaténation ordonnée de tous les fichiers database/
-- Usage: supabase db push --file backend/database/supabase_schema.sql
-- Ou copier-coller dans Supabase Dashboard > SQL Editor
-- ============================================================

-- 00_enums.sql
\ir 00_enums.sql

-- 01_tables_core.sql
\ir 01_tables_core.sql

-- 02_tables_relations.sql
\ir 02_tables_relations.sql

-- 03_indexes.sql
\ir 03_indexes.sql

-- 04_triggers.sql
\ir 04_triggers.sql

-- 05_rls_policies.sql
\ir 05_rls_policies.sql

-- 06_constraints.sql
\ir 06_constraints.sql

-- 07_functions.sql
\ir 07_functions.sql

-- 08_seed_data.sql
\ir 08_seed_data.sql