USE BI06_ODS;
GO

-- Apercu et controle de vw_FAIT_RELEVE_JOUR_ODS
-- Attendu : nb_lignes = 126774 | total_releves = 760644
SELECT TOP (10) *
FROM dbo.vw_FAIT_RELEVE_JOUR_ODS
ORDER BY date_sk, id_serveur;

SELECT COUNT(*) AS nb_lignes_vue, SUM(nb_releves) AS total_releves
FROM dbo.vw_FAIT_RELEVE_JOUR_ODS;

-- Apercu et controle de vw_FAIT_CONTROLE_FROID_ODS
-- Attendu : nb_lignes = 95
SELECT TOP (10) *
FROM dbo.vw_FAIT_CONTROLE_FROID_ODS
ORDER BY date_sk, ref_controle;

SELECT COUNT(*) AS nb_lignes_vue
FROM dbo.vw_FAIT_CONTROLE_FROID_ODS;
