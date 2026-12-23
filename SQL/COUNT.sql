USE BI06_ODS;
GO

SELECT 'stg_SITE'                       AS table_ods, COUNT(*) AS nb_lignes FROM dbo.stg_SITE
UNION ALL
SELECT 'stg_SALLE',                                   COUNT(*)              FROM dbo.stg_SALLE
UNION ALL
SELECT 'stg_BAIE',                                    COUNT(*)              FROM dbo.stg_BAIE
UNION ALL
SELECT 'stg_SERVEUR',                                 COUNT(*)              FROM dbo.stg_SERVEUR
UNION ALL
SELECT 'stg_RELEVE',                                  COUNT(*)              FROM dbo.stg_RELEVE
UNION ALL
SELECT 'stg_controles_refroidissement_raw',           COUNT(*)              FROM dbo.stg_controles_refroidissement_raw;
