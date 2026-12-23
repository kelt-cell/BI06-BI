/* =====================================================================
   Projet  : BI06 - Data Warehouse Data Center
   Script  : 03b_create_views_ods.sql
   Objet   : Vues ODS de preparation des tables de faits de BI06_DW
   Base    : BI06_ODS
   ===================================================================== */

USE BI06_ODS;
GO

-- 1. Vue de preparation pour FAIT_RELEVE_JOUR
--    Agregation journaliere des releves horaires (grain : 1 jour x 1 serveur)
CREATE OR ALTER VIEW dbo.vw_FAIT_RELEVE_JOUR_ODS
AS
SELECT
    CAST(YEAR(horodatage) * 10000 + MONTH(horodatage) * 100 + DAY(horodatage) AS INT) AS date_sk,
    id_serveur,
    CAST(COUNT(*) AS INT)                   AS nb_releves,
    CAST(AVG(charge_cpu_pct) AS DECIMAL(5,2))  AS charge_cpu_moy_pct,
    CAST(MAX(charge_cpu_pct) AS DECIMAL(5,2))  AS charge_cpu_max_pct,
    CAST(MIN(charge_cpu_pct) AS DECIMAL(5,2))  AS charge_cpu_min_pct,
    CAST(AVG(temperature_c)  AS DECIMAL(5,2))  AS temperature_moy_c,
    CAST(MAX(temperature_c)  AS DECIMAL(5,2))  AS temperature_max_c,
    CAST(MIN(temperature_c)  AS DECIMAL(5,2))  AS temperature_min_c,
    CAST(AVG(consommation_w) AS DECIMAL(10,2)) AS consommation_moy_w,
    CAST(MAX(consommation_w) AS DECIMAL(10,2)) AS consommation_max_w,
    CAST(SUM(consommation_w) AS DECIMAL(14,2)) AS consommation_totale_w
FROM dbo.stg_RELEVE
GROUP BY
    CAST(YEAR(horodatage) * 10000 + MONTH(horodatage) * 100 + DAY(horodatage) AS INT),
    id_serveur;
GO

-- 2. Vue de preparation pour FAIT_CONTROLE_FROID
--    Exposition des controles valides avec cle de date intelligente AAAAMMJJ
CREATE OR ALTER VIEW dbo.vw_FAIT_CONTROLE_FROID_ODS
AS
SELECT
    ref_controle,
    CAST(YEAR(date_controle) * 10000 + MONTH(date_controle) * 100 + DAY(date_controle) AS INT) AS date_sk,
    code_salle,
    CAST(LTRIM(RTRIM(technicien)) AS NVARCHAR(50)) AS nom_technicien,
    CAST(temperature_ambiante_c AS DECIMAL(5,2))   AS temperature_ambiante_c,
    CAST(humidite_pct           AS DECIMAL(5,2))   AS humidite_pct,
    CAST(energie_froid_kwh      AS DECIMAL(10,2))  AS energie_froid_kwh,
    statut_controle,
    CAST(1 AS TINYINT)                             AS nb_controles
FROM dbo.ods_controles_refroidissement;
GO