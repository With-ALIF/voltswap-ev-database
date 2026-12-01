# VoltSwap Dhaka

PostgreSQL 18 relational database & ERD for VoltSwap Dhaka — an EV battery-swapping network featuring 23 normalized tables, strict constraints, and analytical SQL.

## Highlights

- **23 tables** — strong entities, weak-of-weak chains, disjoint specializations, M:N junctions, and exclusive-arc payments
- **Fully constraint-driven** — composite FKs, deferrable circular FKs, partial unique indexes, CHECK constraints, and ON DELETE CASCADE / RESTRICT / SET NULL
- **Calibrated seed data** — 7 stations, 105 batteries, 36 drivers, 2,764 swaps, 609 payments
- **26 verified queries** — retrieval (A1–A8), joins (B1–B6), aggregation (C1–C9), plus management & transaction examples
- **7 negative constraint tests** — every violation blocked by PostgreSQL as designed

## Project Structure

```yaml 
├── database/             # DDL, Sample Data Operational SQL
│   ├── schema.sql        
│   ├── seed.sql          
│   ├── queries.sql       
│   └── tests.sql          
├── docs/                 # ERD Diaggram 
│   ├── ERD.svg            
│   └── ERD.mmd           
├── query_docs/
│   ├── README.md         # Query documentation (EN & BN)
│   ├── table.md          # Table reference & SQL snippets
│   └── testing.md        # Negative test guide
├── overviewdocs/         # A3 Landscape ERD & overview PDFs
├── documnet/             # Assignment specifications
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

**3. Load schema, seed data & run queries**
```bash
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/schema.sql

psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/seed.sql
 
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/queries.sql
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
| **ERD** | HTML5 / CSS3 / JS + SVG |
