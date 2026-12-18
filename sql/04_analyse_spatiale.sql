-- Analyse spatiale : surfaces RPG 2025 par commune de Savoie (limites 2026).
-- Reconstitution de la méthode d'intersection, à vérifier sur la base de travail.
-- Requêtes de lecture seule ; le recalcul complet peut être long.
BEGIN READ ONLY;
SET LOCAL search_path = public, pg_catalog;

-- Préconditions : même SCR métrique, géométries polygonales et valides.
SELECT 'communes_savoie' AS couche, ST_SRID(geom) AS srid,
       COUNT(*) AS nombre, COUNT(*) FILTER (WHERE NOT ST_IsValid(geom)) AS invalides
FROM referentiel.commune_savoie GROUP BY ST_SRID(geom)
UNION ALL
SELECT 'parcelles_2025', ST_SRID(geom), COUNT(*),
       COUNT(*) FILTER (WHERE NOT ST_IsValid(geom))
FROM agriculture.parcelles_2025 GROUP BY ST_SRID(geom);

-- Recalcul indépendant, uniquement sur surfaces d'intersection positives.
-- ST_Intersects utilise les index spatiaux existants (GiST).
-- Les surfaces planimétriques en m² sont converties en hectares.
-- Attention : une parcelle peut contribuer à plusieurs communes.
-- La somme des aires n'est pas une union topologique des géométries.
WITH intersections AS MATERIALIZED (
    SELECT c.code_insee, p.id, ST_Area(ST_Intersection(c.geom, p.geom)) AS aire_m2
    FROM referentiel.commune_savoie c
    JOIN agriculture.parcelles_2025 p ON ST_Intersects(c.geom, p.geom)
    WHERE ST_IsValid(c.geom) AND ST_IsValid(p.geom)
      AND NOT ST_IsEmpty(c.geom) AND NOT ST_IsEmpty(p.geom)
), agregats AS (
    SELECT code_insee, COUNT(*) AS nombre_parcelles,
           SUM(aire_m2) AS surface_rpg_m2
    FROM intersections
    WHERE aire_m2 > 0
    GROUP BY code_insee
), recalcul AS (
    SELECT c.code_insee, c.nom_officiel,
           ROUND((ST_Area(c.geom) / 10000.0)::numeric, 2) AS surface_commune_ha,
           COALESCE(a.nombre_parcelles, 0) AS nombre_parcelles,
           ROUND((COALESCE(a.surface_rpg_m2, 0) / 10000.0)::numeric, 2)
               AS surface_agricole_ha,
           ROUND((100.0 * COALESCE(a.surface_rpg_m2, 0)
                 / NULLIF(ST_Area(c.geom), 0))::numeric, 2) AS taux_agricole_pct
    FROM referentiel.commune_savoie c
    LEFT JOIN agregats a USING (code_insee)
)
-- Comparaison au résultat enregistré. Les tolérances tiennent compte de
-- l'arrondi au centième ; tout écart significatif mérite une investigation.
SELECT COALESCE(r.code_insee, s.code_insee) AS code_insee,
       r.nom_officiel, s.nom_officiel AS nom_enregistre,
       r.nombre_parcelles AS parcelles_recalculees,
       s.nombre_parcelles AS parcelles_enregistrees,
       r.surface_agricole_ha AS ha_recalcules,
       s.surface_agricole_ha AS ha_enregistres,
       r.taux_agricole_pct AS pct_recalcule,
       s.taux_agricole_pct AS pct_enregistre
FROM recalcul r
FULL JOIN analysis.statistiques_agricoles_savoie_2025 s USING (code_insee)
WHERE r.code_insee IS NULL OR s.code_insee IS NULL
   OR r.nom_officiel IS DISTINCT FROM s.nom_officiel
   OR r.nombre_parcelles IS DISTINCT FROM s.nombre_parcelles
   OR (r.surface_commune_ha IS NULL) <> (s.surface_commune_ha IS NULL)
   OR (r.surface_agricole_ha IS NULL) <> (s.surface_agricole_ha IS NULL)
   OR (r.taux_agricole_pct IS NULL) <> (s.taux_agricole_pct IS NULL)
   OR ABS(r.surface_commune_ha - s.surface_commune_ha) > 0.01
   OR ABS(r.surface_agricole_ha - s.surface_agricole_ha) > 0.01
   OR ABS(r.taux_agricole_pct - s.taux_agricole_pct) > 0.01
ORDER BY code_insee;

-- Indicateurs départementaux à partir de la table de résultats existante.
SELECT COUNT(*) AS communes,
       SUM(surface_commune_ha) AS surface_commune_ha,
       SUM(surface_agricole_ha) AS surface_rpg_ha,
       ROUND(100 * SUM(surface_agricole_ha) /
             NULLIF(SUM(surface_commune_ha), 0), 2) AS part_rpg_pct,
       SUM(nombre_parcelles) AS comptages_commune_parcelle_non_uniques
FROM analysis.statistiques_agricoles_savoie_2025;

-- Contrôle des valeurs anormales et de l'intégrité de la couverture communale.
SELECT code_insee, nom_officiel, surface_commune_ha, surface_agricole_ha,
       taux_agricole_pct, nombre_parcelles
FROM analysis.statistiques_agricoles_savoie_2025
WHERE surface_commune_ha IS NULL OR surface_commune_ha <= 0
   OR surface_agricole_ha IS NULL OR surface_agricole_ha < 0
   OR taux_agricole_pct IS NULL OR taux_agricole_pct NOT BETWEEN 0 AND 100
   OR nombre_parcelles IS NULL OR nombre_parcelles < 0
   OR geom IS NULL OR ST_IsEmpty(geom) OR NOT ST_IsValid(geom);

-- Consultation de la vue stable de diffusion.
SELECT code_insee, nom_officiel, surface_commune_ha, nombre_parcelles,
       surface_agricole_ha, taux_agricole_pct
FROM analysis.statistiques_agricoles_savoie_actuelles
ORDER BY surface_agricole_ha DESC NULLS LAST
LIMIT 10;

COMMIT;
