-- =============================================================================
-- bio-website-db :: seed.sql
--
-- Sample data for local development / demo. Safe to re-run after schema.sql.
-- Uses RETURNING-like patterns via explicit IDs so cross-references are stable.
-- =============================================================================

BEGIN;

-- Wipe existing rows (in FK-safe order) so this script is idempotent.
TRUNCATE TABLE
    award,
    project_member,
    project,
    education,
    author_research_area,
    research_area,
    publication_author,
    publication,
    author,
    department
RESTART IDENTITY CASCADE;

-- ---------- departments ------------------------------------------------------
INSERT INTO department (name, faculty, description) VALUES
    ('Computer Science', 'Faculty of Science',
     'Department of Computer Science: AI, systems, theory, HCI.'),
    ('Mathematics',      'Faculty of Science',
     'Department of Mathematics: pure and applied mathematics.'),
    ('Electrical Engineering', 'Faculty of Engineering',
     'Department of EE: signal processing, power, embedded systems.');

-- ---------- authors ----------------------------------------------------------
INSERT INTO author (first_name, last_name, email, title, bio, photo_url, department_id) VALUES
    ('Ada',    'Lovelace',   'ada.lovelace@example.edu',   'Professor',
     'Pioneer of analytical computing.', NULL, 1),
    ('Alan',   'Turing',     'alan.turing@example.edu',    'Professor',
     'Foundations of computation and AI.', NULL, 1),
    ('Grace',  'Hopper',     'grace.hopper@example.edu',   'Associate Professor',
     'Compilers and programming languages.', NULL, 1),
    ('Emmy',   'Noether',    'emmy.noether@example.edu',   'Professor',
     'Abstract algebra and theoretical physics.', NULL, 2),
    ('Nikola', 'Tesla',      'nikola.tesla@example.edu',   'Lecturer',
     'AC power systems, electromagnetism.', NULL, 3);

-- ---------- research areas ---------------------------------------------------
INSERT INTO research_area (name, description) VALUES
    ('Artificial Intelligence', 'Machine learning, reasoning, perception.'),
    ('Programming Languages',   'Compiler design, type systems, semantics.'),
    ('Algebra',                 'Groups, rings, fields, representation theory.'),
    ('Signal Processing',       'Analog/digital signal analysis and systems.'),
    ('Computability Theory',    'Models of computation, decidability.');

-- ---------- author ↔ research_area ------------------------------------------
INSERT INTO author_research_area (author_id, research_area_id) VALUES
    (1, 1), (1, 5),          -- Ada: AI, Computability
    (2, 1), (2, 5),          -- Turing: AI, Computability
    (3, 2),                  -- Hopper: PL
    (4, 3),                  -- Noether: Algebra
    (5, 4);                  -- Tesla: Signal Processing

-- ---------- publications -----------------------------------------------------
INSERT INTO publication (title, abstract, venue, year, doi, url, type) VALUES
    ('Notes on the Analytical Engine',
     'An early treatise on programmable computation.',
     'Scientific Memoirs', 1843, NULL, NULL, 'journal'),
    ('On Computable Numbers',
     'Introduces the Turing machine and decidability.',
     'Proc. London Math. Soc.', 1936, NULL, NULL, 'journal'),
    ('The Education of a Computer',
     'Early ideas on compilers and high-level languages.',
     'ACM National Conference', 1952, NULL, NULL, 'conference'),
    ('Invariant Variations Problems',
     'Noether''s theorem on symmetries and conservation laws.',
     'Nachr. d. König. Gesellsch. d. Wiss.', 1918, NULL, NULL, 'journal'),
    ('A Joint Note on Computing Machinery',
     'Hypothetical collaboration across departments.',
     'Cross-Disciplinary Workshop', 2001,
     '10.0000/example.cdw.2001', 'https://example.org/cdw2001', 'conference');

-- ---------- publication ↔ author --------------------------------------------
-- Pub 1: Ada (sole, corresponding)
INSERT INTO publication_author (publication_id, author_id, author_order, is_corresponding) VALUES
    (1, 1, 1, TRUE);

-- Pub 2: Turing (sole, corresponding)
INSERT INTO publication_author (publication_id, author_id, author_order, is_corresponding) VALUES
    (2, 2, 1, TRUE);

-- Pub 3: Hopper (sole, corresponding)
INSERT INTO publication_author (publication_id, author_id, author_order, is_corresponding) VALUES
    (3, 3, 1, TRUE);

-- Pub 4: Noether (sole, corresponding)
INSERT INTO publication_author (publication_id, author_id, author_order, is_corresponding) VALUES
    (4, 4, 1, TRUE);

-- Pub 5: Turing (1, corresponding), Hopper (2), Tesla (3)
INSERT INTO publication_author (publication_id, author_id, author_order, is_corresponding) VALUES
    (5, 2, 1, TRUE),
    (5, 3, 2, FALSE),
    (5, 5, 3, FALSE);

-- ---------- education --------------------------------------------------------
INSERT INTO education (author_id, degree, institution, field_of_study, start_year, end_year, description) VALUES
    (1, 'Self-taught', 'Private tuition',          'Mathematics',         1828, 1840, 'Tutored by Augustus De Morgan.'),
    (2, 'PhD',         'Princeton University',     'Mathematical Logic',  1936, 1938, 'Thesis on ordinal logics.'),
    (3, 'PhD',         'Yale University',          'Mathematics',         1930, 1934, NULL),
    (4, 'PhD',         'University of Erlangen',   'Mathematics',         1900, 1907, NULL),
    (5, 'BSc',         'Graz Univ. of Technology', 'Electrical Engineering', 1875, 1878, 'Studies in physics and engineering.');

-- ---------- projects ---------------------------------------------------------
INSERT INTO project (title, description, start_date, end_date, funding_source, status) VALUES
    ('Analytical Engine Simulation',
     'Building a software simulator of the Analytical Engine.',
     '2023-01-15', NULL,         'University Internal Grant',  'active'),
    ('Foundations of Computability',
     'Survey and modern reformulation of early computability results.',
     '2022-09-01', '2024-08-31', 'National Science Foundation','completed'),
    ('Cross-Department AI for Power Grids',
     'Applying ML to real-time power grid optimization.',
     '2024-03-01', NULL,         'Department of Energy',       'active');

-- ---------- project members --------------------------------------------------
INSERT INTO project_member (project_id, author_id, role) VALUES
    (1, 1, 'PI'),
    (1, 3, 'member'),
    (2, 2, 'PI'),
    (2, 1, 'co-PI'),
    (3, 2, 'PI'),
    (3, 5, 'co-PI'),
    (3, 3, 'member');

-- ---------- awards -----------------------------------------------------------
INSERT INTO award (author_id, title, awarding_body, year, description) VALUES
    (1, 'Honorary Member',        'Royal Society',          1843, 'For pioneering work on the Analytical Engine.'),
    (2, 'OBE',                    'United Kingdom',         1946, 'For wartime cryptanalytic services.'),
    (3, 'Defense Distinguished Service Medal', 'US Department of Defense', 1986, NULL),
    (4, 'Ackermann–Teubner Memorial Award',    'Univ. of Göttingen',       1932, 'For contributions to algebra.'),
    (5, 'Edison Medal',           'AIEE',                   1917, 'For contributions to AC power systems.');

COMMIT;
