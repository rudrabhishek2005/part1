# Part 1: Relational Design, Keys & Normalization

## CodeJudge SQL & DBMS Assignment - Part 1

**Total Marks**: 30  
**Student Name**: [Your Name]  
**Date**: [Submission Date]  

---

## Overview

This submission completes **Part 1 of the CodeJudge SQL & DBMS assignment**, which focuses on relational database design, key identification, constraint specification, and normalization analysis.

The assignment requires understanding a raw dataset exported from an online coding-practice platform and converting it into a well-structured, normalized relational schema suitable for data integrity auditing, SQL querying, transaction handling, and administrative operations.

---

## Submission Contents

This repository contains the following deliverables for Part 1:

### 1. **README.md** (This File)
   - Overview of Part 1 submission
   - Instructions for review
   - Summary of design decisions

### 2. **schema_explanation.md**
   - **Task 1: Understand the Raw Data**
   - Explains each table in the raw dataset
   - Documents what each field represents
   - Identifies data quality issues and quirks
   - Provides interpretation of the conceptual model

### 3. **keys_and_relationships.md**
   - **Task 2: Identify Entities and Relationships**
   - **Task 3: Identify Keys and Constraints**
   - Lists all 16 entities (tables) in the system
   - Specifies primary keys, candidate keys, and alternate keys
   - Documents all foreign key relationships (1:1, 1:N, M:N)
   - Details domain constraints and value constraints
   - Provides relationship cardinality matrix

### 4. **normalization_notes.md**
   - **Task 4: Normalization Reasoning**
   - Analyzes the schema for redundancy
   - Provides examples of repeated/redundant data
   - Explains how normalization eliminates anomalies
   - Confirms achievement of 1NF, 2NF, 3NF, and BCNF
   - Documents controlled denormalization decisions

### 5. **schema.sql**
   - **Task 5: Create SQL Schema (DDL)**
   - Complete SQL CREATE TABLE statements
   - Primary key definitions
   - Foreign key constraints
   - Unique constraints
   - Check constraints
   - Indexes for query performance
   - Materialized views for common queries

### 6. **erd.md**
   - **Task 6: ERD / Relationship Diagram**
   - Mermaid ERD visualization
   - ASCII text-based ERD
   - Relationship cardinality summary
   - Design pattern explanations
   - Sample queries demonstrating schema usage

### 7. **assumptions.md**
   - Design assumptions and inference documentation
   - Data type decisions
   - Semantic assumptions
   - Behavioral assumptions
   - Data quality considerations
   - Trade-offs and design decisions
   - Validation queries for consistency checking

---

## Design Highlights

### Core Entities (16 Tables)

**Academic Structure**:
- BATCH: Academic cohorts
- COURSE: Course catalog
- STUDENT: Student registry
- ENROLLMENT: Student-course assignments

**Learning & Assessment**:
- PROBLEM: Programming problems
- TEST_CASE: Automated test cases
- CONTEST: Coding competitions
- CONTEST_PROBLEM: Contest-problem mapping
- SESSION: Course sessions
- ATTENDANCE: Session attendance

**Evaluation & Submission**:
- SUBMISSION: Code submissions
- TEST_RESULT: Individual test results
- REGRADE_REQUEST: Re-evaluation requests
- PLAGIARISM_FLAG: Similarity detection

**Administrative**:
- RAW_STUDENT_IMPORT: Staging table for bulk imports
- OPERATION_REQUEST: Audit log for changes

### Key Design Decisions

1. **Surrogate Primary Keys**: All tables use INT surrogate keys for stability and performance.
   
2. **Composite Candidate Keys**: Natural uniqueness constraints enforced via UNIQUE on composite columns:
   - (student_id, course_id) for enrollments
   - (problem_id, case_no) for test cases
   - (session_id, student_id) for attendance

3. **Nullable Foreign Keys**: SUBMISSION.contest_id is nullable to support both practice and contest submissions.

4. **Junction Table**: CONTEST_PROBLEM implements M:N relationship between contests and problems.

5. **Normalization**: Schema achieves 3NF and BCNF for all tables.
   - No partial dependencies
   - No transitive dependencies
   - All determinants are candidate keys

6. **Controlled Denormalization**:
   - SUBMISSION.score stored for performance; validated via audit views
   - PLAGIARISM_FLAG allows redundant edges for query efficiency

### Constraints & Validation

**Domain Constraints**:
- Status fields restricted to valid values (e.g., 'Active', 'Inactive', 'Archived')
- Difficulty levels: Easy, Medium, Hard
- Session types: Lecture, Tutorial, Lab, Seminar, Practical
- Submission status: Compilation Error, Runtime Error, Wrong Answer, Accepted

**Value Constraints**:
- Scores and points: ≥ 0
- Grades: NULL or ∈ [0, 100]
- Similarity scores: ∈ [0, 100]
- Date ranges: start < end

**Referential Integrity**:
- All foreign keys reference existing parent records
- Cascading deletes NOT applied (requires explicit cleanup for audit trail)

**Candidate Keys**:
- Email is globally unique per student
- Roll numbers are unique per batch
- Course codes are globally unique
- Problem codes are globally unique

---

## Relationships Summary

### One-to-Many (1:N) Relationships
- BATCH → STUDENT (one batch, many students)
- COURSE → ENROLLMENT (one course, many enrollments)
- COURSE → PROBLEM (one course, many problems)
- COURSE → SESSION (one course, many sessions)
- COURSE → CONTEST (one course, many contests)
- PROBLEM → TEST_CASE (one problem, many test cases)
- SESSION → ATTENDANCE (one session, many attendance records)
- STUDENT → ATTENDANCE (one student, many attendances)
- STUDENT → SUBMISSION (one student, many submissions)
- PROBLEM → SUBMISSION (one problem, many submissions)
- SUBMISSION → TEST_RESULT (one submission, many test results)
- SUBMISSION → REGRADE_REQUEST (one submission, many regrade requests)
- SUBMISSION → PLAGIARISM_FLAG (one submission, many flags)

### Many-to-Many (M:N) Relationships
- CONTEST ⟷ PROBLEM (via CONTEST_PROBLEM junction table)
- STUDENT ⟷ COURSE (via ENROLLMENT)

### Self-Referencing Relationship
- PLAGIARISM_FLAG (submission_id and matched_submission_id both reference SUBMISSION)

---

## Normalization Achievement

| Normal Form | Status | Notes |
|---|---|---|
| 1NF | ✅ | All attributes atomic; no repeating groups |
| 2NF | ✅ | All non-key attributes fully dependent on PK |
| 3NF | ✅ | No transitive dependencies; related data split into separate tables |
| BCNF | ✅ | All determinants are candidate keys |

**Redundancy Examples Analyzed**:
- Course information across multiple tables: NOT redundant (controlled FK references)
- Student information across tables: NOT redundant (only references, not duplication)
- Test case points repeated in test results: Not fully redundant (necessary for performance)
- Submission score vs. aggregated test results: Controlled denormalization (validated via views)

---

## File Organization

```
submission/
├── README.md                    # This file
├── schema_explanation.md        # Task 1: Data understanding
├── keys_and_relationships.md    # Tasks 2 & 3: Entities and keys
├── normalization_notes.md       # Task 4: Normalization analysis
├── schema.sql                   # Task 5: SQL DDL statements
├── erd.md                       # Task 6: Entity-relationship diagram
└── assumptions.md              # Design assumptions & inferences
```

---

## Task Completion Checklist

### Task 1: Understand the Raw Data ✅
- [x] Inspect all 16 CSV files
- [x] Document what each table represents
- [x] Explain what each important column means
- [x] Identify which columns can identify records
- [x] Identify columns used to connect tables
- [x] Document repeated, dependent, and non-normalized data
- **Deliverable**: schema_explanation.md

### Task 2: Identify Entities and Relationships ✅
- [x] List main entities in the system
- [x] Provide examples of entities (from dataset)
- [x] Explain why each should be a separate table
- [x] Describe relationships between entities
- [x] Document primary keys
- [x] Document foreign keys
- [x] Determine whether composite keys are needed
- [x] Identify unique columns
- **Deliverable**: keys_and_relationships.md

### Task 3: Identify Keys and Constraints ✅
- [x] For each entity, identify and justify primary keys
- [x] Identify candidate keys (alternate keys)
- [x] Identify foreign keys with references
- [x] Determine which columns must be unique
- [x] Determine which columns should allow/disallow NULL
- [x] Document constraints using actual column names from dataset
- [x] Justify each key/constraint from DBMS perspective
- **Deliverable**: keys_and_relationships.md

### Task 4: Normalization Reasoning ✅
- [x] Analyze data for redundancy (with specific examples)
- [x] Explain where data appears repeated, dependent, or not normalized
- [x] Provide at least 3 examples of repeated/redundant data
- [x] Explain how design separates/normalizes the data
- [x] Confirm 1NF, 2NF, 3NF achievement
- [x] Explain functional dependencies
- [x] Document any intentional denormalization with justification
- **Deliverable**: normalization_notes.md

### Task 5: Create SQL Schema ✅
- [x] Write SQL DDL for all tables
- [x] Include suitable table names
- [x] Include appropriate column names
- [x] Include appropriate data types
- [x] Include all primary key constraints
- [x] Include all foreign key constraints where applicable
- [x] Include NOT NULL constraints where appropriate
- [x] Include UNIQUE constraints where appropriate
- [x] Include CHECK constraints where suitable
- [x] Include indexes for query optimization
- **Deliverable**: schema.sql

### Task 6: ERD / Relationship Diagram ✅
- [x] Create simple ERD or relationship diagram
- [x] Depict primary keys
- [x] Depict foreign keys
- [x] Show one-to-many relationships
- [x] Show many-to-many relationships (if any)
- [x] Show many-to-many relationships through mapping tables
- [x] Provide clear visual representation
- [x] Include diagram description
- **Deliverable**: erd.md

---

## How to Review This Submission

### 1. Start with **README.md** (This file)
   - Understand the overall structure and approach

### 2. Read **schema_explanation.md**
   - Get context on the raw data and what each table represents

### 3. Review **keys_and_relationships.md**
   - Understand entities, primary/foreign keys, and cardinalities

### 4. Study **normalization_notes.md**
   - See specific examples of redundancy and how it's eliminated

### 5. Examine **schema.sql**
   - Review SQL DDL implementation
   - Verify constraints and data types

### 6. View **erd.md**
   - Visualize relationships and overall schema structure

### 7. Check **assumptions.md**
   - Understand design decisions and trade-offs

---

## Key Insights

### 1. Composite vs. Surrogate Keys
The schema uses surrogate integer keys as primary keys, with composite natural keys enforced as UNIQUE constraints. This approach:
- Provides stability (natural keys can change)
- Enables efficient joins
- Supports historical tracking (e.g., student re-enrollments)
- Simplifies foreign key references

### 2. Optional Relationships
SUBMISSION.contest_id is nullable, representing two types of submissions:
- Practice submissions: contest_id = NULL
- Contest submissions: contest_id = (valued FK)

This single table accommodates both cases without requiring separate tables or UNION queries.

### 3. Data Quality Assumptions
- Raw CSV imports may contain errors, duplicates, incomplete records
- RAW_STUDENT_IMPORT serves as a staging table for validation
- Audit views detect consistency issues (e.g., score mismatches)
- Validation queries support ongoing data quality monitoring

### 4. Audit Trails
- OPERATION_REQUEST tracks sensitive data modifications
- REGRADE_REQUEST documents academic dispute workflow
- PLAGIARISM_FLAG enables academic integrity monitoring
- SUBMISSION timestamps preserve submission history

### 5. Performance vs. Purity
- SUBMISSION.score is stored (denormalized) for O(1) query performance
- Audit views (VW_SUBMISSION_SCORE_CHECK) validate consistency
- Indexes on foreign keys and status columns optimize common queries

---

## Example Queries Enabled by This Schema

### Query 1: Student Performance by Course
```sql
SELECT 
    st.full_name, 
    c.course_code,
    COUNT(DISTINCT s.submission_id) as submission_count,
    AVG(s.score) as avg_score
FROM STUDENT st
JOIN SUBMISSION s ON st.student_id = s.student_id
JOIN PROBLEM p ON s.problem_id = p.problem_id
JOIN COURSE c ON p.course_id = c.course_id
GROUP BY st.student_id, c.course_id
ORDER BY c.course_code, st.full_name;
```

### Query 2: Plagiarism Alert
```sql
SELECT 
    pf.flag_id,
    s1.student_id as student1,
    s2.student_id as student2,
    pf.similarity_score
FROM PLAGIARISM_FLAG pf
JOIN SUBMISSION s1 ON pf.submission_id = s1.submission_id
JOIN SUBMISSION s2 ON pf.matched_submission_id = s2.submission_id
WHERE pf.similarity_score > 75
AND pf.flag_status = 'Flagged';
```

### Query 3: Attendance Summary
```sql
SELECT 
    st.full_name,
    c.course_code,
    COUNT(CASE WHEN a.attendance_status = 'Present' THEN 1 END) as present,
    COUNT(CASE WHEN a.attendance_status = 'Absent' THEN 1 END) as absent
FROM STUDENT st
JOIN ATTENDANCE a ON st.student_id = a.student_id
JOIN SESSION s ON a.session_id = s.session_id
JOIN COURSE c ON s.course_id = c.course_id
GROUP BY st.student_id, c.course_id;
```

---

## Conclusion

Part 1 of the CodeJudge SQL & DBMS assignment is complete with:

✅ **Comprehensive schema documentation** covering data understanding, entities, keys, relationships, and normalization  
✅ **Production-ready SQL schema** with constraints, indexes, and views  
✅ **Normalized design** achieving 3NF/BCNF while maintaining performance  
✅ **Detailed design justification** documenting assumptions and trade-offs  
✅ **Visual ERD** showing relationships and cardinalities  

The schema is ready for:
- SQL query implementation (Part 2)
- Data integrity auditing and repair (Part 3)
- Transaction handling and ACID reasoning (Part 4)

---

## Contact & Questions

For questions or clarifications regarding this submission, please refer to the specific markdown files noted above.

**Submission Date**: [Date]  
**Last Updated**: [Date]
