# Database Design

This document explains the design decisions behind the schema in
[`db/schema.sql`](../db/schema.sql). For a visual overview see
[`er-diagram.md`](./er-diagram.md).

## 1. Goals

Provide a normalized relational schema that powers an academic / faculty
profile website. Each author has a public bio page that aggregates:

- their department,
- their publications (with co-authors and ordering),
- their research areas,
- their education history,
- their projects (with role: PI / co-PI / member),
- their awards.

## 2. Target dialect

PostgreSQL 13+. The schema is intentionally close to standard SQL, so
porting to MySQL 8 or SQLite mostly means swapping `SERIAL` →
`AUTO_INCREMENT` / `INTEGER PRIMARY KEY AUTOINCREMENT` and
`TIMESTAMPTZ` → `TIMESTAMP`.

Enumerated values are modeled as `CHECK` constraints on `VARCHAR`
columns rather than native `ENUM` types — this is portable and avoids
the well-known "altering an enum is painful" problem in PostgreSQL.

## 3. Normalization

The schema is in **3rd Normal Form**:

- No repeating groups (e.g. authorship lives in its own table, not as
  comma-separated names on `publication`).
- All non-key attributes depend only on the primary key.
- Many-to-many relationships are factored into dedicated join tables.

## 4. Tables

### Core entities
- **`department`** — administrative unit; `name` is unique.
- **`author`** — a faculty member / researcher; belongs to exactly one
  `department` (FK is `NOT NULL`, `ON DELETE RESTRICT` so we can't
  accidentally orphan authors).
- **`publication`** — a paper / book / chapter / preprint / thesis. The
  `type` column is constrained by `CHECK`. `doi` is unique when present.
- **`research_area`** — a topical tag (e.g. "Machine Learning").
- **`project`** — a research project, with `status` constrained to
  `planned | active | completed | cancelled`.

### Per-author detail tables (1 : N from `author`)
- **`education`** — degree history (`start_year ≤ end_year` enforced).
- **`award`** — honours and prizes.

### Join tables (M : N)
- **`publication_author`** — composite PK `(publication_id, author_id)`.
  Stores `author_order` (with a `UNIQUE (publication_id, author_order)`
  constraint so two authors can't claim the same slot) and
  `is_corresponding`.
- **`author_research_area`** — composite PK `(author_id, research_area_id)`.
- **`project_member`** — composite PK `(project_id, author_id)` plus a
  `role` column (`PI | co-PI | member | collaborator`).

## 5. Indexes

Indexes were added on the FK side of every 1:N relationship that the
website is likely to query (e.g. "give me everything for author X"):

- `idx_author_department`, `idx_author_last_name`
- `idx_publication_year`, `idx_publication_type`
- `idx_pubauthor_author`
- `idx_ara_research_area`
- `idx_education_author`
- `idx_pmember_author`
- `idx_award_author`
- `idx_project_status`

Primary keys and unique constraints already create their own indexes.

## 6. Referential integrity

| FK | On Delete | Why |
|---|---|---|
| `author.department_id` | `RESTRICT` | A department with authors can't be silently dropped. |
| `publication_author.*`        | `CASCADE`  | Pure join row; meaningless without both sides. |
| `author_research_area.*`      | `CASCADE`  | Same. |
| `project_member.*`            | `CASCADE`  | Same. |
| `education.author_id`         | `CASCADE`  | Education entries are owned by an author. |
| `award.author_id`             | `CASCADE`  | Awards are owned by an author. |

## 7. Assumptions & deferred concerns

1. **Authors are internal faculty.** External co-authors aren't modeled
   separately. If/when needed, the cleanest extension is to add an
   `is_external BOOLEAN` flag on `author` (and relax the
   `department_id NOT NULL` constraint), or split into a `person`
   supertype.
2. **One primary department per author.** Cross-appointments would need
   a `department_member` join table; deferred.
3. **No user / auth tables.** This DB stores public profile content
   only. Authentication, sessions and CMS-style editing belong in a
   separate `auth` schema or service.
4. **No soft deletes / audit log.** Adding `deleted_at` and a separate
   `*_history` audit table is a future migration if the editorial
   workflow needs it.
5. **Localization.** All text columns are single-locale. Multilingual
   bios would require a `locale` column on the relevant tables (or a
   side translation table per entity).
6. **Citations / references between publications** are not modeled.
7. **Funding agencies** are stored as free text on `project`; if you
   need analytics by funder, promote them to a `funding_source` table.

## 8. Sample queries

Author bio page (single round trip per section):

```sql
-- Profile + department
SELECT a.*, d.name AS department_name, d.faculty
FROM author a
JOIN department d ON d.id = a.department_id
WHERE a.id = $1;

-- Publications, newest first, with co-authors as an array
SELECT
    p.id, p.title, p.venue, p.year, p.type,
    array_agg(au.last_name ORDER BY pa.author_order) AS coauthors
FROM publication p
JOIN publication_author pa ON pa.publication_id = p.id
JOIN publication_author pa_me ON pa_me.publication_id = p.id AND pa_me.author_id = $1
JOIN author au ON au.id = pa.author_id
GROUP BY p.id
ORDER BY p.year DESC NULLS LAST;

-- Research areas
SELECT ra.*
FROM research_area ra
JOIN author_research_area ara ON ara.research_area_id = ra.id
WHERE ara.author_id = $1
ORDER BY ra.name;

-- Education, projects, awards: simple FK lookups by author_id.
```

## 9. Migrations

`db/migrations/` is reserved for versioned migration files (e.g. via
[`sqitch`](https://sqitch.org/), [`alembic`](https://alembic.sqlalchemy.org/),
[`flyway`](https://flywaydb.org/), or
[`knex`](https://knexjs.org/)). For now, `schema.sql` is the source of
truth for fresh local databases.
