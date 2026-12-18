-- Catalogue, dictionnaire et traçabilité.
-- Tables et vue vérifiées dans le dump ; requêtes d'audit en lecture seule.
BEGIN READ ONLY;

SELECT nom_table, titre, description, producteur, source, url_source,
       millesime, emprise, srid, licence_source, frequence_mise_a_jour,
       limites_utilisation, date_catalogage
FROM administration.metadonnees
ORDER BY nom_table;

-- Repérer les lacunes de catalogage (contrôle proposé).
SELECT nom_table, titre
FROM administration.metadonnees
WHERE NULLIF(BTRIM(titre), '') IS NULL
   OR NULLIF(BTRIM(producteur), '') IS NULL
   OR NULLIF(BTRIM(millesime), '') IS NULL
   OR NULLIF(BTRIM(licence_source), '') IS NULL
   OR NULLIF(BTRIM(limites_utilisation), '') IS NULL
   OR srid IS NULL
ORDER BY nom_table;

-- Tables analytiques et métier particulièrement importantes à documenter.
SELECT schema_name, nom_table, "position", nom_champ, type_donnee,
       nullable, description
FROM administration.dictionnaire_donnees
WHERE schema_name IN ('referentiel', 'agriculture', 'analysis')
ORDER BY schema_name, nom_table, "position";

-- Dictionnaire dynamique : compter les champs décrits.
SELECT schema_name, nom_table, COUNT(*) AS champs,
       COUNT(*) FILTER (WHERE description IS NOT NULL
                                  AND BTRIM(description) <> '') AS champs_documentes
FROM administration.dictionnaire_donnees
GROUP BY schema_name, nom_table ORDER BY schema_name, nom_table;

-- Exemple de test de traçabilité des commentaires, déjà présents dans le dump.
SELECT col_description(
           'analysis.statistiques_agricoles_savoie_2025'::regclass,
           a.attnum
       ) AS commentaire_surface_rpg
FROM pg_catalog.pg_attribute a
WHERE a.attrelid = 'analysis.statistiques_agricoles_savoie_2025'::regclass
  AND a.attname = 'surface_agricole_ha' AND NOT a.attisdropped;

COMMIT;
