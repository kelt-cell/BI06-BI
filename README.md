# BI06 — Pilotage technique et énergétique d’un parc informatique (BI)

Système décisionnel complet dédié au suivi de la charge CPU, des températures, de la consommation électrique IT et du refroidissement d’un parc réparti sur **3 sites** (`DC Alger`, `DC Oran`, `DC Tizi Ouzou`), **60 salles actives** et **720 serveurs**, sur le **1ᵉʳ semestre 2026** (181 jours).

---

## Architecture du projet

```text
BI06_OLTP (SQL Server)  +  controles_refroidissement_externes.csv
                │
                ▼  SSIS (extraction, nettoyage, journalisation)
BI06_ODS  (tables stg_*, ods_*, etl_log, etl_quarantaine_controles)
                │
                ▼  SSIS (chargement du schéma en étoile)
BI06_DW   (DIM_DATE, DIM_SALLE, DIM_SERVEUR, DIM_TECHNICIEN,
           FAIT_RELEVE_JOUR, FAIT_CONTROLE_FROID)
                │
                ▼  SSAS Multidimensionnel
BI06_Cube (mesures calculées MDX + 4 KPI natifs)
                │
                ▼  Connexion en direct (Live Connection)
Power BI  (BI06.pbix — 2 pages interactives)
```

---

## Structure du dépôt

```text
Projet_BI/
├── BI06_SSAS/
│   ├── BI06_SSAS/                  # Projet multidimensionnel SSAS (cube, dimensions, DSV)
│   ├── BI06_SSAS.slnx              # Solution Visual Studio (SSAS)
│   ├── Test_KPI.mdx                # Requêtes MDX de validation des KPI
│   └── testvarNULL.mdx             # Vérification des valeurs NULL hors périmètre refroidissement
├── BI06_SSIS/
│   ├── BI06_SSIS/                  # Projet SSIS (packages .dtsx, connexions)
│   └── BI06_SSIS.slnx              # Solution Visual Studio (SSIS)
├── data/
│   └── controles_refroidissement_externes.csv   # Source externe (100 contrôles)
├── powerBI/
│   └── BI06.pbix                   # Rapport Power BI (2 pages, Live Connection)
├── SQL/
│   ├── 01_create_oltp.sql          # Création de la base BI06_OLTP
│   ├── 02_seed_oltp.sql            # Alimentation de BI06_OLTP
│   ├── 03_create_ods.sql           # Création de la zone BI06_ODS et tables d'audit
│   ├── 03b_create_views_ods.sql    # Vues ODS
│   ├── 03_create_dw.sql            # Schéma en étoile BI06_DW
│   ├── 04_analyses_section9.sql    # Requêtes d'analyse SQL
│   ├── COUNT.sql                   # Contrôles volumétriques
│   ├── controle_dimetfaits.sql     # Vérification dimensions et faits
│   ├── res_view.sql                # Contrôle des vues
│   ├── Ver_Cleaning.sql            # Vérification du nettoyage CSV
│   ├── ver_journalisation.sql      # Vérification des journaux ETL
│   └── verif_structure_etl_log.sql # Vérification de la structure etl_log
├── BI_Projet06.pdf                 # Énoncé du projet
├── Rapport_final.pdf               # Rapport complet du projet
├── .gitignore
└── README.md
```

*(Si tu ajoutes des captures PNG dans un dossier `docs/screenshots/`, tu peux décommenter le bloc prévu ci-dessous.)*

---

## Volumétrie et qualité des données (ETL)

| Couche / Table | Lues | Corrigées | Rejetées (quarantaine) | Chargées |
| :--- | :---: | :---: | :---: | :---: |
| `FAIT_RELEVE_JOUR` *(depuis `RELEVE` / `stg_RELEVE`)* | 760 644 *(relevés 4 h)* | 0 | 0 | **126 774** *(agrégées/jour, ÷ 6)* |
| `FAIT_CONTROLE_FROID` *(depuis CSV)* | 100 | 4 *(incluses)* | 5 *(en quarantaine)* | **95** |
| Dimensions (`DIM_DATE` 181, `DIM_SALLE` 60, `DIM_SERVEUR` 720, `DIM_TECHNICIEN` 3) | 964 | — | — | **964** |
| **Total `BI06_DW`** | **761 708** | **4** | **5** | **127 833** |

* **Audit OLTP (`SQL_Audit_OLTP`) :** aucune anomalie détectée (`O01=0` à `O05=0` sur 760 644 relevés).
* **Nettoyage CSV (`DFT_Clean_CSV`, statut `OK`) :** 5 anomalies tracées et isolées dans `dbo.etl_quarantaine_controles` — `VALEUR_MANQUANTE` (`CTL-028`), `HORS_PLAGE` (`CTL-035`), `DOUBLON_EXACT` (`CTL-042`), `COLLISION_REF` (`CTL-052`) et `SALLE_INCONNUE` (`CTL-009`).

---

## Tableau de bord Power BI (`powerBI/BI06.pbix`)

Le rapport se connecte en **Connexion en direct** au cube **`BI06_Cube`** (`localhost` / `BI06_SSAS`) et s’articule autour de deux pages :

1. **Vue exécutive IT & Énergie** *(60 salles, 720 serveurs)* :
   * Indicateurs globaux : **54,49 %** CPU moyen, **33,86 °C** température serveur moyenne, **353,50 W** consommation moyenne, **1 075 554,59 kWh** énergie IT cumulée.
   * Visuels : évolution mensuelle de la consommation par site, comparaison thermique par site et type de refroidissement, et tableau des salles avec statuts KPI SSAS natifs (`KPI_Charge_CPU`, `KPI_Temperature_Serveur`, `KPI_Consommation_IT`).
2. **Refroidissement & Contrôles** *(8 salles instrumentées `SAL-001` à `SAL-008`, `DC Alger`, 95 contrôles)* :
   * Indicateurs globaux : **23,79 °C** température ambiante moyenne, **47,04 %** humidité moyenne, **30 945 kWh** énergie froid, **95** contrôles valides.
   * Visuels : nuage de points de corrélation température ambiante vs température serveur et suivi trimestriel filtré (`Nb Controles > 0`) avec feu `KPI_Etat_Refroidissement`.

<!--
### Aperçu
![Vue exécutive IT & Énergie](docs/screenshots/page1_vue_executive.png)
![Refroidissement & Contrôles](docs/screenshots/page2_refroidissement.png)
-->

### Principales recommandations

1. **Rééquilibrer la charge CPU** entre les 7 salles saturées (> 75 %, ex. `SAL-002` à 77,90 %) et les 7 salles sous-utilisées (< 40 %, ex. `SAL-003` à 21,73 %, `SAL-009` à 21,90 %).
2. **Prioriser la maintenance thermique interne** sur le noyau critique (salles à 42–46 °C même par 18–20 °C ambiants) et auditer l’écart `In-row` (36,30 °C) vs `Free cooling` (30,15 °C) sur `DC Alger`.
3. **Étendre la couverture des capteurs** aux 52 salles non suivies (en priorité `DC Tizi Ouzou` et `DC Oran`) et contrôler trimestriellement les dérives observées (`SAL-005` en Jaune sur T1 et T2).

---

## Prérequis et reproductibilité

* **Outils utilisés :** SQL Server / SSMS, Visual Studio (format solution `.slnx` avec extensions SSIS et SSAS Multidimensionnel), Power BI Desktop.
* **Bases `.bak` :** non versionnées dans ce dépôt pour des raisons de volume. Toute la chaîne peut être reproduite via les scripts SQL et le fichier CSV ci-dessus (sauvegardes disponibles sur demande).

### Ordre d’exécution

1. **Créer et alimenter les bases SQL** dans SSMS :
   * `SQL/01_create_oltp.sql`
   * `SQL/02_seed_oltp.sql`
   * `SQL/03_create_ods.sql`
   * `SQL/03b_create_views_ods.sql`
   * `SQL/03_create_dw.sql`
2. **Exécuter l’ETL (SSIS)** : ouvrir `BI06_SSIS/BI06_SSIS.slnx`, vérifier le chemin vers `data/controles_refroidissement_externes.csv` ainsi que les chaînes de connexion SQL locales, puis lancer les packages (`02_Clean_ODS.dtsx`, `03_Load_DW.dtsx`, etc.).
3. **Déployer et traiter le cube (SSAS)** : ouvrir `BI06_SSAS/BI06_SSAS.slnx`, déployer et traiter `BI06_Cube` sur l’instance locale `BI06_SSAS` *(en cas de restriction d’édition SQL Server `StandardDeveloper64`, utiliser `Microsoft.AnalysisServices.Deployment.exe`)*.
4. **Valider les calculs** : exécuter les scripts de contrôle dans `SQL/` et les requêtes MDX (`BI06_SSAS/Test_KPI.mdx`, `BI06_SSAS/testvarNULL.mdx`).
5. **Ouvrir le tableau de bord** : lancer `powerBI/BI06.pbix` (actualise la source si le nom de ton serveur SSAS diffère de `localhost`).

---

## Documentation

* [`Rapport_final.pdf`](Rapport_final.pdf) — Rapport complet (conception, ETL, cube OLAP, analyses visuelles, recommandations et conclusion).
* [`BI_Projet06.pdf`](BI_Projet06.pdf) — Énoncé du projet.

## Auteur

* **`[OUCHERIF_Kelthoum]`** — Projet BI06