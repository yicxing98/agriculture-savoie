--
-- PostgreSQL database dump
--

\restrict cw1lGVzIRQGajGF7hkfHc77bdUhS4xKtjPuAFI8eeTPjVn8MV4TnZynzDJjNBI7

-- Dumped from database version 19.0 (Postgres.app)
-- Dumped by pg_dump version 19.0 (Postgres.app)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: administration; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA administration;


--
-- Name: SCHEMA administration; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA administration IS 'Métadonnées, suivi des imports et contrôle qualité';


--
-- Name: agriculture; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA agriculture;


--
-- Name: SCHEMA agriculture; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA agriculture IS 'Données agricoles validées et harmonisées';


--
-- Name: analysis; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA analysis;


--
-- Name: SCHEMA analysis; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA analysis IS 'Résultats des analyses et indicateurs territoriaux';


--
-- Name: archives; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA archives;


--
-- Name: SCHEMA archives; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA archives IS 'Archivage des versions historiques des données';


--
-- Name: raw; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA raw;


--
-- Name: SCHEMA raw; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA raw IS 'Données sources brutes non modifiées';


--
-- Name: referentiel; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA referentiel;


--
-- Name: SCHEMA referentiel; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA referentiel IS 'Référentiels géographiques de référence';


--
-- Name: postgis; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA public;


--
-- Name: EXTENSION postgis; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION postgis IS 'PostGIS geometry and geography spatial types and functions';


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: controle_qualite; Type: TABLE; Schema: administration; Owner: -
--

CREATE TABLE administration.controle_qualite (
    id bigint NOT NULL,
    nom_table text NOT NULL,
    date_controle timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    nombre_total bigint,
    geometries_nulles bigint,
    geometries_vides bigint,
    geometries_invalides bigint,
    codes_insee_manquants bigint,
    codes_insee_dupliques bigint
);


--
-- Name: controle_qualite_id_seq; Type: SEQUENCE; Schema: administration; Owner: -
--

ALTER TABLE administration.controle_qualite ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME administration.controle_qualite_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: dictionnaire_donnees; Type: VIEW; Schema: administration; Owner: -
--

CREATE VIEW administration.dictionnaire_donnees AS
 SELECT n.nspname AS schema_name,
    c.relname AS nom_table,
    a.attnum AS "position",
    a.attname AS nom_champ,
    format_type(a.atttypid, a.atttypmod) AS type_donnee,
    (NOT a.attnotnull) AS nullable,
    col_description(c.oid, (a.attnum)::integer) AS description
   FROM ((pg_attribute a
     JOIN pg_class c ON ((a.attrelid = c.oid)))
     JOIN pg_namespace n ON ((c.relnamespace = n.oid)))
  WHERE ((n.nspname = ANY (ARRAY['raw'::name, 'referentiel'::name, 'agriculture'::name, 'analysis'::name, 'administration'::name, 'archives'::name])) AND (c.relkind = ANY (ARRAY['r'::"char", 'v'::"char", 'm'::"char", 'p'::"char"])) AND (a.attnum > 0) AND (NOT a.attisdropped));


--
-- Name: journal_archivage; Type: TABLE; Schema: administration; Owner: -
--

CREATE TABLE administration.journal_archivage (
    id bigint NOT NULL,
    table_source text NOT NULL,
    table_archive text NOT NULL,
    millesime integer,
    date_archivage timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    nombre_lignes bigint,
    commentaire text
);


--
-- Name: journal_archivage_id_seq; Type: SEQUENCE; Schema: administration; Owner: -
--

ALTER TABLE administration.journal_archivage ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME administration.journal_archivage_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: journal_qualite; Type: TABLE; Schema: administration; Owner: -
--

CREATE TABLE administration.journal_qualite (
    id bigint NOT NULL,
    nom_table text NOT NULL,
    date_controle timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    indicateur text NOT NULL,
    valeur bigint NOT NULL
);


--
-- Name: journal_qualite_id_seq; Type: SEQUENCE; Schema: administration; Owner: -
--

ALTER TABLE administration.journal_qualite ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME administration.journal_qualite_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: metadonnees; Type: TABLE; Schema: administration; Owner: -
--

CREATE TABLE administration.metadonnees (
    nom_table text NOT NULL,
    titre text NOT NULL,
    description text,
    producteur text,
    source text,
    url_source text,
    millesime text,
    emprise text,
    srid integer,
    licence_source text,
    frequence_mise_a_jour text,
    limites_utilisation text,
    date_catalogage timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


--
-- Name: reparations_rpg_2025; Type: TABLE; Schema: administration; Owner: -
--

CREATE TABLE administration.reparations_rpg_2025 (
    id integer,
    id_parcel character varying,
    surf_parc double precision,
    raison text,
    geom_source public.geometry(MultiPolygon,2154),
    geom_corrigee public.geometry,
    date_reparation timestamp with time zone
);


--
-- Name: RPG_Parcelles; Type: TABLE; Schema: agriculture; Owner: -
--

CREATE TABLE agriculture."RPG_Parcelles" (
    id integer NOT NULL,
    geom public.geometry(MultiPolygon,2154),
    fid bigint,
    id_parcel character varying,
    surf_parc double precision,
    cat_cult_p character varying(3),
    code_cultu character varying(4),
    code_group integer,
    "precision" character varying(12),
    gcp boolean,
    pp boolean,
    bio boolean,
    iae boolean
);


--
-- Name: RPG_Parcelles_id_seq; Type: SEQUENCE; Schema: agriculture; Owner: -
--

CREATE SEQUENCE agriculture."RPG_Parcelles_id_seq"
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: RPG_Parcelles_id_seq; Type: SEQUENCE OWNED BY; Schema: agriculture; Owner: -
--

ALTER SEQUENCE agriculture."RPG_Parcelles_id_seq" OWNED BY agriculture."RPG_Parcelles".id;


--
-- Name: parcelles_2025; Type: TABLE; Schema: agriculture; Owner: -
--

CREATE TABLE agriculture.parcelles_2025 (
    id integer NOT NULL,
    id_parcel character varying,
    geom public.geometry(MultiPolygon,2154) NOT NULL,
    surf_parc double precision,
    surface_m2 double precision,
    surface_ha double precision,
    cat_cult_p character varying(3),
    code_cultu character varying(4),
    code_group integer,
    statut_qc text
);


--
-- Name: COLUMN parcelles_2025.id_parcel; Type: COMMENT; Schema: agriculture; Owner: -
--

COMMENT ON COLUMN agriculture.parcelles_2025.id_parcel IS 'Identifiant de la parcelle dans la source RPG.';


--
-- Name: COLUMN parcelles_2025.surf_parc; Type: COMMENT; Schema: agriculture; Owner: -
--

COMMENT ON COLUMN agriculture.parcelles_2025.surf_parc IS 'Valeur de surface conservée depuis la source RPG.';


--
-- Name: COLUMN parcelles_2025.surface_m2; Type: COMMENT; Schema: agriculture; Owner: -
--

COMMENT ON COLUMN agriculture.parcelles_2025.surface_m2 IS 'Surface géométrique calculée en mètres carrés, Lambert-93.';


--
-- Name: COLUMN parcelles_2025.surface_ha; Type: COMMENT; Schema: agriculture; Owner: -
--

COMMENT ON COLUMN agriculture.parcelles_2025.surface_ha IS 'Surface géométrique calculée en hectares.';


--
-- Name: COLUMN parcelles_2025.code_cultu; Type: COMMENT; Schema: agriculture; Owner: -
--

COMMENT ON COLUMN agriculture.parcelles_2025.code_cultu IS 'Code de la culture principale selon la nomenclature RPG.';


--
-- Name: COLUMN parcelles_2025.statut_qc; Type: COMMENT; Schema: agriculture; Owner: -
--

COMMENT ON COLUMN agriculture.parcelles_2025.statut_qc IS 'Statut de la géométrie après contrôle qualité.';


--
-- Name: statistiques_agricoles_savoie_2025; Type: TABLE; Schema: analysis; Owner: -
--

CREATE TABLE analysis.statistiques_agricoles_savoie_2025 (
    code_insee character varying NOT NULL,
    nom_officiel character varying,
    surface_commune_ha numeric,
    nombre_parcelles bigint,
    surface_agricole_ha numeric,
    taux_agricole_pct numeric,
    geom public.geometry(MultiPolygon,2154)
);


--
-- Name: COLUMN statistiques_agricoles_savoie_2025.surface_commune_ha; Type: COMMENT; Schema: analysis; Owner: -
--

COMMENT ON COLUMN analysis.statistiques_agricoles_savoie_2025.surface_commune_ha IS 'Surface géométrique de la commune en hectares.';


--
-- Name: COLUMN statistiques_agricoles_savoie_2025.nombre_parcelles; Type: COMMENT; Schema: analysis; Owner: -
--

COMMENT ON COLUMN analysis.statistiques_agricoles_savoie_2025.nombre_parcelles IS 'Nombre de parcelles RPG ayant une intersection surfacique positive avec la commune.';


--
-- Name: COLUMN statistiques_agricoles_savoie_2025.surface_agricole_ha; Type: COMMENT; Schema: analysis; Owner: -
--

COMMENT ON COLUMN analysis.statistiques_agricoles_savoie_2025.surface_agricole_ha IS 'Somme des surfaces des parcelles RPG intersectant la commune, en hectares.';


--
-- Name: COLUMN statistiques_agricoles_savoie_2025.taux_agricole_pct; Type: COMMENT; Schema: analysis; Owner: -
--

COMMENT ON COLUMN analysis.statistiques_agricoles_savoie_2025.taux_agricole_pct IS 'Rapport entre la surface RPG calculée et la surface communale, en pourcentage.';


--
-- Name: statistiques_agricoles_savoie_actuelles; Type: VIEW; Schema: analysis; Owner: -
--

CREATE VIEW analysis.statistiques_agricoles_savoie_actuelles AS
 SELECT code_insee,
    nom_officiel,
    surface_commune_ha,
    nombre_parcelles,
    surface_agricole_ha,
    taux_agricole_pct,
    geom
   FROM analysis.statistiques_agricoles_savoie_2025;


--
-- Name: statistiques_agricoles_savoie_2025_v1; Type: TABLE; Schema: archives; Owner: -
--

CREATE TABLE archives.statistiques_agricoles_savoie_2025_v1 (
    code_insee character varying CONSTRAINT statistiques_agricoles_savoie_2025_code_insee_not_null NOT NULL,
    nom_officiel character varying,
    surface_commune_ha numeric,
    nombre_parcelles bigint,
    surface_agricole_ha numeric,
    taux_agricole_pct numeric,
    geom public.geometry(MultiPolygon,2154)
);


--
-- Name: COLUMN statistiques_agricoles_savoie_2025_v1.surface_commune_ha; Type: COMMENT; Schema: archives; Owner: -
--

COMMENT ON COLUMN archives.statistiques_agricoles_savoie_2025_v1.surface_commune_ha IS 'Surface géométrique de la commune en hectares.';


--
-- Name: COLUMN statistiques_agricoles_savoie_2025_v1.nombre_parcelles; Type: COMMENT; Schema: archives; Owner: -
--

COMMENT ON COLUMN archives.statistiques_agricoles_savoie_2025_v1.nombre_parcelles IS 'Nombre de parcelles RPG ayant une intersection surfacique positive avec la commune.';


--
-- Name: COLUMN statistiques_agricoles_savoie_2025_v1.surface_agricole_ha; Type: COMMENT; Schema: archives; Owner: -
--

COMMENT ON COLUMN archives.statistiques_agricoles_savoie_2025_v1.surface_agricole_ha IS 'Somme des surfaces des parcelles RPG intersectant la commune, en hectares.';


--
-- Name: COLUMN statistiques_agricoles_savoie_2025_v1.taux_agricole_pct; Type: COMMENT; Schema: archives; Owner: -
--

COMMENT ON COLUMN archives.statistiques_agricoles_savoie_2025_v1.taux_agricole_pct IS 'Rapport entre la surface RPG calculée et la surface communale, en pourcentage.';


--
-- Name: rpg_2025; Type: TABLE; Schema: raw; Owner: -
--

CREATE TABLE raw.rpg_2025 (
    id integer CONSTRAINT "RPG_Parcelles_id_not_null" NOT NULL,
    geom public.geometry(MultiPolygon,2154),
    fid bigint,
    id_parcel character varying,
    surf_parc double precision,
    cat_cult_p character varying(3),
    code_cultu character varying(4),
    code_group integer,
    "precision" character varying(12),
    gcp boolean,
    pp boolean,
    bio boolean,
    iae boolean
);


--
-- Name: RPG_Parcelles_id_seq; Type: SEQUENCE; Schema: raw; Owner: -
--

CREATE SEQUENCE raw."RPG_Parcelles_id_seq"
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: RPG_Parcelles_id_seq; Type: SEQUENCE OWNED BY; Schema: raw; Owner: -
--

ALTER SEQUENCE raw."RPG_Parcelles_id_seq" OWNED BY raw.rpg_2025.id;


--
-- Name: commune; Type: TABLE; Schema: raw; Owner: -
--

CREATE TABLE raw.commune (
    id integer NOT NULL,
    geom public.geometry(MultiPolygon,2154),
    fid bigint,
    cleabs character varying(24),
    nom_officiel character varying,
    nom_officiel_en_majuscules character varying,
    statut character varying,
    code_insee character varying,
    population integer,
    date_du_recensement date,
    organisme_recenseur character varying,
    code_insee_du_canton character varying,
    code_insee_de_l_arrondissement character varying(5),
    code_insee_du_departement character varying,
    code_insee_de_la_region character varying,
    code_siren character varying,
    codes_siren_des_epci character varying,
    code_postal character varying,
    superficie_cadastrale integer
);


--
-- Name: commune_2026; Type: TABLE; Schema: raw; Owner: -
--

CREATE TABLE raw.commune_2026 (
    id integer NOT NULL,
    geom public.geometry(MultiPolygon,2154),
    fid bigint,
    cleabs character varying(24),
    nom_officiel character varying,
    nom_officiel_en_majuscules character varying,
    statut character varying,
    code_insee character varying,
    population integer,
    date_du_recensement date,
    organisme_recenseur character varying,
    code_insee_du_canton character varying,
    code_insee_de_l_arrondissement character varying(5),
    code_insee_du_departement character varying,
    code_insee_de_la_region character varying,
    code_siren character varying,
    codes_siren_des_epci character varying,
    code_postal character varying,
    superficie_cadastrale integer
);


--
-- Name: commune_2026_id_seq; Type: SEQUENCE; Schema: raw; Owner: -
--

CREATE SEQUENCE raw.commune_2026_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: commune_2026_id_seq; Type: SEQUENCE OWNED BY; Schema: raw; Owner: -
--

ALTER SEQUENCE raw.commune_2026_id_seq OWNED BY raw.commune_2026.id;


--
-- Name: commune_id_seq; Type: SEQUENCE; Schema: raw; Owner: -
--

CREATE SEQUENCE raw.commune_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: commune_id_seq; Type: SEQUENCE OWNED BY; Schema: raw; Owner: -
--

ALTER SEQUENCE raw.commune_id_seq OWNED BY raw.commune.id;


--
-- Name: commune_ara; Type: TABLE; Schema: referentiel; Owner: -
--

CREATE TABLE referentiel.commune_ara (
    id integer,
    geom public.geometry(MultiPolygon,2154) NOT NULL,
    fid bigint,
    cleabs character varying(24),
    nom_officiel character varying,
    nom_officiel_en_majuscules character varying,
    statut character varying,
    code_insee character varying NOT NULL,
    population integer,
    date_du_recensement date,
    organisme_recenseur character varying,
    code_insee_du_canton character varying,
    code_insee_de_l_arrondissement character varying(5),
    code_insee_du_departement character varying,
    code_insee_de_la_region character varying,
    code_siren character varying,
    codes_siren_des_epci character varying,
    code_postal character varying,
    superficie_cadastrale integer
);


--
-- Name: TABLE commune_ara; Type: COMMENT; Schema: referentiel; Owner: -
--

COMMENT ON TABLE referentiel.commune_ara IS 'Communes de la région Auvergne-Rhône-Alpes,
issues du référentiel IGN ADMIN EXPRESS COG 2026.';


--
-- Name: commune_savoie; Type: VIEW; Schema: referentiel; Owner: -
--

CREATE VIEW referentiel.commune_savoie AS
 SELECT id,
    geom,
    fid,
    cleabs,
    nom_officiel,
    nom_officiel_en_majuscules,
    statut,
    code_insee,
    population,
    date_du_recensement,
    organisme_recenseur,
    code_insee_du_canton,
    code_insee_de_l_arrondissement,
    code_insee_du_departement,
    code_insee_de_la_region,
    code_siren,
    codes_siren_des_epci,
    code_postal,
    superficie_cadastrale
   FROM referentiel.commune_ara
  WHERE ("left"((code_insee)::text, 2) = '73'::text);


--
-- Name: VIEW commune_savoie; Type: COMMENT; Schema: referentiel; Owner: -
--

COMMENT ON VIEW referentiel.commune_savoie IS 'Vue des communes du département de la Savoie (73).';


--
-- Name: RPG_Parcelles id; Type: DEFAULT; Schema: agriculture; Owner: -
--

ALTER TABLE ONLY agriculture."RPG_Parcelles" ALTER COLUMN id SET DEFAULT nextval('agriculture."RPG_Parcelles_id_seq"'::regclass);


--
-- Name: commune id; Type: DEFAULT; Schema: raw; Owner: -
--

ALTER TABLE ONLY raw.commune ALTER COLUMN id SET DEFAULT nextval('raw.commune_id_seq'::regclass);


--
-- Name: commune_2026 id; Type: DEFAULT; Schema: raw; Owner: -
--

ALTER TABLE ONLY raw.commune_2026 ALTER COLUMN id SET DEFAULT nextval('raw.commune_2026_id_seq'::regclass);


--
-- Name: rpg_2025 id; Type: DEFAULT; Schema: raw; Owner: -
--

ALTER TABLE ONLY raw.rpg_2025 ALTER COLUMN id SET DEFAULT nextval('raw."RPG_Parcelles_id_seq"'::regclass);


--
-- Name: controle_qualite controle_qualite_pkey; Type: CONSTRAINT; Schema: administration; Owner: -
--

ALTER TABLE ONLY administration.controle_qualite
    ADD CONSTRAINT controle_qualite_pkey PRIMARY KEY (id);


--
-- Name: journal_archivage journal_archivage_pkey; Type: CONSTRAINT; Schema: administration; Owner: -
--

ALTER TABLE ONLY administration.journal_archivage
    ADD CONSTRAINT journal_archivage_pkey PRIMARY KEY (id);


--
-- Name: journal_archivage journal_archivage_table_archive_key; Type: CONSTRAINT; Schema: administration; Owner: -
--

ALTER TABLE ONLY administration.journal_archivage
    ADD CONSTRAINT journal_archivage_table_archive_key UNIQUE (table_archive);


--
-- Name: journal_qualite journal_qualite_pkey; Type: CONSTRAINT; Schema: administration; Owner: -
--

ALTER TABLE ONLY administration.journal_qualite
    ADD CONSTRAINT journal_qualite_pkey PRIMARY KEY (id);


--
-- Name: metadonnees metadonnees_pkey; Type: CONSTRAINT; Schema: administration; Owner: -
--

ALTER TABLE ONLY administration.metadonnees
    ADD CONSTRAINT metadonnees_pkey PRIMARY KEY (nom_table);


--
-- Name: RPG_Parcelles RPG_Parcelles_pkey; Type: CONSTRAINT; Schema: agriculture; Owner: -
--

ALTER TABLE ONLY agriculture."RPG_Parcelles"
    ADD CONSTRAINT "RPG_Parcelles_pkey" PRIMARY KEY (id);


--
-- Name: parcelles_2025 parcelles_2025_pkey; Type: CONSTRAINT; Schema: agriculture; Owner: -
--

ALTER TABLE ONLY agriculture.parcelles_2025
    ADD CONSTRAINT parcelles_2025_pkey PRIMARY KEY (id);


--
-- Name: statistiques_agricoles_savoie_2025 statistiques_agricoles_savoie_2025_pkey; Type: CONSTRAINT; Schema: analysis; Owner: -
--

ALTER TABLE ONLY analysis.statistiques_agricoles_savoie_2025
    ADD CONSTRAINT statistiques_agricoles_savoie_2025_pkey PRIMARY KEY (code_insee);


--
-- Name: statistiques_agricoles_savoie_2025_v1 statistiques_agricoles_savoie_2025_v1_pkey; Type: CONSTRAINT; Schema: archives; Owner: -
--

ALTER TABLE ONLY archives.statistiques_agricoles_savoie_2025_v1
    ADD CONSTRAINT statistiques_agricoles_savoie_2025_v1_pkey PRIMARY KEY (code_insee);


--
-- Name: rpg_2025 RPG_Parcelles_pkey; Type: CONSTRAINT; Schema: raw; Owner: -
--

ALTER TABLE ONLY raw.rpg_2025
    ADD CONSTRAINT "RPG_Parcelles_pkey" PRIMARY KEY (id);


--
-- Name: commune_2026 commune_2026_pkey; Type: CONSTRAINT; Schema: raw; Owner: -
--

ALTER TABLE ONLY raw.commune_2026
    ADD CONSTRAINT commune_2026_pkey PRIMARY KEY (id);


--
-- Name: commune commune_pkey; Type: CONSTRAINT; Schema: raw; Owner: -
--

ALTER TABLE ONLY raw.commune
    ADD CONSTRAINT commune_pkey PRIMARY KEY (id);


--
-- Name: commune_ara commune_ara_pkey; Type: CONSTRAINT; Schema: referentiel; Owner: -
--

ALTER TABLE ONLY referentiel.commune_ara
    ADD CONSTRAINT commune_ara_pkey PRIMARY KEY (code_insee);


--
-- Name: idx_parcelles_2025_culture; Type: INDEX; Schema: agriculture; Owner: -
--

CREATE INDEX idx_parcelles_2025_culture ON agriculture.parcelles_2025 USING btree (code_cultu);


--
-- Name: idx_parcelles_2025_geom; Type: INDEX; Schema: agriculture; Owner: -
--

CREATE INDEX idx_parcelles_2025_geom ON agriculture.parcelles_2025 USING gist (geom);


--
-- Name: sidx_RPG_Parcelles_geom; Type: INDEX; Schema: agriculture; Owner: -
--

CREATE INDEX "sidx_RPG_Parcelles_geom" ON agriculture."RPG_Parcelles" USING gist (geom);


--
-- Name: idx_stats_savoie_geom; Type: INDEX; Schema: analysis; Owner: -
--

CREATE INDEX idx_stats_savoie_geom ON analysis.statistiques_agricoles_savoie_2025 USING gist (geom);


--
-- Name: statistiques_agricoles_savoie_2025_v1_geom_idx; Type: INDEX; Schema: archives; Owner: -
--

CREATE INDEX statistiques_agricoles_savoie_2025_v1_geom_idx ON archives.statistiques_agricoles_savoie_2025_v1 USING gist (geom);


--
-- Name: sidx_RPG_Parcelles_geom; Type: INDEX; Schema: raw; Owner: -
--

CREATE INDEX "sidx_RPG_Parcelles_geom" ON raw.rpg_2025 USING gist (geom);


--
-- Name: sidx_commune_2026_geom; Type: INDEX; Schema: raw; Owner: -
--

CREATE INDEX sidx_commune_2026_geom ON raw.commune_2026 USING gist (geom);


--
-- Name: sidx_commune_geom; Type: INDEX; Schema: raw; Owner: -
--

CREATE INDEX sidx_commune_geom ON raw.commune USING gist (geom);


--
-- Name: idx_commune_ara_geom; Type: INDEX; Schema: referentiel; Owner: -
--

CREATE INDEX idx_commune_ara_geom ON referentiel.commune_ara USING gist (geom);


--
-- PostgreSQL database dump complete
--

\unrestrict cw1lGVzIRQGajGF7hkfHc77bdUhS4xKtjPuAFI8eeTPjVn8MV4TnZynzDJjNBI7

