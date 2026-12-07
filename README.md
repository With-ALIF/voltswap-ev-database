# VoltSwap Dhaka

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-18-336791?style=flat-square&logo=postgresql&logoColor=white)
![Tables](https://img.shields.io/badge/Tables-23-0d9488?style=flat-square)
![Seed Rows](https://img.shields.io/badge/Seed%20Rows-4%2C226-4f46e5?style=flat-square)
![Tests](https://img.shields.io/badge/Negative%20Tests-7%2F7%20Passed-16a34a?style=flat-square)

PostgreSQL 18 relational database & ERD for VoltSwap Dhaka — an EV battery-swapping network featuring 23 normalized tables, strict constraints, and analytical SQL.

## Highlights

- **23 tables** — strong entities, weak-of-weak chains, disjoint specializations, M:N junctions, and exclusive-arc payments
- **Fully constraint-driven** — composite FKs, deferrable circular FKs, partial unique indexes, CHECK constraints, and ON DELETE CASCADE / RESTRICT / SET NULL
- **Calibrated seed data** — **4,226 total rows** across 23 tables (10 stations, 111 batteries, 40 drivers, 2,767 swaps, 616 payments)
- **26 verified queries** — retrieval (A1–A8), joins (B1–B6), aggregation (C1–C9), plus management & transaction examples
- **7 negative constraint tests** — every violation blocked by PostgreSQL as designed

## Project Structure

```yaml
├── database/                      # DDL, Seed Data, Migrations & SQL
│   ├── migrations/
│   │   ├── features.sql           # Incremental schema migration
│   │   └── README.md
│   ├── schema.sql                 # DDL (23 tables, indexes, triggers)
│   ├── seed.sql                   # Core calibrated sample data
│   ├── seed/
│   │   └── seed_customer.sql      # Permanent & temporary customer seed
│   ├── queries.sql                # Analytical & operational SQL queries
│   ├── tests.sql                  # Negative constraint validation tests
│   └── README.md
├── docs/                          # ERD Diagrams
│   ├── ERD.svg                    # Crow's Foot vector ERD diagram
│   └── ERD.mmd                    # Mermaid ER-as-code
├── query_docs/
│   ├── README.md                  # Query documentation (EN & BN)
│   ├── features.md                # Feature extension query guide
│   ├── table.md                   # Table reference & SQL snippets
│   └── testing.md                 # Negative test guide
├── overviewdocs/                  # A3 Landscape ERD & overview PDFs
├── documnet/                      # Assignment specifications
├── .gitignore
└── README.md
```

## Quick Start

**1. Clone the repository**
```bash
git clone https://github.com/With-ALIF/voltswap-ev-database.git
cd voltswap-ev-database
```

**2. Create database**
```bash
createdb -U postgres -E UTF8 voltswap_dhaka
```

## ERD

| Format | File | Description |
|---|---|---|
| Vector | [`docs/ERD.svg`](docs/ERD.svg) | Print-ready Crow's Foot with all constraints |
| Code | [`docs/ERD.mmd`](docs/ERD.mmd) | Mermaid `erDiagram` for Mermaid Live / GitHub |

## Key Modeling Decisions

| Decision | Approach |
|---|---|
| Derived attributes (`age`, `cycle_count`) | Never stored — computed at query time |
| Weak entities (`STATION → CABINET → SLOT`) | Composite PKs with identifying CASCADE |
| Specialization (`VEHICLE`, `EMPLOYEE`) | Discriminator + composite FK (disjoint) |
| Battery ↔ Slot mutual exclusion | `UNIQUE` on nullable slot cols + `CHECK` iff `IN_SLOT` |
| Circular `STATION ↔ STATION_OPERATOR` | `DEFERRABLE INITIALLY DEFERRED` composite FK |
| Technician certification enforcement | Dual composite FKs on `maintenance_ticket` — no triggers |
| Exclusive-arc payments | `CHECK (swap_id XOR sub_id)` |
| One active subscription per driver | Partial unique index `WHERE end_date IS NULL` |

## Tech Stack

| | |
|---|---|
| **RDBMS** | PostgreSQL 18 |
| **SQL** | ANSI SQL & PL/pgSQL |
| **ERD** |  SVG |
