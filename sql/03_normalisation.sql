-- Harmonisation des données et préparation des référentiels
-- Reconstitution de la méthode ; DDL et noms des tables confirmés par le dump.
-- Les SELECT servent à vérifier / prévisualiser. Ils ne remplacent ni ne mettent
-- à jour les tables de production.
BEGIN READ ONLY;
SET LOCAL search_path = public, pg_catalog;

-- Contrôler le référentiel réellement produit.
SELECT code_insee_du_departement, COUNT(*) AS communes
FROM referentiel.commune_ara
GROUP BY code_insee_du_departement
ORDER BY code_insee_du_departement;

-- Règle de sélection régionale proposée pour reproduction : code région INSEE 84.
-- Comparer le résultat candidat à la table existante avant tout chargement.
WITH candidat AS (
    SELECT code_insee
    FROM raw.commune_2026
    WHERE code_insee_de_la_region = '84'
      AND code_insee IS NOT NULL
      AND geom IS NOT NULL AND NOT ST_IsEmpty(geom) AND ST_IsValid(geom)
)
SELECT 'candidat_non_reference' AS anomalie, code_insee
FROM (SELECT code_insee FROM candidat
      EXCEPT SELECT code_insee FROM referentiel.commune_ara) AS d
UNION ALL
SELECT 'reference_non_candidate', code_insee
FROM (SELECT code_insee FROM referentiel.commune_ara
      EXCEPT SELECT code_insee FROM candidat) AS d
ORDER BY anomalie, code_insee;

-- La vue départementale existante (filtre code INSEE commençant par 73).
SELECT COUNT(*) AS nombre_communes_savoie
FROM referentiel.commune_savoie;

-- Prévisualiser les candidats de réparation ; ne jamais écrire dans raw.
-- ST_MakeValid peut restituer plusieurs types et doit être évalué après extraction.
-- Les réparations sont candidates et nécessitent une validation humaine.
WITH invalides AS (
    SELECT id, id_parcel, surf_parc, geom AS geom_source,
           ST_IsValidReason(geom) AS raison
    FROM raw.rpg_2025
    WHERE geom IS NOT NULL AND NOT ST_IsValid(geom)
), candidats AS MATERIALIZED (
    SELECT *, ST_Multi(ST_CollectionExtract(ST_MakeValid(geom_source), 3))
                 AS geom_candidate
    FROM invalides
)
SELECT id, id_parcel, raison,
       ST_GeometryType(geom_candidate) AS type_candidate,
       ST_IsEmpty(geom_candidate) AS vide,
       ST_IsValid(geom_candidate) AS valide,
       ST_Area(geom_candidate) AS aire_candidate_m2
FROM candidats ORDER BY id;

-- Consulter les réparations effectivement stockées dans la table dédiée.
SELECT id, id_parcel, raison, date_reparation,
       ST_GeometryType(geom_corrigee) AS type_corrige,
       ST_IsEmpty(geom_corrigee) AS geom_corrigee_vide,
       ST_IsValid(geom_corrigee) AS geom_corrigee_valide
FROM administration.reparations_rpg_2025 ORDER BY id;

-- Projection des données métier à partir des parcelles sources valides.
-- Valeurs d'origine conservées ; les unités calculées proviennent du SCR 2154.
-- Le libellé de statut est illustratif (la valeur réelle est contrôlée ci-dessous).
SELECT id, id_parcel, geom, surf_parc,
       ST_Area(geom) AS surface_m2,
       ST_Area(geom) / 10000.0 AS surface_ha,
       cat_cult_p, code_cultu, code_group,
       'valide_source'::text AS statut_qc_propose
FROM raw.rpg_2025
WHERE geom IS NOT NULL AND NOT ST_IsEmpty(geom)
  AND ST_IsValid(geom) AND ST_SRID(geom) = 2154
LIMIT 20;

-- Contrôle réel de la table métier produite et des statuts effectivement enregistrés.
SELECT statut_qc, COUNT(*) AS nombre,
       COUNT(*) FILTER (WHERE NOT ST_IsValid(geom)) AS geometries_invalides,
       COUNT(*) FILTER (WHERE ST_IsEmpty(geom)) AS geometries_vides,
       COUNT(*) FILTER (WHERE surface_m2 IS NULL OR surface_m2 <= 0) AS aires_non_positives,
       COUNT(*) FILTER (WHERE surface_m2 IS NOT NULL AND
           ABS(surface_m2 - ST_Area(geom)) > 0.0001) AS ecarts_surface_m2
FROM agriculture.parcelles_2025
GROUP BY statut_qc
ORDER BY statut_qc;

-- Contrôler que les enregistrements métiers viennent de la source valide :
-- tester par identifiant technique (la clé primaire id), sans supprimer de lignes.
SELECT COUNT(*) AS lignes_metier_non_rattachees_a_source_valide
FROM agriculture.parcelles_2025 p
LEFT JOIN raw.rpg_2025 r ON r.id = p.id
WHERE r.id IS NULL OR r.geom IS NULL OR ST_IsEmpty(r.geom)
   OR NOT ST_IsValid(r.geom);

COMMIT;
