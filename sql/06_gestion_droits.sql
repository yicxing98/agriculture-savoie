-- Audit des droits et illustration du principe du moindre privilège.
-- ATTENTION : le dump a été produit avec --no-owner --no-privileges.
-- Il ne prouve donc pas les rôles et privilèges réellement configurés.
-- Les requêtes suivantes lisent les droits présents sur le serveur, sans les modifier.
BEGIN READ ONLY;

-- Privilèges déclarés visibles par le rôle connecté. La vue ne représente
-- pas forcément tous les privilèges effectifs ou hérités.
SELECT table_schema, table_name, grantee, privilege_type, is_grantable
FROM information_schema.table_privileges
WHERE table_schema IN ('raw','referentiel','agriculture','analysis',
                       'administration','archives')
ORDER BY table_schema, table_name, grantee, privilege_type;

-- Rôles associés à ces objets par les droits explicitement recensés,
-- et privilèges effectifs sur la vue de diffusion.
WITH roles_projet AS (
    SELECT DISTINCT grantee
    FROM information_schema.table_privileges
    WHERE table_schema IN ('raw','referentiel','agriculture','analysis',
                           'administration','archives')
)
SELECT r.rolname,
       has_schema_privilege(r.oid, 'analysis', 'USAGE') AS usage_analysis,
       has_table_privilege(r.oid,
           'analysis.statistiques_agricoles_savoie_actuelles', 'SELECT') AS lecture_diffusion,
       has_table_privilege(r.oid,
           'analysis.statistiques_agricoles_savoie_2025', 'UPDATE') AS modification_resultats
FROM pg_catalog.pg_roles r
JOIN roles_projet p ON p.grantee::text = r.rolname::text
ORDER BY r.rolname;

COMMIT;

-- Exemple pédagogique uniquement, NON exécuté et NON attesté par le dump :
-- créer un rôle de groupe de lecture (pas de compte de connexion, pas de mot de passe).
-- À adapter après vérification de l'existant et des droits de PUBLIC / hérités.
-- BEGIN;
-- CREATE ROLE demo_lecture NOLOGIN;
-- GRANT USAGE ON SCHEMA analysis TO demo_lecture;
-- GRANT SELECT ON analysis.statistiques_agricoles_savoie_actuelles TO demo_lecture;
-- COMMIT;
--
-- Ne pas diffuser les sorties d'audit contenant des noms de comptes personnels.
