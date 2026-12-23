USE BI06_ODS;
GO

SELECT id_log, nom_package, nom_tache, date_debut,
       nb_lues, nb_inserees, nb_rejetees, statut, message
FROM dbo.etl_log
WHERE nom_package = '03_Load_DW.dtsx'
ORDER BY id_log DESC;
