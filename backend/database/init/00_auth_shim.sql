-- ============================================================
-- 00_auth_shim.sql — Shim Supabase Auth pour Postgres local (dev)
-- S'exécute au premier démarrage du conteneur postgres (initdb).
-- Crée le schéma auth + auth.uid() attendus par les RLS.
-- Idempotent : sans effet néfaste si rejoué.
-- ============================================================
CREATE SCHEMA IF NOT EXISTS auth;

CREATE OR REPLACE FUNCTION auth.uid() RETURNS uuid
LANGUAGE sql STABLE AS $$
    SELECT NULL::uuid;
$$;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN CREATE ROLE anon; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN CREATE ROLE authenticated; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN CREATE ROLE service_role; END IF;
END $$;