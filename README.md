# bio-website-db

Database design and project scaffolding for an **academic / faculty bio
website**. This repository defines the relational schema that will power
public profile pages for university researchers (departments, authors,
publications, research areas, education, projects, awards).

> Status: initial design — schema, ER diagram, and seed data only.
> Backend and frontend folders are placeholders for future work.

## Repository layout

```
bio-website-db/
├── README.md                 ← this file
├── .gitignore
├── db/
│   ├── schema.sql            ← CREATE TABLE statements (PostgreSQL)
│   ├── seed.sql              ← sample data (idempotent)
│   └── migrations/           ← future versioned migrations
├── docs/
│   ├── database-design.md    ← detailed rationale & query examples
│   └── er-diagram.md         ← Mermaid ER diagram
├── backend/                  ← future API service
└── frontend/                 ← future web UI
```

## Quick start (PostgreSQL)

```bash
# 1. Create a local database
createdb bio_website

# 2. Load schema
psql -d bio_website -f db/schema.sql

# 3. (Optional) Load sample data
psql -d bio_website -f db/seed.sql

# 4. Verify
psql -d bio_website -c "SELECT count(*) FROM author;"
```

Both `schema.sql` and `seed.sql` are wrapped in transactions and are
**re-runnable** (`schema.sql` drops tables first, `seed.sql` truncates
with `RESTART IDENTITY CASCADE`).

## Domain model (high level)

| Entity | Cardinality | Notes |
|---|---|---|
| `department` | 1 ←→ N `author` | A department employs many authors. |
| `author` | N ←→ M `publication` | Via `publication_author` (with `author_order`, `is_corresponding`). |
| `author` | N ←→ M `research_area` | Via `author_research_area`. |
| `author` | 1 ←→ N `education` | Degree history per author. |
| `author` | N ←→ M `project` | Via `project_member` (role: PI / co-PI / member). |
| `author` | 1 ←→ N `award` | Honours per author. |

See [`docs/er-diagram.md`](docs/er-diagram.md) for the full Mermaid ERD
and [`docs/database-design.md`](docs/database-design.md) for the
detailed rationale, normalization notes, and example queries.

## Key design decisions

- **PostgreSQL 13+** as the target dialect (easy to port to MySQL).
- **3rd Normal Form** — every M:N relationship has its own join table.
- **`CHECK` constraints** for enums (`publication.type`,
  `project.status`, `project_member.role`, `author.title`) instead of
  native `ENUM` types — portable and easier to evolve.
- **`ON DELETE CASCADE`** for join tables, **`ON DELETE RESTRICT`** for
  `author.department_id` so departments with members can't be silently
  dropped.
- **Indexes** on every FK that the bio-page queries will hit.
- **No auth/user tables** — this DB is content-only; auth belongs in
  the backend layer.

## Roadmap

- [ ] Add a versioned migration tool (`alembic`, `sqitch`, or `flyway`).
- [ ] Backend API in `backend/` (e.g. FastAPI or Express) exposing
      author / publication / project endpoints.
- [ ] Frontend in `frontend/` rendering public profile pages.
- [ ] Optional `is_external` flag on `author` (or `person` supertype) to
      support external co-authors.
- [ ] Optional `funding_source` table if reporting by funder is needed.
