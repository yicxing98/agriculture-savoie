STATISTIQUES AGRICOLES COMMUNALES DE LA SAVOIE - 2025
1. Présentation du jeu de données
Ce jeu de données présente les surfaces agricoles déclarées au Registre parcellaire graphique (RPG) et leur proportion dans la superficie de chaque commune du département de la Savoie.
Il a été réalisé dans le cadre d'un projet personnel de conception et d'administration d'une base de données géographiques agricoles sous PostgreSQL/PostGIS et QGIS.
2. Sources des données
• IGN / ASP - Registre parcellaire graphique (RPG), millésime 2025.

• IGN - ADMIN EXPRESS COG CARTO PE, millésime 2026.

Sources officielles :
https://www.data.gouv.fr/datasets/rpg
https://geoservices.ign.fr/adminexpress
3. Caractéristiques techniques
• Emprise géographique : département de la Savoie (73).

• Nombre d'entités : 273 communes.

• Système de coordonnées du GeoPackage : RGF93 / Lambert-93 (EPSG:2154).

• Système de coordonnées du GeoJSON : WGS 84 (EPSG:4326).

• Date de production : 17 décembre 2026.

4. Fichiers disponibles
• statistiques_agricoles_savoie_2025.gpkg : données géographiques au format GeoPackage.

• statistiques_agricoles_savoie_2025.geojson : données destinées aux applications cartographiques web.

• statistiques_agricoles_savoie_2025.csv : données attributaires sans géométrie.

5. Dictionnaire des données
• code_insee : code INSEE de la commune.

• nom_officiel : nom officiel de la commune.

• surface_commune_ha : superficie communale calculée, en hectares.

• nombre_parcelles : nombre de parcelles RPG intersectant la commune avec une surface d'intersection positive.

• surface_agricole_ha : somme des surfaces RPG intersectant la commune, en hectares.

• taux_agricole_pct : proportion de la surface RPG calculée dans la superficie communale, exprimée en pourcentage.

6. Méthodologie
Les données sources ont été intégrées dans une base de données spatiale PostgreSQL/PostGIS, soumises à des contrôles qualité, puis structurées en différentes couches de données.
Les surfaces agricoles communales ont été calculées par intersection spatiale entre les parcelles du RPG et les limites communales, afin de prendre en compte les parcelles situées à cheval sur plusieurs communes.
7. Limites d'utilisation
Le RPG couvre les surfaces agricoles déclarées dans le cadre de la Politique agricole commune (PAC). Les résultats ne représentent donc pas nécessairement la totalité des surfaces agricoles.
Les résultats sont calculés à partir du RPG 2025 et des limites administratives de 2026.
Les contrôles topologiques complémentaires et la validation définitive des géométries réparées restent à approfondir.
8. Licence et réutilisation
Données sources diffusées sous Licence Ouverte / Open Licence 2.0.
Toute réutilisation doit mentionner les sources et les millésimes des données.
9. Contexte de production
Projet personnel de démonstration portant sur la gestion, l'administration, le contrôle qualité, la traçabilité et la valorisation des données géographiques agricoles.

Note de diffusion (18 décembre 2026)
Le GeoJSON transmis initialement était en Lambert-93 (EPSG:2154). Cette version de diffusion a été reprojetée en WGS 84 (EPSG:4326, RFC 7946). Les attributs restent inchangés. Le GeoPackage reste en Lambert-93. Les statistiques sont reprises de la table exportée, sans recalcul des intersections. Dix géométries invalides du RPG ont été mises à part en attente de validation des corrections. Les nombres de parcelles par commune ne constituent pas un décompte unique à l’échelle départementale.
