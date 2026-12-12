# Dawaya Pharmacy – Data Modernization & Analytics Engagement

## Project Overview
This repository and deliverable package present an end-to-end relational database modernization and SQL analytics solution for **Dawaya Pharmacy**, a growing Egyptian pharmacy chain operating across Cairo, Giza, Alexandria, and Mansoura[cite: 10]. The engagement migrates fragmented flat-file sales spreadsheets (`flat_sales_export.csv`) into a normalized Third Normal Form (3NF) PostgreSQL schema, eliminating update, insertion, and deletion anomalies while enabling reliable multi-dimensional reporting[cite: 11, 14, 15].

## Repository & Deliverable Structure
```text
dawaya_project_deliverables/
├── scripts/
│   ├── schema.sql
│   ├── seed.sql
│   └── queries.sql
├── docs/
│   ├── Dawaya_Database_Architecture_and_Insights.pdf
│   ├── data_dictionary.md
│   └── business_questions.md
├── data/
│   └── flat_sales_export.csv
└── README.md