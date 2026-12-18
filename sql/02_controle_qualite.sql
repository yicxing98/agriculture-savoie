-- Contrôles qualité — PostgreSQL / PostGIS
-- Reconstitution documentée à partir des contrôles observés (17/12/2026).
-- Lecture seule : aucune modification des données ou des journaux existants.
BEGIN READ ONLY;
SET LOCAL search_path = public, pg_catalog;

-- Référentiel communal : contrôle de complétude, topologie et clés métier.
SELECT COUNT(*) AS nombre_total,
       COUNT(*) FILTER (WHERE geom IS NULL) AS geometries_nulles,
       COUNT(*) FILTER (WHERE ST_IsEmpty(geom)) AS geometries_vides,
       COUNT(*) FILTER (WHERE NOT ST_IsValid(geom)) AS geometries_invalides,
       COUNT(*) FILTER (WHERE code_insee IS NULL) AS codes_insee_manquants
FROM raw.commune_2026;

-- Doublons des codes INSEE (aucun résultat attendu selon le contrôle initial).
SELECT code_insee, COUNT(*) AS nombre
FROM raw.commune_2026
GROUP BY code_insee
HAVING COUNT(*) > 1;

-- Type et SCR des géométries dans les deux tables sources.
SELECT 'commune_2026' AS source, ST_SRID(geom) AS srid,
       ST_GeometryType(geom) AS type_geometrie, COUNT(*) AS nombre
FROM raw.commune_2026
GROUP BY ST_SRID(geom), ST_GeometryType(geom)
UNION ALL
SELECT 'rpg_2025', ST_SRID(geom), ST_GeometryType(geom), COUNT(*)
FROM raw.rpg_2025
GROUP BY ST_SRID(geom), ST_GeometryType(geom);

-- RPG : synthèse des indicateurs de qualité.
SELECT COUNT(*) AS nombre_total,
       COUNT(*) FILTER (WHERE geom IS NULL) AS geometries_nulles,
       COUNT(*) FILTER (WHERE ST_IsEmpty(geom)) AS geometries_vides,
       COUNT(*) FILTER (WHERE NOT ST_IsValid(geom)) AS geometries_invalides,
       COUNT(*) FILTER (WHERE id_parcel IS NULL) AS identifiants_manquants,
       COUNT(*) FILTER (WHERE surf_parc IS NULL OR surf_parc <= 0) AS surfaces_anormales,
       COUNT(*) FILTER (WHERE code_cultu IS NULL) AS codes_culture_manquants
FROM raw.rpg_2025;

-- Diagnostic des géométries (motif et identifiant).
SELECT id, id_parcel, surf_parc, ST_IsValidReason(geom) AS raison
FROM raw.rpg_2025
WHERE geom IS NOT NULL AND NOT ST_IsValid(geom)
ORDER BY id;

-- Distinguer une valeur attributaire nulle, zéro et négative.
SELECT COUNT(*) FILTER (WHERE surf_parc IS NULL) AS surfaces_nulles,
       COUNT(*) FILTER (WHERE surf_parc = 0) AS surfaces_zero,
       COUNT(*) FILTER (WHERE surf_parc < 0) AS surfaces_negatives
FROM raw.rpg_2025;

-- Une surface attributaire nulle/à zéro n'implique pas une aire géométrique nulle.
-- Comparaison sans écraser la donnée source, sur géométries valides.
SELECT id, id_parcel, surf_parc AS surface_source,
       ROUND(ST_Area(geom)::numeric, 4) AS surface_calculee_m2
FROM raw.rpg_2025
WHERE (surf_parc IS NULL OR surf_parc <= 0)
  AND ST_SRID(geom) = 2154 AND ST_IsValid(geom)
ORDER BY id
LIMIT 30;

-- Traçabilité : résultats déjà journalisés, sans nouvelle insertion.
SELECT nom_table, date_controle, indicateur, valeur
FROM administration.journal_qualite
ORDER BY date_controle DESC, nom_table, id;

SELECT *
FROM administration.controle_qualite
ORDER BY date_controle DESC, id;

COMMIT;
