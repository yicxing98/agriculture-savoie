-- Archivage et vérification de l'intégrité des versions.
-- La table v1, sa clé primaire et son index spatial figurent dans le dump.
-- Aucun archivage ni modification supplémentaire n'est effectué ici.
BEGIN READ ONLY;
SET LOCAL search_path = public, pg_catalog;

SELECT table_source, table_archive, millesime, date_archivage,
       nombre_lignes, commentaire
FROM administration.journal_archivage
ORDER BY date_archivage DESC, id;

SELECT 'actuelle' AS version, COUNT(*) AS lignes
FROM analysis.statistiques_agricoles_savoie_2025
UNION ALL
SELECT 'archive_v1', COUNT(*) FROM archives.statistiques_agricoles_savoie_2025_v1;

-- Comparer les tables : une différence n'est pas à effacer ; elle doit
-- être examinée en fonction de la date et de la politique de versionnement.
SELECT COALESCE(a.code_insee, v.code_insee) AS code_insee,
       CASE WHEN a.code_insee IS NULL THEN 'archive_seule'
            WHEN v.code_insee IS NULL THEN 'actuelle_seule'
            ELSE 'valeurs_ou_geometrie_differentes' END AS ecart
FROM analysis.statistiques_agricoles_savoie_2025 a
FULL JOIN archives.statistiques_agricoles_savoie_2025_v1 v USING (code_insee)
WHERE a.code_insee IS NULL OR v.code_insee IS NULL
   OR a.nom_officiel IS DISTINCT FROM v.nom_officiel
   OR a.surface_commune_ha IS DISTINCT FROM v.surface_commune_ha
   OR a.nombre_parcelles IS DISTINCT FROM v.nombre_parcelles
   OR a.surface_agricole_ha IS DISTINCT FROM v.surface_agricole_ha
   OR a.taux_agricole_pct IS DISTINCT FROM v.taux_agricole_pct
   OR ST_AsEWKB(a.geom) IS DISTINCT FROM ST_AsEWKB(v.geom)
ORDER BY code_insee;

-- Documenter la vue stable, couche publiée côté SIG / export.
SELECT pg_get_viewdef('analysis.statistiques_agricoles_savoie_actuelles'::regclass, true)
       AS definition_vue_stable;

COMMIT;

-- Exemple de création d'une future version, NON exécuté.
-- Vérifier qu'une version v2 est requise et que le millésime est exact ;
-- ne jamais écraser une version existante. Transaction atomique :
-- BEGIN;
-- CREATE TABLE archives.statistiques_agricoles_savoie_2025_v2
--     (LIKE analysis.statistiques_agricoles_savoie_2025 INCLUDING ALL);
-- INSERT INTO archives.statistiques_agricoles_savoie_2025_v2
--     SELECT * FROM analysis.statistiques_agricoles_savoie_2025;
-- INSERT INTO administration.journal_archivage
--     (table_source, table_archive, millesime, nombre_lignes, commentaire)
-- SELECT 'analysis.statistiques_agricoles_savoie_2025',
--        'archives.statistiques_agricoles_savoie_2025_v2', 2025,
--        COUNT(*), 'Instantané v2 validé'
-- FROM archives.statistiques_agricoles_savoie_2025_v2;
-- COMMIT;
