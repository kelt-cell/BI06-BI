USE BI06_ODS;
GO

SELECT type_anomalie, ref_controle_brut, code_salle_brut, motif_rejet
FROM dbo.etl_quarantaine_controles
ORDER BY id_rejet;

SELECT id_log, nom_tache, nb_lues, nb_inserees, nb_corrigees, nb_rejetees, statut, message
FROM dbo.etl_log
ORDER BY id_log;
SELECT COUNT(*) AS nb_ods_valides FROM dbo.ods_controles_refroidissement;