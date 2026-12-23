/* =====================================================================
   PROJET BI 06 - Data Center
   Annexe B / Script 03 : Creation de la base ODS (BI06_ODS)
   Contient :
     - 5 tables stg_* (miroir de BI06_OLTP, sans FK pour TRUNCATE)
     - 1 table stg_controles_refroidissement_raw (CSV brut en NVARCHAR)
     - 1 table ods_controles_refroidissement (CSV nettoye et valide)
     - 2 tables de gouvernance ETL (quarantaine / rejets + logs)
   ===================================================================== */
IF DB_ID('BI06_ODS') IS NULL
    CREATE DATABASE BI06_ODS;
GO
USE BI06_ODS;
GO

DROP TABLE IF EXISTS dbo.etl_log;
DROP TABLE IF EXISTS dbo.etl_quarantaine_controles;
DROP TABLE IF EXISTS dbo.ods_controles_refroidissement;
DROP TABLE IF EXISTS dbo.stg_controles_refroidissement_raw;
DROP TABLE IF EXISTS dbo.stg_RELEVE;
DROP TABLE IF EXISTS dbo.stg_SERVEUR;
DROP TABLE IF EXISTS dbo.stg_BAIE;
DROP TABLE IF EXISTS dbo.stg_SALLE;
DROP TABLE IF EXISTS dbo.stg_SITE;
GO

/* --- 1. Tables de Staging extraites de BI06_OLTP (mappage 1-pour-1) --- */
CREATE TABLE dbo.stg_SITE (
    id_site  INT           NOT NULL,
    nom      NVARCHAR(60)  NOT NULL,
    ville    NVARCHAR(60)  NOT NULL
);

CREATE TABLE dbo.stg_SALLE (
    code_salle            CHAR(7)       NOT NULL,
    nom                   NVARCHAR(80)  NOT NULL,
    id_site               INT           NOT NULL,
    etage                 SMALLINT      NOT NULL,
    surface_m2            DECIMAL(7,2)  NOT NULL,
    type_refroidissement  NVARCHAR(30)  NOT NULL,
    date_mise_service     DATE          NOT NULL
);

CREATE TABLE dbo.stg_BAIE (
    id_baie           INT           NOT NULL,
    code_salle        CHAR(7)       NOT NULL,
    numero_baie       TINYINT       NOT NULL,
    capacite_u        TINYINT       NOT NULL,
    puissance_max_kw  DECIMAL(5,2)  NOT NULL
);

CREATE TABLE dbo.stg_SERVEUR (
    id_serveur            INT           NOT NULL,
    id_baie               INT           NOT NULL,
    hostname              VARCHAR(30)   NOT NULL,
    modele                NVARCHAR(50)  NOT NULL,
    role_serveur          NVARCHAR(30)  NOT NULL,
    nb_coeurs             SMALLINT      NOT NULL,
    puissance_nominale_w  SMALLINT      NOT NULL,
    date_installation     DATE          NOT NULL,
    date_hors_service     DATE          NULL,
    statut                NVARCHAR(20)  NOT NULL
);

CREATE TABLE dbo.stg_RELEVE (
    id_releve       BIGINT        NOT NULL,
    id_serveur      INT           NOT NULL,
    horodatage      DATETIME2(0)  NOT NULL,
    charge_cpu_pct  DECIMAL(5,2)  NOT NULL,
    temperature_c   DECIMAL(5,2)  NOT NULL,
    consommation_w  DECIMAL(8,2)  NOT NULL
);

/* --- 2. Staging brut du CSV externe (tout en NVARCHAR pour ne rien perdre) --- */
CREATE TABLE dbo.stg_controles_refroidissement_raw (
    Ref_Controle            NVARCHAR(50)   NULL,
    Code_Salle              NVARCHAR(50)   NULL,
    Date_Controle           NVARCHAR(50)   NULL,
    Technicien              NVARCHAR(100)  NULL,
    Temperature_Ambiante_C  NVARCHAR(50)   NULL,
    Humidite_Pct            NVARCHAR(50)   NULL,
    Energie_Froid_kWh       NVARCHAR(50)   NULL,
    Statut_Controle         NVARCHAR(50)   NULL
);

/* --- 3. Table ODS propre du CSV (alimentee a l'etape de nettoyage) --- */
CREATE TABLE dbo.ods_controles_refroidissement (
    ref_controle            VARCHAR(15)   NOT NULL,
    code_salle              CHAR(7)       NOT NULL,
    date_controle           DATE          NOT NULL,
    technicien              NVARCHAR(50)  NOT NULL,
    temperature_ambiante_c  DECIMAL(5,2)  NOT NULL,
    humidite_pct            DECIMAL(5,2)  NOT NULL,
    energie_froid_kwh       DECIMAL(8,2)  NOT NULL,
    statut_controle         NVARCHAR(20)  NOT NULL,
    date_chargement         DATETIME2(0)  NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_ods_controle PRIMARY KEY (ref_controle),
    CONSTRAINT CK_ods_energie CHECK (energie_froid_kwh >= 0),
    CONSTRAINT CK_ods_humidite CHECK (humidite_pct BETWEEN 0 AND 100)
);

/* --- 4. Quarantaine / rejets et journalisation ETL --- */
CREATE TABLE dbo.etl_quarantaine_controles (
    id_rejet             INT IDENTITY(1,1) NOT NULL,
    nom_source           VARCHAR(100)      NOT NULL,
    ref_controle_brut    NVARCHAR(50)      NULL,
    code_salle_brut      NVARCHAR(50)      NULL,
    date_controle_brute  NVARCHAR(50)      NULL,
    energie_froid_brute  NVARCHAR(50)      NULL,
    ligne_brute          NVARCHAR(500)     NULL,
    type_anomalie        VARCHAR(40)       NOT NULL,
    motif_rejet          NVARCHAR(250)     NOT NULL,
    date_detection       DATETIME2(0)      NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_etl_quarantaine PRIMARY KEY (id_rejet)
);

CREATE TABLE dbo.etl_log (
    id_log       INT IDENTITY(1,1) NOT NULL,
    nom_package  VARCHAR(80)       NOT NULL,
    nom_tache    VARCHAR(100)      NOT NULL,
    date_debut   DATETIME2(0)      NOT NULL DEFAULT SYSDATETIME(),
    date_fin     DATETIME2(0)      NULL,
    nb_lues      INT               NULL,
    nb_inserees  INT               NULL,
    nb_corrigees INT               NULL,
    nb_rejetees  INT               NULL,
    statut       VARCHAR(20)       NOT NULL,
    message      NVARCHAR(400)     NULL,
    CONSTRAINT PK_etl_log PRIMARY KEY (id_log)
);
GO

PRINT 'BI06_ODS cree avec succes (9 tables).';