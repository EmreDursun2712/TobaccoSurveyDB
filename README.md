# Tobacco Survey DB Project (3NF + View + Stored Procedures + Go GUI)

This repository implements a 3NF (fact/dimension) MySQL schema for a tobacco survey dataset,
plus:
- a reporting **view**: `v_current_tobacco_users`
- stored procedures: `sp_count_observations_over_min` (IN+OUT) and `sp_stats_over_threshold_inout` (INOUT, bonus)
- a small **Go REST API** + **HTML/CSS/Vanilla JS** web GUI

## Repository Structure

- `data/raw/` → original wide CSV (`raw_data.csv`)
- `data/normalized_3nf/` → prepared dim/fact CSVs (optional direct import)
- `sql/scripts/` → runnable SQL scripts (recommended order)
- `sql/legacy/` → original filenames kept for reference
- `GUI/backend/` → Go API server
- `GUI/frontend/` → static web GUI

## Quick Start (MySQL)

1) Create schema/tables  
```sql
SOURCE sql/scripts/01_schema_ddl.sql;
```

2) Load data  
Option A (recommended): load `data/raw/raw_data.csv` then ETL  
```sql
SOURCE sql/scripts/04_load_3nf_aligned_csvs.sql;
SOURCE sql/scripts/05_etl_raw_to_3nf.sql;
```

Option B: load `data/normalized_3nf/*.csv` directly (inside script 04)

3) Create indexes, view, procedures  
```sql
SOURCE sql/scripts/02_indexes.sql;
SOURCE sql/scripts/03_views_and_procs.sql;
```

4) Demo outputs / validation  
```sql
SOURCE sql/scripts/06_validation_queries.sql;
SOURCE sql/scripts/07_report_outputs_demo.sql;
```

5) Analytical questions (required 10)  
```sql
SOURCE sql/scripts/08_analytics_questions.sql;
```

## Run the GUI (Bonus)

Prereqs: Go 1.20+ and MySQL running locally.

```bash
cd GUI/backend
export MYSQL_DSN='user:password@tcp(127.0.0.1:3306)/tobacco_survey?parseTime=true&charset=utf8mb4&collation=utf8mb4_unicode_ci'
go mod tidy
go run .
```

Open: http://localhost:8080

## Notes
- Mac junk files (`.DS_Store`, `__MACOSX`) are ignored via `.gitignore`.
- If your MySQL blocks `LOAD DATA LOCAL INFILE`, start client with `--local-infile=1`.

## Data source & license (Important)

This project uses the Kaggle dataset:
- Ansh Tanwar (2023). *Youth Tobacco Usage Dataset* [Dataset].  
  Source: https://www.kaggle.com/datasets/anshtanwar/youth-tobacco-survey  
  License shown on Kaggle: “Brief of Open Government Data (OGD) License- India”.

The underlying data is related to India’s Global Youth Tobacco Survey (GYTS-4) released via Open Government Data (OGD) Platform India:
- https://data.gov.in/catalog/global-youth-tobacco-survey-gyts-4

### Attribution (GODL-India)
Per the Government Open Data License – India (GODL-India), users must acknowledge the provider, source, and license, and must not imply endorsement.

Suggested attribution statement (template-style):
“Ministry of Health and Family Welfare (India) / IIPS, 2019, Global Youth Tobacco Survey (GYTS-4) related tables,
accessed via Kaggle dataset by Ansh Tanwar (2023): https://www.kaggle.com/datasets/anshtanwar/youth-tobacco-survey.
Published under Government Open Data License – India (GODL-India): https://en.wikisource.org/wiki/Government_Open_Data_License_(India)”


