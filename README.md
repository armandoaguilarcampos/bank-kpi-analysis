# Bank Marketing Campaign — KPI Analysis

![Python](https://img.shields.io/badge/Python-3.11-blue)
![MySQL](https://img.shields.io/badge/MySQL-8.0-orange)
![pandas](https://img.shields.io/badge/pandas-3.0-green)
![Status](https://img.shields.io/badge/status-complete-brightgreen)

## Overview

End-to-end analysis of a real Portuguese bank's telemarketing campaign dataset
(2008–2010), covering 41,188 client contacts. The goal is to identify the key
drivers of term deposit subscription and provide actionable recommendations to
optimize future campaign performance.

**Business problem:** The bank's campaign achieved an 11.3% global conversion rate.
This analysis answers: *who converts, when, under what conditions, and what the
bank should do differently.*

---

## Key Findings

- **Previous campaign success is the strongest predictor:** clients who subscribed
  before convert at over 60% — 5x the global average. Building a priority re-contact
  list from past successes is the highest-ROI action available.

- **Campaign fatigue kicks in fast:** conversion drops below the 11.3% benchmark
  from the 3rd contact attempt onwards. A hard cap of 2–3 contacts per client per
  cycle would reduce costs without sacrificing results.

- **Seasonality matters:** March, September, October and December deliver the highest
  conversion rates. May has the highest contact volume but below-average conversion,
  suggesting misallocated campaign effort.

- **Macroeconomic timing is critical:** conversion rate is inversely correlated with
  the Euribor rate. Campaigns launched during low-rate environments significantly
  outperform those during high-rate periods.

- **Retired clients and students convert best** by job category — both above 20%,
  nearly double the global benchmark. Blue-collar workers show the lowest rates.

- **Call quality over call volume:** subscribers had a median call duration ~3x longer
  than non-subscribers. Sales training should focus on conversation depth, not
  number of calls.

---

## Project Structure
bank-kpi-analysis/

├── data/

│   ├── raw/              ← Original CSV (not tracked in Git — see below)

│   └── processed/        ← Cleaned dataset (not tracked in Git)

├── notebooks/

│   └── 01_eda_and_kpis.ipynb   ← Full EDA and visualizations

├── sql/

│   └── queries.sql             ← 13 business KPI queries

├── src/

│   ├── load_data.py            ← ETL pipeline: CSV → MySQL

│   └── test_connection.py      ← Environment verification

├── requirements.txt

└── README.md
---

## Dataset

**Bank Marketing (UCI Bank Marketing Dataset)** — [Download here](https://www.kaggle.com/datasets/henriqueyamahata/bank-marketing)

- 41,188 records · 20 inputs · Binary classification target (`subscribed`)
- Real data from a Portuguese retail bank's phone campaigns
- Place the file `bank-additional-full.csv` in `data/raw/` before running the pipeline

**Notable data quality issues documented:**
- `default` column: 20.9% unknown values — treated as unreliable, preserved as NULL
- `education`: 4.2% unknown
- `housing` / `loan`: 2.4% unknown each

All unknowns are converted to NULL and preserved — no rows dropped.

---

## How to Reproduce

**1. Clone the repository**
```bash
git clone https://github.com/armandoaguilarcampos/bank-kpi-analysis.git
cd bank-kpi-analysis
```

**2. Create and activate a virtual environment**
```bash
python -m venv venv
# Windows
venv\Scripts\Activate.ps1
# Mac/Linux
source venv/bin/activate
```

**3. Install dependencies**
```bash
pip install -r requirements.txt
```

**4. Configure environment variables**

Create a `.env` file in the project root:
DB_HOST=localhost\
DB_USER=root\
DB_PASSWORD=your_password\
DB_NAME=bank_marketing\
DB_PORT=3306

**5. Download the dataset**

Download `bank-additional-full.csv` from the UCI link above and place it in `data/raw/`.

**6. Run the ETL pipeline**
```bash
python src/load_data.py
```

**7. Open the notebook**
```bash
jupyter lab
```

Navigate to `notebooks/01_eda_and_kpis.ipynb` and run all cells.

---

## SQL Analysis

13 business queries in `sql/queries.sql` covering:

| # | Business Question |
|---|---|
| 01 | Overall campaign conversion rate |
| 02 | Conversion rate by job category |
| 03 | Conversion rate by education level |
| 04 | Conversion rate by contact channel |
| 05 | Optimal call duration buckets |
| 06 | Monthly campaign performance |
| 07 | Campaign fatigue — LAG() and cumulative window |
| 08 | Age segmentation and conversion |
| 09 | Previous campaign outcome impact — RANK() window |
| 10 | Previous outcome — base aggregation |
| 11 | High-value client profile — subquery |
| 12 | Best month per job category — RANK() OVER PARTITION |
| 13 | Euribor vs conversion — moving average window |

---

## Tech Stack

| Tool | Version | Purpose |
|---|---|---|
| Python | 3.11 | ETL pipeline and EDA |
| pandas | 3.0.3 | Data manipulation |
| matplotlib / seaborn | 3.10 / 0.13 | Visualizations |
| MySQL | 8.0.44 | Data warehouse |
| SQLAlchemy | 2.0.50 | Python–MySQL connector |
| Jupyter Lab | 4.x | Notebook environment |
| Git | 2.51.0 | Version control |

---

## Built With AI Assistance

This project was developed in collaboration with **Claude Sonnet 4.6** (Anthropic)
as an exercise in AI-guided development. I acted as the domain expert and technical
reviewer — defining the business questions, validating every SQL query for logical
correctness, catching labeling inconsistencies in window function usage, and verifying
that all visualizations accurately represent the underlying data without distortion.

The goal was to explore how a junior data analyst can leverage AI as a productivity
tool while maintaining full analytical ownership and critical judgment over the output.

---

## Author

**Armando Aguilar**  
Data Analyst · Barcelona  
[GitHub](https://github.com/armandoaguilarcampos) · [LinkedIn](www.linkedin.com/in/armando-aguilar-campos)