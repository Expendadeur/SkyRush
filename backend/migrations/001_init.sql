-- ================================================================
-- SCHEMA CRASHGAME FBU — Version Production Unifiée
-- backend/migrations/001_init.sql (miroir exact de migrations/001_init.sql)
-- Toutes les unités monétaires : centimes-FBU (1 FBU = 100 unités)
-- ================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ── TABLE USERS ──
CREATE TABLE IF NOT EXISTS users (
    id                  SERIAL PRIMARY KEY,
    wallet_address      VARCHAR(42)  NOT NULL UNIQUE,    -- adresse Ethereum du joueur (lowercase)
    phone_number        VARCHAR(20)  UNIQUE,              -- numéro tél avec indicatif (+257...)
    lumicash_number     VARCHAR(20),                      -- numéro Lumicash (Lumitel)
    ecocash_number      VARCHAR(20),                      -- numéro Ecocash (Econet)
    nom_complet         VARCHAR(100),                     -- KYC léger
    kyc_status          VARCHAR(20)  NOT NULL DEFAULT 'en_attente'
                        CHECK (kyc_status IN ('en_attente','verifie','rejete')),
    is_banned           BOOLEAN      NOT NULL DEFAULT FALSE,
    ban_raison          TEXT,
    sessions_jouees     INTEGER      NOT NULL DEFAULT 0,
    total_mise_interne  BIGINT       NOT NULL DEFAULT 0,  -- centimes-FBU
    total_gain_interne  BIGINT       NOT NULL DEFAULT 0,  -- centimes-FBU
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── TABLE ROUNDS ──
CREATE TABLE IF NOT EXISTS rounds (
    id                      SERIAL PRIMARY KEY,
    round_id_chain          BIGINT      NOT NULL UNIQUE,  -- ID du contrat Solidity
    seed_hash               VARCHAR(66) NOT NULL,          -- hash keccak256 publié avant round
    seed_revealed           VARCHAR(66),                   -- seed révélé après crash
    crash_point_x100        INTEGER,                       -- multiplicateur ×100 du crash
    status                  VARCHAR(20) NOT NULL DEFAULT 'attente'
                            CHECK (status IN ('attente','vol','crashed')),
    nb_joueurs              INTEGER     NOT NULL DEFAULT 0,
    volume_total_interne    BIGINT      NOT NULL DEFAULT 0, -- centimes-FBU
    pertes_joueurs_interne  BIGINT      NOT NULL DEFAULT 0, -- centimes-FBU
    gains_joueurs_interne   BIGINT      NOT NULL DEFAULT 0, -- centimes-FBU
    benefice_maison_interne BIGINT
        GENERATED ALWAYS AS (pertes_joueurs_interne - gains_joueurs_interne) STORED,
    started_at              TIMESTAMPTZ,
    crashed_at              TIMESTAMPTZ,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── TABLE SESSIONS_LOG ──
CREATE TABLE IF NOT EXISTS sessions_log (
    id                   SERIAL PRIMARY KEY,
    round_db_id          INTEGER     NOT NULL REFERENCES rounds(id) ON DELETE RESTRICT,
    round_id_chain       BIGINT      NOT NULL,
    wallet_address       VARCHAR(42) NOT NULL,
    mise_interne         BIGINT      NOT NULL,             -- centimes-FBU
    mise_fbu             NUMERIC(12,2)
        GENERATED ALWAYS AS (mise_interne / 100.0) STORED,
    auto_cashout_x100    INTEGER     NOT NULL DEFAULT 0, -- 0 si cashout manuel
    cashout_x100         INTEGER,                          -- NULL si joueur a perdu
    gain_interne         BIGINT      NOT NULL DEFAULT 0,   -- centimes-FBU : 0 si perdu
    gain_fbu             NUMERIC(12,2)
        GENERATED ALWAYS AS (gain_interne / 100.0) STORED,
    benefice_net_interne BIGINT
        GENERATED ALWAYS AS (gain_interne - mise_interne) STORED,
    a_gagne              BOOLEAN     NOT NULL DEFAULT FALSE,
    settled              BOOLEAN     NOT NULL DEFAULT FALSE,
    tx_hash_mise         VARCHAR(66),
    tx_hash_cashout      VARCHAR(66),
    created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (round_id_chain, wallet_address)
);

-- ── TABLE TRANSACTIONS ──
CREATE TABLE IF NOT EXISTS transactions (
    id                  SERIAL PRIMARY KEY,
    wallet_address      VARCHAR(42) NOT NULL,
    type                VARCHAR(20) NOT NULL
                        CHECK (type IN ('depot','retrait')),
    montant_interne     BIGINT      NOT NULL,             -- centimes-FBU
    montant_fbu         NUMERIC(12,2)
        GENERATED ALWAYS AS (montant_interne / 100.0) STORED,
    reference_paiement  VARCHAR(100) UNIQUE,              -- 'FBU-{6charsWallet}-{timestamp}'
    statut              VARCHAR(20) NOT NULL DEFAULT 'en_attente'
                        CHECK (statut IN ('en_attente','valide','rejete','annule')),
    moyen_paiement      VARCHAR(20) NOT NULL DEFAULT 'lumicash'
                        CHECK (moyen_paiement IN ('lumicash','ecocash')),
    numero_paiement     VARCHAR(20),
    tx_hash             VARCHAR(66) UNIQUE,               -- hash tx blockchain (NULL autorisé plusieurs fois)
    note_operateur      TEXT,
    validated_by        VARCHAR(64),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    validated_at        TIMESTAMPTZ
);

-- ── TABLE ROUND_SEEDS (sauvegarde crash-safe des seeds avant tx on-chain) ──
CREATE TABLE IF NOT EXISTS round_seeds (
    id          SERIAL PRIMARY KEY,
    seed_hash   VARCHAR(66) NOT NULL UNIQUE,
    seed        VARCHAR(66) NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── TABLE HOUSE_STATS ──
CREATE TABLE IF NOT EXISTS house_stats (
    id                       SERIAL PRIMARY KEY,
    date                     DATE        NOT NULL UNIQUE DEFAULT CURRENT_DATE,
    capital_debut_interne    BIGINT      NOT NULL DEFAULT 0, -- centimes-FBU début de journée
    capital_fin_interne      BIGINT      NOT NULL DEFAULT 0, -- centimes-FBU fin de journée
    benefice_net_interne     BIGINT
        GENERATED ALWAYS AS
        (COALESCE(capital_fin_interne, 0) - capital_debut_interne) STORED,
    nb_sessions              INTEGER     NOT NULL DEFAULT 0,
    nb_joueurs_uniques       INTEGER     NOT NULL DEFAULT 0,
    volume_total_interne     BIGINT      NOT NULL DEFAULT 0, -- centimes-FBU misés total
    nb_depots                INTEGER     NOT NULL DEFAULT 0,
    montant_depots_interne   BIGINT      NOT NULL DEFAULT 0,
    nb_retraits              INTEGER     NOT NULL DEFAULT 0,
    montant_retraits_interne BIGINT      NOT NULL DEFAULT 0,
    created_at               TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at               TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ════════════════════════════════════════════════════════════
-- INDEX DE PERFORMANCE
-- ════════════════════════════════════════════════════════════

CREATE INDEX IF NOT EXISTS idx_sessions_wallet      ON sessions_log(wallet_address);
CREATE INDEX IF NOT EXISTS idx_sessions_round       ON sessions_log(round_db_id);
CREATE INDEX IF NOT EXISTS idx_sessions_chain       ON sessions_log(round_id_chain);
CREATE INDEX IF NOT EXISTS idx_sessions_wallet_date ON sessions_log(wallet_address, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_wallet  ON transactions(wallet_address);
CREATE INDEX IF NOT EXISTS idx_transactions_statut  ON transactions(statut);
CREATE INDEX IF NOT EXISTS idx_transactions_type    ON transactions(type, statut);
CREATE INDEX IF NOT EXISTS idx_transactions_ref     ON transactions(reference_paiement);
CREATE INDEX IF NOT EXISTS idx_rounds_status        ON rounds(status);
CREATE INDEX IF NOT EXISTS idx_rounds_chain_id      ON rounds(round_id_chain);
CREATE INDEX IF NOT EXISTS idx_users_wallet         ON users(wallet_address);
CREATE INDEX IF NOT EXISTS idx_users_phone          ON users(phone_number);
CREATE INDEX IF NOT EXISTS idx_house_stats_date     ON house_stats(date DESC);

-- ════════════════════════════════════════════════════════════
-- TRIGGERS
-- ════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION fn_update_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION fn_update_updated_at();

CREATE OR REPLACE TRIGGER trg_house_stats_updated_at
    BEFORE UPDATE ON house_stats
    FOR EACH ROW EXECUTE FUNCTION fn_update_updated_at();

-- Mise à jour automatique des compteurs users quand une session passe à settled = true
CREATE OR REPLACE FUNCTION fn_update_user_stats_apres_session()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'UPDATE' AND NEW.settled = TRUE AND OLD.settled = FALSE THEN
        UPDATE users SET
            sessions_jouees    = sessions_jouees    + 1,
            total_mise_interne = total_mise_interne + NEW.mise_interne,
            total_gain_interne = total_gain_interne + NEW.gain_interne
        WHERE wallet_address = NEW.wallet_address;
    END IF;
    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_user_stats_apres_session
    AFTER UPDATE OF settled ON sessions_log
    FOR EACH ROW EXECUTE FUNCTION fn_update_user_stats_apres_session();

-- Mise à jour house_stats sur chaque transaction validée (insert direct ou update)
CREATE OR REPLACE FUNCTION fn_house_stats_apres_transaction()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_last_capital BIGINT;
BEGIN
    IF (TG_OP = 'INSERT' AND NEW.statut = 'valide')
       OR (TG_OP = 'UPDATE' AND NEW.statut = 'valide' AND OLD.statut <> 'valide') THEN

        SELECT COALESCE(
            (SELECT capital_fin_interne FROM house_stats ORDER BY date DESC LIMIT 1),
            0
        ) INTO v_last_capital;

        IF NEW.type = 'depot' THEN
            INSERT INTO house_stats (
                date, capital_debut_interne, capital_fin_interne,
                nb_depots, montant_depots_interne
            )
            VALUES (CURRENT_DATE, v_last_capital, v_last_capital, 1, NEW.montant_interne)
            ON CONFLICT (date) DO UPDATE
                SET nb_depots              = house_stats.nb_depots + 1,
                    montant_depots_interne = house_stats.montant_depots_interne + NEW.montant_interne,
                    updated_at             = NOW();
        ELSIF NEW.type = 'retrait' THEN
            INSERT INTO house_stats (
                date, capital_debut_interne, capital_fin_interne,
                nb_retraits, montant_retraits_interne
            )
            VALUES (CURRENT_DATE, v_last_capital, v_last_capital, 1, NEW.montant_interne)
            ON CONFLICT (date) DO UPDATE
                SET nb_retraits              = house_stats.nb_retraits + 1,
                    montant_retraits_interne = house_stats.montant_retraits_interne + NEW.montant_interne,
                    updated_at               = NOW();
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_house_stats_apres_transaction_ins
    AFTER INSERT ON transactions
    FOR EACH ROW EXECUTE FUNCTION fn_house_stats_apres_transaction();

CREATE OR REPLACE TRIGGER trg_house_stats_apres_transaction_upd
    AFTER UPDATE OF statut ON transactions
    FOR EACH ROW EXECUTE FUNCTION fn_house_stats_apres_transaction();

-- ════════════════════════════════════════════════════════════
-- FONCTIONS UTILITAIRES
-- ════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION fn_get_capital_maison()
RETURNS BIGINT LANGUAGE plpgsql AS $$
DECLARE
    v_depots   BIGINT;
    v_retraits BIGINT;
BEGIN
    SELECT COALESCE(SUM(montant_interne), 0) INTO v_depots
    FROM transactions WHERE type = 'depot' AND statut = 'valide';

    SELECT COALESCE(SUM(montant_interne), 0) INTO v_retraits
    FROM transactions WHERE type = 'retrait' AND statut = 'valide';

    RETURN v_depots - v_retraits;
END;
$$;

CREATE OR REPLACE FUNCTION fn_stats_joueur(p_wallet VARCHAR(42))
RETURNS TABLE(
    nb_sessions       BIGINT,
    total_mise_fbu    NUMERIC,
    total_gain_fbu    NUMERIC,
    benefice_net_fbu  NUMERIC,
    taux_victoire     NUMERIC
) LANGUAGE plpgsql AS $$
BEGIN
    RETURN QUERY
    SELECT
        COUNT(*)::BIGINT,
        COALESCE(SUM(mise_interne), 0) / 100.0,
        COALESCE(SUM(gain_interne), 0) / 100.0,
        COALESCE(SUM(gain_interne) - SUM(mise_interne), 0) / 100.0,
        ROUND(COALESCE(AVG(CASE WHEN a_gagne THEN 1.0 ELSE 0.0 END), 0) * 100, 2)
    FROM sessions_log
    WHERE wallet_address = LOWER(p_wallet) AND settled = TRUE;
END;
$$;
