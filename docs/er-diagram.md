# ER Diagram

Entity-relationship diagram for the academic bio website database.

```mermaid
erDiagram
    DEPARTMENT ||--o{ AUTHOR             : "employs"
    AUTHOR     ||--o{ EDUCATION          : "studied at"
    AUTHOR     ||--o{ AWARD              : "received"

    AUTHOR     ||--o{ PUBLICATION_AUTHOR : ""
    PUBLICATION ||--o{ PUBLICATION_AUTHOR : ""

    AUTHOR        ||--o{ AUTHOR_RESEARCH_AREA : ""
    RESEARCH_AREA ||--o{ AUTHOR_RESEARCH_AREA : ""

    AUTHOR  ||--o{ PROJECT_MEMBER : ""
    PROJECT ||--o{ PROJECT_MEMBER : ""

    DEPARTMENT {
        int        id PK
        varchar    name UK
        varchar    faculty
        text       description
        timestamptz created_at
    }

    AUTHOR {
        int        id PK
        varchar    first_name
        varchar    last_name
        varchar    email UK
        varchar    title
        text       bio
        text       photo_url
        int        department_id FK
        timestamptz created_at
    }

    PUBLICATION {
        int        id PK
        varchar    title
        text       abstract
        varchar    venue
        smallint   year
        varchar    doi UK
        text       url
        varchar    type
        timestamptz created_at
    }

    PUBLICATION_AUTHOR {
        int      publication_id PK,FK
        int      author_id      PK,FK
        smallint author_order
        bool     is_corresponding
    }

    RESEARCH_AREA {
        int     id PK
        varchar name UK
        text    description
    }

    AUTHOR_RESEARCH_AREA {
        int author_id        PK,FK
        int research_area_id PK,FK
    }

    EDUCATION {
        int      id PK
        int      author_id FK
        varchar  degree
        varchar  institution
        varchar  field_of_study
        smallint start_year
        smallint end_year
        text     description
    }

    PROJECT {
        int     id PK
        varchar title
        text    description
        date    start_date
        date    end_date
        varchar funding_source
        varchar status
    }

    PROJECT_MEMBER {
        int     project_id PK,FK
        int     author_id  PK,FK
        varchar role
    }

    AWARD {
        int      id PK
        int      author_id FK
        varchar  title
        varchar  awarding_body
        smallint year
        text     description
    }
```

## Relationship summary

| From → To | Cardinality | Implementation |
|---|---|---|
| Department → Author | 1 : N | `author.department_id` FK (RESTRICT) |
| Author → Education | 1 : N | `education.author_id` FK (CASCADE) |
| Author → Award | 1 : N | `award.author_id` FK (CASCADE) |
| Author ↔ Publication | M : N | `publication_author` join (with `author_order`, `is_corresponding`) |
| Author ↔ Research Area | M : N | `author_research_area` join |
| Author ↔ Project | M : N | `project_member` join (with `role`) |
