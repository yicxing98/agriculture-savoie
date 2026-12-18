# Projet Agriculture ARA — dossier SQL
## Administration d'une base de données géographiques agricoles

Démonstrateur personnel : [Observatoire agricole de la Savoie — RPG 2025](https://yicxing98.github.io/agriculture-savoie/).

### Périmètre et statut des preuves

Le fichier `01_structure_database.sql` est une extraction **réelle du schéma PostgreSQL**, produite par `pg_dump --schema-only --no-owner --no-privileges` le 18 décembre 2026. Il est conservé sans modification. PostgreSQL 19.0 / PostGIS est identifié par l'environnement original. Le dump atteste les objets et contraintes, mais pas leur contenu ni les DDL/DML historiques ayant produit les tables. Les scripts 02 à 07 sont une **reconstitution et des requêtes d'audit** rédigées après la réalisation du projet, et non un historique exact des requêtes exécutées. Toutes les commandes actives de ces six scripts utilisent une transaction en lecture seule ; les exemples d'écriture éventuels sont commentés. Aucun script reconstitué n'a été exécuté sur la base de travail lors de la préparation de ce dossier. Vérifier leurs résultats dans l'environnement PostgreSQL/PostGIS avant réutilisation.

### Architecture attestée par le dump

| Schéma | Rôle | Objets |
|---|---|---|
| `raw` | Conservation des sources | `commune`, `commune_2026`, `rpg_2025` |
| `referentiel` | Référentiels de travail | `commune_ara`, vue `commune_savoie` |
| `agriculture` | Données métier | `"RPG_Parcelles"`, `parcelles_2025` |
| `analysis` | Résultats / diffusion | `statistiques_agricoles_savoie_2025`, vue `statistiques_agricoles_savoie_actuelles` |
| `administration` | Qualité et gouvernance | `controle_qualite`, `journal_qualite`, `journal_archivage`, `metadonnees`, `reparations_rpg_2025`, vue `dictionnaire_donnees` |
| `archives` | Historisation | `statistiques_agricoles_savoie_2025_v1` |

6 schémas métier, 13 tables, 3 vues, 12 clés primaires et 9 index explicitement créés (8 GiST et 1 B-tree), hors index implicites des contraintes. Les tables importées en double sont conservées dans le dump : leur présence ne signifie pas qu'elles ont vocation à être utilisées simultanément.

### Répertoire des scripts

| Fichier | Statut / fonction |
|---|---|
| 01_structure_database.sql | Export réel : DDL, commentaires, vues, séquences, contraintes et index spatiaux |
| 02_controle_qualite.sql | Reconstitution des contrôles observés et consultation des journaux |
| 03_normalisation.sql | Contrôle du référentiel ; prévisualisation des réparations et de l'harmonisation |
| 04_analyse_spatiale.sql | Recalcul proposé avec comparaison à la table de résultat ; contrôle des agrégats |
| 05_metadonnees.sql | Consultation et audit du catalogue / dictionnaire |
| 06_gestion_droits.sql | Audit des privilèges ; exemple commenté de rôle en lecture seule (non attesté) |
| 07_archivage.sql | Consultation du journal et comparaison avec l'instantané v1 |

### Résultats observés pendant le projet

- Table communale source : 34 746 entités ; 0 géométrie nulle, vide ou invalide ; 0 code INSEE NULL et aucun code dupliqué lors du contrôle.
- RPG 2025 intégré : 1 330 906 parcelles ; 10 géométries invalides ; 1 150 valeurs `surf_parc = 0` ; aucun identifiant ou code de culture SQL NULL lors du contrôle. Ces valeurs sont issues du journal et des captures du projet ; le schéma seul ne permet pas de les recalculer.
- Les géométries non validées restent exclues de la couche d'analyse ; une table de réparations candidates distincte permet leur examen.
- Export communal final : 273 entités ; 193 593,66 ha de surfaces RPG calculées ; 625 784,29 ha de surfaces communales ; 30,94 % ; 60 305 comptages commune-parcelle (non uniques à l'échelle départementale). Chiffres recalculés à partir du CSV exporté.

### Utilisation et sauvegarde

Les fichiers 02–07 peuvent être ouverts dans le Query Tool de pgAdmin sur la **base de travail existante**, section par section, en gardant les noms qualifiés de schéma. Les contrôles de validité sur plus d'un million d'entités et le recalcul de toutes les intersections peuvent prendre du temps. En cas d'erreur dans une transaction, exécuter `ROLLBACK;` avant de reprendre.

Le fichier 01 n'est **pas à exécuter sur la base existante** : c'est un dump psql (il contient les méta-commandes \restrict / \unrestrict). Le restaurer uniquement dans une base de test vide équipée d'un PostgreSQL compatible et de PostGIS ; restaurer la structure seule ne charge aucune donnée. Pour reproduire le projet intégral, il faut réimporter les données sources et rejouer les traitements, après validation des règles de préparation. Le dump structurel ne contient ni données, ni ACL, ni mots de passe.

Exemples de commandes d'administration (définir `PGUSER` avec son nom de rôle PostgreSQL ; aucun secret dans le dépôt) :

```bash
export PGUSER="nom_du_role_postgresql"
pg_dump -h localhost -p 5432 -U "$PGUSER" -d agriculture_ara -Fc -f agriculture_ara.dump
pg_restore --list agriculture_ara.dump
# Restaurer uniquement vers une base de test nouvellement créée, jamais la base de production :
createdb -h localhost -p 5432 -U "$PGUSER" agriculture_ara_test
pg_restore -h localhost -p 5432 -U "$PGUSER" -d agriculture_ara_test --exit-on-error agriculture_ara.dump
```

Le contrôle de restauration se fait sur une base distincte (objets, comptes de lignes, échantillons, géométries) ; la seule présence du fichier de sauvegarde ou son inventaire ne démontre pas une restauration réussie. Ne pas publier les sauvegardes ni les données brutes volumineuses.

### Sources et limites

IGN / ASP, RPG 2025 ; IGN, ADMIN EXPRESS COG CARTO PE 2026. Données sources sous Licence Ouverte 2.0. Les surfaces sont calculées par intersection en Lambert-93 (EPSG:2154). Le GeoJSON diffusé est reprojeté en WGS84. Le RPG n'est pas un inventaire exhaustif de l'agriculture ; les millésimes des sources diffèrent, les éventuels recouvrements entre parcelles ne sont pas dédupliqués par union géométrique, et la validation définitive des réparations reste à approfondir. La diffusion web repose sur des fichiers exportés, pas sur une connexion PostgreSQL en temps réel.
