# Observatoire agricole de la Savoie — RPG 2025

Projet personnel de démonstration en géomatique : conception et administration d'une base de données spatiales PostgreSQL/PostGIS, contrôle qualité, analyse spatiale et diffusion des résultats dans une interface web interactive.

**[Consulter le démonstrateur](https://yicxing98.github.io/agriculture-savoie/)**

**[Consulter le dossier technique SQL](sql/README_SQL.md)** — export réel du schéma PostgreSQL, contrôles qualité, normalisation, analyse spatiale, métadonnées, audit des droits et archivage. Les scripts reconstitués sont identifiés comme tels. [Voir les fichiers SQL](sql/).

## Données et méthode

Les statistiques couvrent 273 communes de Savoie, à partir du RPG 2025 (IGN / ASP) et d'ADMIN EXPRESS COG CARTO PE 2026 (IGN). Intersection spatiale et calcul des surfaces dans le système Lambert-93. Le nombre de parcelles est un comptage par commune, non dédoublonné à l'échelle départementale.

Les données sont issues des exports de la base de travail et non d'une connexion directe à PostgreSQL. Voir [la documentation des données](README.txt) pour les sources, le dictionnaire, les limites et les formats disponibles.

## Structure et utilisation

- `index.html`, `app.js`, `map-data.js` : interface cartographique statique.
- `statistiques_agricoles_savoie_2025.gpkg` : résultat géographique, EPSG:2154.
- `statistiques_agricoles_savoie_2025.geojson` : résultat géographique, EPSG:4326.
- `statistiques_agricoles_savoie_2025.csv` : résultat attributaire.

Le démonstrateur fonctionne dans un navigateur moderne, sans installation d'un serveur de base de données ni connexion aux fichiers de travail locaux.

## Sources et réutilisation

Données sources sous Licence Ouverte 2.0 : IGN / ASP — RPG 2025 ; IGN — ADMIN EXPRESS COG CARTO PE 2026. Démonstrateur personnel non officiel.
