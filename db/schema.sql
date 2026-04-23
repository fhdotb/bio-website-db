-- =============================================================================
-- bio-website-db :: schema.sql
--
-- Relational schema for an academic / faculty bio website.
-- Target dialect: PostgreSQL 13+.
--
-- Conventions:
--   * snake_case identifiers
--   * surrogate integer PKs via SERIAL
--   * timestamps stored as TIMESTAMPTZ in UTC
--   * enums modeled as CHECK constraints (portable; easier to migrate)
--   * join tables use composite PRIMARY KEYs
--   * ON DELETE CASCADE for join tables; ON DELETE RESTRICT for FKs that
--     would otherwise leave orphaned core rows.
-- =============================================================================

BEGIN;

-- Drop in reverse-dependency order so the script is re-runnable.
DROP TABLE IF EXISTS award                 CASCADE;
DROP TABLE IF EXISTS project_member        CASCADE;
DROP TABLE IF EXISTS project               CASCADE;
DROP TABLE IF EXISTS education             CASCADE;
DROP TABLE IF EXISTS author_research_area  CASCADE;
DROP TABLE IF EXISTS research_area         CASCADE;
DROP TABLE IF EXISTS publication_author    CASCADE;
DROP TABLE IF EXISTS publication           CASCADE;
DROP TABLE IF EXISTS author                CASCADE;
DROP TABLE IF EXISTS department            CASCADE;

-- -----------------------------------------------------------------------------
-- department
-- -----------------------------------------------------------------------------
CREATE TABLE department (
    id          SERIAL PRIMARY KEY,
    name        VARCHAR(150) NOT NULL UNIQUE,
    faculty     VARCHAR(150),
    description TEXT,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE department IS 'Academic department (e.g. Computer Science).';

-- -----------------------------------------------------------------------------
-- author  (faculty member / researcher)
-- -----------------------------------------------------------------------------
CREATE TABLE author (
    id            SERIAL PRIMARY KEY,
    first_name    VARCHAR(100) NOT NULL,
    last_name     VARCHAR(100) NOT NULL,
    email         VARCHAR(255) NOT NULL UNIQUE,
    title         VARCHAR(50),
        CONSTRAINT author_title_chk CHECK (
            title IS NULL OR title IN (
                'Professor',
                'Associate Professor',
                'Assistant Professor',
                'Lecturer',
                'Researcher',
                'PhD Candidate'
            )
        ),
    bio           TEXT,
    photo_url     TEXT,
    department_id INT NOT NULL
        REFERENCES department(id) ON DELETE RESTRICT,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_author_department ON author(department_id);
CREATE INDEX idx_author_last_name  ON author(last_name);

COMMENT ON TABLE author IS 'University faculty / researchers featured on the bio site.';

-- -----------------------------------------------------------------------------
-- publication
-- -----------------------------------------------------------------------------
CREATE TABLE publication (
    id          SERIAL PRIMARY KEY,
    title       VARCHAR(500) NOT NULL,
    abstract    TEXT,
    venue       VARCHAR(300),
    year        SMALLINT
        CHECK (year IS NULL OR (year BETWEEN 1700 AND 2100)),
    doi         VARCHAR(100) UNIQUE,
    url         TEXT,
    type        VARCHAR(20) NOT NULL DEFAULT 'journal'
        CHECK (type IN ('journal', 'conference', 'book', 'chapter', 'preprint', 'thesis')),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_publication_year ON publication(year);
CREATE INDEX idx_publication_type ON publication(type);

COMMENT ON TABLE publication IS 'A research output (paper, book, chapter, ...).';

-- -----------------------------------------------------------------------------
-- publication_author  (M:N publication ↔ author with ordering)
-- -----------------------------------------------------------------------------
CREATE TABLE publication_author (
    publication_id INT NOT NULL
        REFERENCES publication(id) ON DELETE CASCADE,
    author_id      INT NOT NULL
        REFERENCES author(id)      ON DELETE CASCADE,
    author_order   SMALLINT NOT NULL DEFAULT 1
        CHECK (author_order >= 1),
    is_corresponding BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (publication_id, author_id),
    UNIQUE (publication_id, author_order)
);

CREATE INDEX idx_pubauthor_author ON publication_author(author_id);

COMMENT ON TABLE publication_author IS
    'Join table: who co-authored what, in which order, and who is corresponding.';

-- -----------------------------------------------------------------------------
-- research_area
-- -----------------------------------------------------------------------------
CREATE TABLE research_area (
    id          SERIAL PRIMARY KEY,
    name        VARCHAR(150) NOT NULL UNIQUE,
    description TEXT
);

COMMENT ON TABLE research_area IS 'Topical research area (e.g. Machine Learning).';

-- -----------------------------------------------------------------------------
-- author_research_area  (M:N author ↔ research_area)
-- -----------------------------------------------------------------------------
CREATE TABLE author_research_area (
    author_id        INT NOT NULL
        REFERENCES author(id)        ON DELETE CASCADE,
    research_area_id INT NOT NULL
        REFERENCES research_area(id) ON DELETE CASCADE,
    PRIMARY KEY (author_id, research_area_id)
);

CREATE INDEX idx_ara_research_area ON author_research_area(research_area_id);

-- -----------------------------------------------------------------------------
-- education
-- -----------------------------------------------------------------------------
CREATE TABLE education (
    id              SERIAL PRIMARY KEY,
    author_id       INT NOT NULL
        REFERENCES author(id) ON DELETE CASCADE,
    degree          VARCHAR(100) NOT NULL,        -- e.g. "PhD", "MSc"
    institution     VARCHAR(200) NOT NULL,
    field_of_study  VARCHAR(200),
    start_year      SMALLINT
        CHECK (start_year IS NULL OR (start_year BETWEEN 1700 AND 2100)),
    end_year        SMALLINT
        CHECK (end_year   IS NULL OR (end_year   BETWEEN 1700 AND 2100)),
    description     TEXT,
    CHECK (start_year IS NULL OR end_year IS NULL OR end_year >= start_year)
);

CREATE INDEX idx_education_author ON education(author_id);

COMMENT ON TABLE education IS 'Educational background of an author.';

-- -----------------------------------------------------------------------------
-- project
-- -----------------------------------------------------------------------------
CREATE TABLE project (
    id              SERIAL PRIMARY KEY,
    title           VARCHAR(300) NOT NULL,
    description     TEXT,
    start_date      DATE,
    end_date        DATE,
    funding_source  VARCHAR(200),
    status          VARCHAR(20) NOT NULL DEFAULT 'active'
        CHECK (status IN ('planned', 'active', 'completed', 'cancelled')),
    CHECK (start_date IS NULL OR end_date IS NULL OR end_date >= start_date)
);

CREATE INDEX idx_project_status ON project(status);

COMMENT ON TABLE project IS 'Research project (funded or unfunded).';

-- -----------------------------------------------------------------------------
-- project_member  (M:N project ↔ author with role)
-- -----------------------------------------------------------------------------
CREATE TABLE project_member (
    project_id INT NOT NULL
        REFERENCES project(id) ON DELETE CASCADE,
    author_id  INT NOT NULL
        REFERENCES author(id)  ON DELETE CASCADE,
    role       VARCHAR(20) NOT NULL DEFAULT 'member'
        CHECK (role IN ('PI', 'co-PI', 'member', 'collaborator')),
    PRIMARY KEY (project_id, author_id)
);

CREATE INDEX idx_pmember_author ON project_member(author_id);

-- -----------------------------------------------------------------------------
-- award
-- -----------------------------------------------------------------------------
CREATE TABLE award (
    id             SERIAL PRIMARY KEY,
    author_id      INT NOT NULL
        REFERENCES author(id) ON DELETE CASCADE,
    title          VARCHAR(300) NOT NULL,
    awarding_body  VARCHAR(200),
    year           SMALLINT
        CHECK (year IS NULL OR (year BETWEEN 1700 AND 2100)),
    description    TEXT
);

CREATE INDEX idx_award_author ON award(author_id);

COMMENT ON TABLE award IS 'Awards / honours received by an author.';

COMMIT;
