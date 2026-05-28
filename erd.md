# Entity Relationship Diagram (ERD)

## CodeJudge Database Schema

This document provides a visual Entity-Relationship Diagram (ERD) for the CodeJudge platform database schema, showing all entities, their attributes, and relationships.

---

## ERD in Mermaid Format

```mermaid
erDiagram
    BATCH ||--o{ STUDENT : "1:N"
    COURSE ||--o{ ENROLLMENT : "1:N"
    STUDENT ||--o{ ENROLLMENT : "1:N"
    COURSE ||--o{ PROBLEM : "1:N"
    PROBLEM ||--o{ TEST_CASE : "1:N"
    COURSE ||--o{ CONTEST : "1:N"
    CONTEST ||--o{ CONTEST_PROBLEM : "1:N"
    PROBLEM ||--o{ CONTEST_PROBLEM : "1:N"
    COURSE ||--o{ SESSION : "1:N"
    SESSION ||--o{ ATTENDANCE : "1:N"
    STUDENT ||--o{ ATTENDANCE : "1:N"
    STUDENT ||--o{ SUBMISSION : "1:N"
    PROBLEM ||--o{ SUBMISSION : "1:N"
    CONTEST ||--o{ SUBMISSION : "0:N"
    SUBMISSION ||--o{ TEST_RESULT : "1:N"
    TEST_CASE ||--o{ TEST_RESULT : "1:N"
    SUBMISSION ||--o{ REGRADE_REQUEST : "1:N"
    STUDENT ||--o{ REGRADE_REQUEST : "1:N"
    SUBMISSION ||--o{ PLAGIARISM_FLAG : "1:N"
    SUBMISSION ||--o{ PLAGIARISM_FLAG : "1:N"

    BATCH {
        int batch_id PK
        string batch_code UK
        string program
        date start_date
        date end_date
        string batch_status
    }

    COURSE {
        int course_id PK
        string course_code UK
        string course_title
        string course_status
        decimal credit_hours
    }

    STUDENT {
        int student_id PK
        string roll_number
        string full_name
        string email UK
        int batch_id FK
        date admission_date
        string enrollment_status
        int graduation_year
    }

    ENROLLMENT {
        int enrollment_id PK
        int student_id FK
        int course_id FK
        date enrolled_on
        string enrollment_status
        decimal final_grade
    }

    PROBLEM {
        int problem_id PK
        int course_id FK
        string problem_code UK
        string title
        string difficulty
        int max_score
        datetime created_at
        boolean is_active
    }

    TEST_CASE {
        int test_case_id PK
        int problem_id FK
        int case_no
        string input_label
        string expected_output_label
        int points
        boolean is_hidden
    }

    CONTEST {
        int contest_id PK
        int course_id FK
        string contest_title
        datetime start_time
        datetime end_time
        string contest_status
    }

    CONTEST_PROBLEM {
        int contest_id FK "PK"
        int problem_id FK "PK"
        int problem_order
    }

    SESSION {
        int session_id PK
        int course_id FK
        string session_title
        date session_date
        string session_type
    }

    ATTENDANCE {
        int attendance_id PK
        int session_id FK
        int student_id FK
        string attendance_status
        datetime marked_at
    }

    SUBMISSION {
        int submission_id PK
        int student_id FK
        int problem_id FK
        int contest_id FK
        string language
        datetime submitted_at
        string status
        int score
        int runtime_ms
    }

    TEST_RESULT {
        int result_id PK
        int submission_id FK
        int test_case_id FK
        string result_status
        int runtime_ms
        int memory_kb
        int awarded_points
    }

    REGRADE_REQUEST {
        int request_id PK
        int submission_id FK
        int student_id FK
        datetime requested_at
        string reason
        string request_status
        datetime resolved_at
    }

    PLAGIARISM_FLAG {
        int flag_id PK
        int submission_id FK
        int matched_submission_id FK
        decimal similarity_score
        string flag_status
        datetime created_at
    }

    RAW_STUDENT_IMPORT {
        int raw_row_id PK
        string roll_number
        string full_name
        string email
        string batch_code
        date admission_date
        string import_status
        string import_notes
    }

    OPERATION_REQUEST {
        int operation_id PK
        string requested_by
        string operation_type
        string target_table
        int target_record_id
        datetime requested_at
        string reason
        string approval_status
        datetime executed_at
    }
```

---

## Text-Based ERD (ASCII)

```
╔════════════════════════════════════════════════════════════════════════════╗
║                        CODEJUDGE DATABASE SCHEMA                           ║
╚════════════════════════════════════════════════════════════════════════════╝

                          ┌──────────────┐
                          │    BATCH     │
                          ├──────────────┤
                          │ batch_id (PK)│
                          │ batch_code   │
                          │ program      │
                          │ start_date   │
                          │ end_date     │
                          └───────┬──────┘
                                  │ 1:N
                                  │
                    ┌─────────────────────────┐
                    │      STUDENT            │
                    ├─────────────────────────┤
                    │ student_id (PK)         │
                    │ roll_number             │
                    │ full_name               │
                    │ email                   │
                    │ batch_id (FK)           │
                    │ admission_date          │
                    │ enrollment_status       │
                    │ graduation_year         │
                    └──────┬────────┬─────────┘
                           │        │
           ┌───────────────┤        ├──────────────────┐
           │ 1:N           │        │ 1:N              │ 1:N
           │               │        │                  │
           ▼               ▼        ▼                  ▼
    ┌────────────┐  ┌────────────────────┐  ┌──────────────────┐
    │ENROLLMENT  │  │   SUBMISSION       │  │   ATTENDANCE     │
    ├────────────┤  ├────────────────────┤  ├──────────────────┤
    │enrollment_ │  │ submission_id (PK) │  │ attendance_id(PK)│
    │id (PK)     │  │ student_id (FK)    │  │ session_id (FK)  │
    │student_id  │  │ problem_id (FK)    │  │ student_id (FK)  │
    │(FK)        │  │ contest_id (FK)    │  │ attendance_status│
    │course_id   │  │ language           │  │ marked_at        │
    │(FK)        │  │ submitted_at       │  └──────────────────┘
    │enrolled_on │  │ status             │
    │enrollment_ │  │ score              │
    │status      │  │ runtime_ms         │
    │final_grade │  └───────┬────────────┘
    └────┬───────┘          │ 1:N
         │                  │
         │ 1:N              ▼
         │          ┌──────────────────┐
         │          │   TEST_RESULT    │
         │          ├──────────────────┤
         │          │ result_id (PK)   │
         │          │ submission_id(FK)│
         │          │ test_case_id(FK) │
         │          │ result_status    │
         │          │ runtime_ms       │
         │          │ memory_kb        │
         │          │ awarded_points   │
         │          └──────────────────┘
         │
    ┌────▼──────────────────────┐
    │      COURSE               │
    ├───────────────────────────┤
    │ course_id (PK)            │
    │ course_code               │
    │ course_title              │
    │ course_status             │
    │ credit_hours              │
    └────┬──────┬────────┬──────┘
         │1:N   │ 1:N    │ 1:N
         │      │        │
         ▼      ▼        ▼
    ┌─────────┐ ┌────────────┐ ┌────────┐
    │ PROBLEM │ │  CONTEST   │ │SESSION │
    ├─────────┤ ├────────────┤ ├────────┤
    │ problem │ │ contest_id │ │session │
    │_id (PK) │ │ (PK)       │ │_id(PK) │
    │ course_ │ │ course_id  │ │ course │
    │ id (FK) │ │ (FK)       │ │_id(FK) │
    │ problem │ │ contest_   │ │ session│
    │_code    │ │ title      │ │_title  │
    │ title   │ │ start_time │ │ session│
    │difficulty│ │ end_time   │ │_date   │
    │ max_    │ │ contest_   │ │ session│
    │ score   │ │ status     │ │_type   │
    │ created │ └─────┬──────┘ └────────┘
    │_at      │       │ 1:N
    │ is_     │       │
    │ active  │       ▼
    └────┬────┘  ┌──────────────────┐
         │ 1:N   │ CONTEST_PROBLEM  │
         │       ├──────────────────┤
         │       │ contest_id (FK)  │
         │       │ problem_id (FK)  │
         │       │ problem_order    │
         │       └──────────────────┘
         │
         ▼
    ┌─────────────┐
    │  TEST_CASE  │
    ├─────────────┤
    │ test_case_id│
    │ (PK)        │
    │ problem_id  │
    │ (FK)        │
    │ case_no     │
    │ input_label │
    │ expected_   │
    │ output_label│
    │ points      │
    │ is_hidden   │
    └─────────────┘

    Additional Tables (linked to SUBMISSION):

    ┌──────────────────────────┐   ┌──────────────────────────┐
    │  REGRADE_REQUEST         │   │  PLAGIARISM_FLAG         │
    ├──────────────────────────┤   ├──────────────────────────┤
    │ request_id (PK)          │   │ flag_id (PK)             │
    │ submission_id (FK)       │   │ submission_id (FK)       │
    │ student_id (FK)          │   │ matched_submission_id(FK)│
    │ requested_at             │   │ similarity_score         │
    │ reason                   │   │ flag_status              │
    │ request_status           │   │ created_at               │
    │ resolved_at              │   └──────────────────────────┘
    └──────────────────────────┘

    Staging & Audit Tables (Independent):

    ┌───────────────────────────┐  ┌──────────────────────────┐
    │ RAW_STUDENT_IMPORT        │  │ OPERATION_REQUEST        │
    ├───────────────────────────┤  ├──────────────────────────┤
    │ raw_row_id (PK)           │  │ operation_id (PK)        │
    │ roll_number               │  │ requested_by             │
    │ full_name                 │  │ operation_type           │
    │ email                     │  │ target_table             │
    │ batch_code                │  │ target_record_id         │
    │ admission_date            │  │ requested_at             │
    │ import_status             │  │ reason                   │
    │ import_notes              │  │ approval_status          │
    └───────────────────────────┘  │ executed_at              │
                                    └──────────────────────────┘
```

---

## Relationship Summary

### Core Academic Relationships

| From | To | Cardinality | Description |
|---|---|---|---|
| BATCH | STUDENT | 1:N | A batch contains many students |
| COURSE | ENROLLMENT | 1:N | A course has many enrollments |
| STUDENT | ENROLLMENT | 1:N | A student enrolls in many courses |
| COURSE | PROBLEM | 1:N | A course has many problems |
| PROBLEM | TEST_CASE | 1:N | A problem has many test cases |
| COURSE | SESSION | 1:N | A course has many sessions |
| SESSION | ATTENDANCE | 1:N | A session has many attendance records |
| STUDENT | ATTENDANCE | 1:N | A student attends many sessions |

### Contest Relationships

| From | To | Cardinality | Description |
|---|---|---|---|
| COURSE | CONTEST | 1:N | A course has many contests |
| CONTEST | CONTEST_PROBLEM | 1:N | A contest includes many problems |
| PROBLEM | CONTEST_PROBLEM | 1:N | A problem appears in many contests |

### Submission & Evaluation Relationships

| From | To | Cardinality | Description |
|---|---|---|---|
| STUDENT | SUBMISSION | 1:N | A student makes many submissions |
| PROBLEM | SUBMISSION | 1:N | A problem receives many submissions |
| CONTEST | SUBMISSION | 0:N | A contest has zero or more submissions |
| SUBMISSION | TEST_RESULT | 1:N | A submission has many test results |
| TEST_CASE | TEST_RESULT | 1:N | A test case is executed in many submissions |
| SUBMISSION | REGRADE_REQUEST | 1:N | A submission may have many regrade requests |
| STUDENT | REGRADE_REQUEST | 1:N | A student makes many regrade requests |
| SUBMISSION | PLAGIARISM_FLAG | 1:N | A submission may be flagged multiple times |

---

## Key Design Patterns

### 1. **Surrogate Primary Keys**
- Tables use INT surrogate keys (batch_id, student_id, etc.) for stability and flexibility
- Natural/candidate keys are still enforced via UNIQUE constraints
- Enables efficient foreign key references and supports composite candidate keys

### 2. **Foreign Key References**
- All relationships implemented via foreign key constraints
- Supports referential integrity and cascading updates/deletes
- Enables database-level validation

### 3. **Junction Table for M:N Relationships**
- CONTEST_PROBLEM implements many-to-many between CONTEST and PROBLEM
- Stores additional attributes (problem_order) specific to the relationship

### 4. **Nullable Foreign Keys**
- SUBMISSION.contest_id is nullable
- Represents two types of submissions: practice (NULL) and contest (valued)
- Enables flexible query filtering

### 5. **Composite Candidate Keys with Unique Constraints**
- (student_id, course_id) uniquely identifies an enrollment
- (problem_id, case_no) uniquely identifies a test case within a problem
- (session_id, student_id) uniquely identifies attendance
- Enforced via UNIQUE constraints while maintaining surrogate PKs

### 6. **Self-Referencing Foreign Key**
- PLAGIARISM_FLAG has two foreign keys to SUBMISSION
- submission_id: the flagged submission
- matched_submission_id: the submission it matches with
- Enables directed similarity detection

---

## Normalization Level

**All tables achieve 3NF and BCNF:**

- **1NF**: All attributes are atomic
- **2NF**: All non-key attributes are fully dependent on the primary key
- **3NF**: No transitive dependencies among non-key attributes
- **BCNF**: All determinants are candidate keys

**Controlled Denormalization:**
- SUBMISSION.score stored for performance (validated regularly)
- Staging table RAW_STUDENT_IMPORT is intentionally denormalized

---

## Queries Supported by This Schema

### Sample Query 1: Student Performance Summary
```sql
SELECT 
    st.full_name,
    c.course_code,
    COUNT(DISTINCT s.submission_id) as submissions,
    AVG(s.score) as avg_score,
    MAX(s.score) as best_score
FROM STUDENT st
JOIN SUBMISSION s ON st.student_id = s.student_id
JOIN PROBLEM p ON s.problem_id = p.problem_id
JOIN COURSE c ON p.course_id = c.course_id
GROUP BY st.student_id, c.course_id;
```

### Sample Query 2: Plagiarism Detection
```sql
SELECT 
    pf.flag_id,
    s1.student_id as student_1,
    s2.student_id as student_2,
    pf.similarity_score,
    pf.flag_status
FROM PLAGIARISM_FLAG pf
JOIN SUBMISSION s1 ON pf.submission_id = s1.submission_id
JOIN SUBMISSION s2 ON pf.matched_submission_id = s2.submission_id
WHERE pf.similarity_score > 80
AND pf.flag_status != 'Cleared';
```

### Sample Query 3: Contest Performance
```sql
SELECT 
    c.contest_title,
    st.full_name,
    COUNT(s.submission_id) as attempts,
    SUM(s.score) as total_score
FROM CONTEST c
JOIN CONTEST_PROBLEM cp ON c.contest_id = cp.contest_id
JOIN PROBLEM p ON cp.problem_id = p.problem_id
JOIN SUBMISSION s ON (s.problem_id = p.problem_id AND s.contest_id = c.contest_id)
JOIN STUDENT st ON s.student_id = st.student_id
GROUP BY c.contest_id, st.student_id;
```

---

## End of ERD Document
