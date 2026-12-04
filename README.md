# Flights 2015 : pourquoi les vols sont en retard ?

Projet de Business Intelligence couvrant deux modules : **Intégration des données et ETL** (SQL Server, SSIS) et **Analyse et reporting** (Power BI).

## Données

- Source : jeu de données *Flights 2015* du Bureau of Transportation Statistics (BTS), vols intérieurs américains.
- Volume : 5 819 079 lignes, 14 compagnies, 322 aéroports.
- Les fichiers CSV ne sont pas inclus dans le dépôt (exclus par `.gitignore`).

## Chaîne de traitement

```
Données brutes (CSV)
   → staging (stg_flights)
   → nettoyage
   → modèle en étoile
        fact_flights
        dim_airline · dim_airport · dim_date · dim_time_slot
        err_flights (rejets)
   → Power BI
   → décisions
```

L'entrepôt cible est la base SQL Server `FlightsDW` sur `localhost`.

## Qualité des données

| Contrôle                                                     | Résultat      |
|--------------------------------------------------------------|---------------|
| Faits chargés dans `fact_flights`                            | 5 817 747     |
| Rejets dans `err_flights` (origine ou destination inconnue)  | 1 332         |
| **Total**                                                    | **5 819 079** |
| Clés orphelines                                              | 0             |

Toutes les lignes sources sont donc prises en compte, soit dans la table de faits, soit dans la table des rejets.

## Contenu du dépôt

| Dossier    | Contenu |
|------------|---------|
| `sql/`     | Requête source du chargement des faits (`source_fact_flights.sql`) |
| `ssis/`    | Projet SSIS `FlightsBI_ETL` : `Master_ETL` (orchestration), `Package` (CSV → staging), `Load_Dimensions` (dimensions), `Load_Fact_Flights` (faits et rejets) |
| `powerbi/` | Projet Power BI au format `.pbip` (`Flights_Dashboard`) : modèle sémantique et rapport |
| `docs/`    | Captures d'écran des 7 pages du rapport Power BI |

## Résultats clés

- **18,6 %** des vols opérés arrivent avec au moins 15 minutes de retard.
- **L'avion précédent** explique **40 %** des minutes de retard (effet domino).
- **20h** est le pire créneau horaire de départ.

## Aperçu du rapport

### Accueil
![Accueil](docs/01_accueil.png)

### Vue d'ensemble
![Vue d'ensemble](docs/02_vue_ensemble.png)

### Pourquoi les retards ?
![Pourquoi les retards ?](docs/03_pourquoi_les_retards.png)

### Effet domino
![Effet domino](docs/04_effet_domino.png)

### Quand voler ?
![Quand voler ?](docs/05_quand_voler.png)

### Aéroports
![Aéroports](docs/06_aeroports.png)

### Décisions
![Décisions](docs/07_decisions.png)

## Comment rejouer le projet

1. Placer les fichiers CSV de Flights 2015 dans `C:\ETL\flights`.
2. Exécuter le package `ssis/Master_ETL.dtsx`, qui enchaîne staging, dimensions puis faits dans la base `FlightsDW` sur `localhost`.
3. Ouvrir `powerbi/Flights_Dashboard.pbip` dans Power BI Desktop, puis cliquer sur **Actualiser**.

## Auteur

jmilieya
