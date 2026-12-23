USE BI06_DW;
GO

-- R1 : Evolution mensuelle par site
SELECT
    d.annee,
    d.mois,
    d.nom_mois,
    s.nom_site,
    SUM(f.nb_releves) AS nb_releves,
    CAST(SUM(CAST(f.charge_cpu_moy_pct AS FLOAT) * f.nb_releves) / NULLIF(SUM(f.nb_releves), 0) AS DECIMAL(5,2)) AS charge_cpu_moy_pct,
    CAST(SUM(CAST(f.temperature_moy_c AS FLOAT) * f.nb_releves) / NULLIF(SUM(f.nb_releves), 0) AS DECIMAL(5,2)) AS temperature_moy_c,
    CAST(SUM(CAST(f.consommation_totale_w AS DECIMAL(18,2))) / NULLIF(SUM(f.nb_releves), 0) AS DECIMAL(8,2)) AS conso_moy_w,
    CAST(SUM(CAST(f.consommation_totale_w AS DECIMAL(18,2))) * 4.0 / 1000.0 AS DECIMAL(14,2)) AS energie_it_kwh
FROM dbo.FAIT_RELEVE_JOUR f
INNER JOIN dbo.DIM_DATE  d ON d.date_sk  = f.date_sk
INNER JOIN dbo.DIM_SALLE s ON s.salle_sk = f.salle_sk
GROUP BY d.annee, d.mois, d.nom_mois, s.nom_site
ORDER BY d.annee, d.mois, s.nom_site;
-- R2 : Etat des controles de refroidissement par salle et trimestre
SELECT
    d.annee,
    d.trimestre,
    s.nom_site,
    s.code_salle,
    s.type_refroidissement,
    SUM(cf.nb_controles) AS nb_controles,
    CAST(AVG(CAST(cf.temperature_ambiante_c AS FLOAT)) AS DECIMAL(5,2)) AS temp_amb_moy_c,
    CAST(MAX(cf.temperature_ambiante_c) AS DECIMAL(5,2)) AS temp_amb_max_c,
    CAST(AVG(CAST(cf.humidite_pct AS FLOAT)) AS DECIMAL(5,2)) AS humidite_moy_pct,
    CAST(SUM(cf.energie_froid_kwh) AS DECIMAL(10,2)) AS energie_froid_totale_kwh,
    CAST(AVG(CAST(cf.energie_froid_kwh AS FLOAT)) AS DECIMAL(8,2)) AS energie_froid_moy_kwh
FROM dbo.FAIT_CONTROLE_FROID cf
INNER JOIN dbo.DIM_DATE  d ON d.date_sk  = cf.date_sk
INNER JOIN dbo.DIM_SALLE s ON s.salle_sk = cf.salle_sk
GROUP BY d.annee, d.trimestre, s.nom_site, s.code_salle, s.type_refroidissement
ORDER BY s.code_salle, d.annee, d.trimestre;

-- R3 : Correlation temperature serveur / ambiante (drill-across journalier)
WITH rel_jour_salle AS (
    SELECT
        f.date_sk,
        f.salle_sk,
        SUM(CAST(f.temperature_moy_c AS FLOAT) * f.nb_releves) / NULLIF(SUM(f.nb_releves), 0) AS temp_srv_c
    FROM dbo.FAIT_RELEVE_JOUR f
    GROUP BY f.date_sk, f.salle_sk
),
froid_jour_salle AS (
    SELECT
        cf.date_sk,
        cf.salle_sk,
        AVG(CAST(cf.temperature_ambiante_c AS FLOAT)) AS temp_amb_c
    FROM dbo.FAIT_CONTROLE_FROID cf
    GROUP BY cf.date_sk, cf.salle_sk
),
croisement AS (
    SELECT
        s.code_salle,
        s.type_refroidissement,
        r.date_sk,
        r.temp_srv_c,
        c.temp_amb_c,
        r.temp_srv_c - c.temp_amb_c AS ecart_c
    FROM rel_jour_salle r
    INNER JOIN froid_jour_salle c
        ON c.date_sk = r.date_sk AND c.salle_sk = r.salle_sk
    INNER JOIN dbo.DIM_SALLE s
        ON s.salle_sk = r.salle_sk
),
stats AS (
    SELECT
        *,
        AVG(temp_srv_c) OVER (PARTITION BY code_salle) AS moy_srv,
        AVG(temp_amb_c) OVER (PARTITION BY code_salle) AS moy_amb
    FROM croisement
)
SELECT
    code_salle,
    type_refroidissement,
    COUNT(*) AS nb_jours_croises,
    CAST(AVG(temp_srv_c) AS DECIMAL(5,2)) AS temp_srv_moy_c,
    CAST(AVG(temp_amb_c) AS DECIMAL(5,2)) AS temp_amb_moy_c,
    CAST(AVG(ecart_c) AS DECIMAL(5,2)) AS ecart_moy_c,
    CAST(
        SUM((temp_srv_c - moy_srv) * (temp_amb_c - moy_amb)) /
        NULLIF(SQRT(SUM(SQUARE(temp_srv_c - moy_srv)) * SUM(SQUARE(temp_amb_c - moy_amb))), 0)
        AS DECIMAL(6,4)
    ) AS corr_pearson_r
FROM stats
GROUP BY code_salle, type_refroidissement
ORDER BY corr_pearson_r DESC;

-- R4 : Top 5 salles les plus chaudes et Top 5 sous-utilisees
WITH agg_salle AS (
    SELECT
        s.code_salle,
        s.nom_site,
        s.type_refroidissement,
        s.surface_m2,
        COUNT(DISTINCT f.serveur_sk) AS nb_serveurs,
        SUM(CAST(f.charge_cpu_moy_pct AS FLOAT) * f.nb_releves) / NULLIF(SUM(f.nb_releves), 0) AS cpu_moy_pct,
        SUM(CAST(f.temperature_moy_c AS FLOAT) * f.nb_releves) / NULLIF(SUM(f.nb_releves), 0) AS temp_moy_c,
        MAX(f.temperature_max_c) AS temp_max_c,
        SUM(CAST(f.consommation_totale_w AS DECIMAL(18,2))) * 4.0 / 1000.0 AS energie_it_kwh
    FROM dbo.FAIT_RELEVE_JOUR f
    INNER JOIN dbo.DIM_SALLE s ON s.salle_sk = f.salle_sk
    GROUP BY s.code_salle, s.nom_site, s.type_refroidissement, s.surface_m2
),
classement AS (
    SELECT
        *,
        RANK() OVER (ORDER BY temp_moy_c DESC) AS rang_chaud,
        RANK() OVER (ORDER BY cpu_moy_pct ASC) AS rang_sous_utilisee
    FROM agg_salle
)
SELECT
    code_salle,
    nom_site,
    type_refroidissement,
    nb_serveurs,
    CAST(cpu_moy_pct AS DECIMAL(5,2)) AS cpu_moy_pct,
    CAST(temp_moy_c AS DECIMAL(5,2)) AS temp_moy_c,
    CAST(temp_max_c AS DECIMAL(5,2)) AS temp_max_c,
    CAST(energie_it_kwh AS DECIMAL(12,2)) AS energie_it_kwh,
    CAST(energie_it_kwh / NULLIF(surface_m2, 0) AS DECIMAL(10,2)) AS kwh_par_m2,
    CASE
        WHEN rang_chaud <= 5 AND rang_sous_utilisee <= 5 THEN 'Critique & Sous-utilisée'
        WHEN rang_chaud <= 5 THEN 'Top 5 plus chaude'
        ELSE 'Top 5 sous-utilisée'
    END AS profil
FROM classement
WHERE rang_chaud <= 5 OR rang_sous_utilisee <= 5
ORDER BY temp_moy_c DESC;

-- R5 : Comparaison par site et type de refroidissement (avec sous-perimetre controle)
WITH it_salle AS (
    SELECT
        f.salle_sk,
        COUNT(DISTINCT f.serveur_sk) AS nb_serveurs,
        SUM(f.nb_releves) AS nb_releves,
        SUM(CAST(f.charge_cpu_moy_pct AS FLOAT) * f.nb_releves) AS sum_cpu_p,
        SUM(CAST(f.temperature_moy_c AS FLOAT) * f.nb_releves) AS sum_temp_p,
        SUM(CAST(f.consommation_totale_w AS DECIMAL(18,2))) * 4.0 / 1000.0 AS energie_it_kwh
    FROM dbo.FAIT_RELEVE_JOUR f
    GROUP BY f.salle_sk
),
froid_salle AS (
    SELECT
        cf.salle_sk,
        SUM(cf.nb_controles) AS nb_controles,
        SUM(cf.energie_froid_kwh) AS energie_froid_kwh
    FROM dbo.FAIT_CONTROLE_FROID cf
    GROUP BY cf.salle_sk
)
SELECT
    s.nom_site,
    s.type_refroidissement,
    COUNT(s.salle_sk) AS nb_salles_total,
    SUM(CASE WHEN cf.nb_controles > 0 THEN 1 ELSE 0 END) AS nb_salles_controlees,
    CAST(SUM(s.surface_m2) AS DECIMAL(10,2)) AS surface_totale_m2,
    SUM(it.nb_serveurs) AS nb_serveurs,
    CAST(SUM(it.sum_cpu_p) / NULLIF(SUM(it.nb_releves), 0) AS DECIMAL(5,2)) AS cpu_moy_pct,
    CAST(SUM(it.sum_temp_p) / NULLIF(SUM(it.nb_releves), 0) AS DECIMAL(5,2)) AS temp_srv_moy_c,
    CAST(SUM(it.energie_it_kwh) AS DECIMAL(14,2)) AS energie_it_totale_kwh,
    CAST(SUM(it.energie_it_kwh) / NULLIF(SUM(s.surface_m2), 0) AS DECIMAL(10,2)) AS kwh_par_m2,
    CAST(SUM(CASE WHEN cf.nb_controles > 0 THEN it.energie_it_kwh END) AS DECIMAL(14,2)) AS energie_it_salles_ctrl_kwh,
    COALESCE(SUM(cf.nb_controles), 0) AS nb_controles_froid,
    CAST(SUM(cf.energie_froid_kwh) AS DECIMAL(10,2)) AS energie_froid_kwh
FROM dbo.DIM_SALLE s
INNER JOIN it_salle it ON it.salle_sk = s.salle_sk
LEFT JOIN froid_salle cf ON cf.salle_sk = s.salle_sk
GROUP BY s.nom_site, s.type_refroidissement
ORDER BY s.nom_site, kwh_par_m2 DESC;