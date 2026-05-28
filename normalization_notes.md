# Normalization Reasoning: Data Redundancy & Design Analysis

## Overview

This document analyzes the CodeJudge dataset for normalization issues, identifies examples of repeated or redundant data, and explains how the relational schema avoids or manages these problems.

---

## Normalization Forms Achieved

### First Normal Form (1NF)
**Definition**: All attributes are atomic (non-multivalued); no repeating groups within a cell.

**Status**: ✅ **ACHIEVED**

**Analysis**:
- All attributes in every table are single-valued (scalar).
- No concatenated fields (e.g., no "student_ids" concatenated in a single column).
- No repeating groups within rows.

**Example**:
```
SUBMISSION table:
✓ Correct (1NF):
  submission_id | student_id | problem_id | language | submitted_at
  1             | 42         | 5          | Python   | 2025-12-01 10:30

✗ Would violate 1NF:
  submission_id | student_ids | languages
  1             | "42,43,44"  | "Python,Java"  ← Repeating groups
```

---

### Second Normal Form (2NF)
**Definition**: 1NF + all non-key attributes are fully functionally dependent on the entire primary key (no partial dependencies).

**Status**: ✅ **ACHIEVED**

**Analysis**:
- All single-column primary keys trivially satisfy 2NF (no partial dependencies possible).
- Composite primary keys: None in the final relational schema; instead, we use surrogate keys with unique constraints on candidate composite keys.
  
**Examples**:

1. **TEST_CASE table**:
   - PK: test_case_id (surrogate)
   - Candidate key: (problem_id, case_no)
   - Non-key attributes: input_label, expected_output_label, points, is_hidden
   - FD: test_case_id → {problem_id, case_no, input_label, expected_output_label, points, is_hidden}
   - ✓ All attributes are fully dependent on the entire PK (test_case_id).

2. **ENROLLMENT table**:
   - PK: enrollment_id (surrogate)
   - Candidate key: (student_id, course_id)
   - Non-key attributes: enrolled_on, enrollment_status, final_grade
   - FD: enrollment_id → {student_id, course_id, enrolled_on, enrollment_status, final_grade}
   - ✓ All attributes depend on the entire PK.

3. **TEST_RESULT table**:
   - PK: result_id (surrogate)
   - Candidate key: (submission_id, test_case_id)
   - Non-key attributes: result_status, runtime_ms, memory_kb, awarded_points
   - FD: result_id → {submission_id, test_case_id, result_status, runtime_ms, memory_kb, awarded_points}
   - ✓ All attributes depend on the entire PK.

**Why Surrogate Keys?**
- Surrogate keys (e.g., enrollment_id) make it easier to update composite candidate keys without cascading updates.
- Historical tracking: enrollment_id persists even if a student re-enrolls in the same course.

---

### Third Normal Form (3NF)
**Definition**: 2NF + no transitive dependencies; non-key attributes depend only on the primary key, not on other non-key attributes.

**Status**: ✅ **ACHIEVED**

**Analysis**:
- Every table has been designed to eliminate transitive dependencies.
- Related data is split into separate tables linked by foreign keys.

**Examples of Correct 3NF Design**:

1. **STUDENT table** - ✓ Correct 3NF:
   ```
   student_id (PK) → full_name (depends on PK)
                  → email (depends on PK)
                  → batch_id (depends on PK)
                  → admission_date (depends on PK)
                  → enrollment_status (depends on PK)
   
   batch_id is a FK, not a transitive dependency—it references BATCH.
   Batch details (program, start_date) are NOT stored here; they're in BATCH.
   ```

2. **ENROLLMENT table** - ✓ Correct 3NF:
   ```
   enrollment_id (PK) → student_id (FK)
                     → course_id (FK)
                     → final_grade (depends on PK, not on student or course details)
   
   Course details (title, credits) are NOT stored here; they're in COURSE.
   Student details (name, email) are NOT stored here; they're in STUDENT.
   ```

3. **SUBMISSION table** - ✓ Correct 3NF:
   ```
   submission_id (PK) → student_id (FK)
                     → problem_id (FK)
                     → score (depends on PK, not derived from test results)
   
   Problem details (title, max_score) are NOT stored here; they're in PROBLEM.
   Student details are NOT duplicated here.
   ```

---

## Redundancy Analysis & Design Decisions

### 1. **Course Information in Multiple Tables**

**Observation**: course_id appears in PROBLEM, CONTEST, ENROLLMENT, SESSION, CONTEST_PROBLEM.

**Rationale (NOT Redundancy)**:
- This is a **controlled foreign key reference**, not data duplication.
- Course details (title, credits, status) are stored ONCE in COURSE table.
- Each table simply holds a reference to identify the associated course.
- **Example**: If a course title changes, it updates once in COURSE; all related tables automatically "see" the new title via FK join.

```sql
-- No redundancy—each table stores only the reference:
PROBLEM: problem_id, course_id, problem_code, title, ...
CONTEST: contest_id, course_id, contest_title, ...
SESSION: session_id, course_id, session_title, ...

-- All course descriptions fetched via JOIN:
SELECT s.session_title, c.course_title
FROM SESSION s
JOIN COURSE c ON s.course_id = c.course_id;
```

---

### 2. **Student Information in Multiple Tables**

**Observation**: student_id appears in STUDENT, ENROLLMENT, SUBMISSION, ATTENDANCE, REGRADE_REQUEST.

**Rationale (NOT Redundancy)**:
- STUDENT table is the authoritative source for student identity and demographics.
- Other tables reference student_id to establish relationships, not to duplicate details.
- **Example**: If a student's email changes, it updates once in STUDENT; all submissions, enrollments, etc., reflect the updated student.

```sql
-- No redundancy—only references stored:
SUBMISSION: submission_id, student_id (FK), problem_id, status, ...
ENROLLMENT: enrollment_id, student_id (FK), course_id, final_grade, ...

-- Student details fetched via JOIN:
SELECT st.full_name, sb.submission_id, sb.status
FROM SUBMISSION sb
JOIN STUDENT st ON sb.student_id = st.student_id;
```

---

### 3. **Timestamp Redundancy Example: Detected Data Quality Issue**

**Potential Redundancy**: Some tables have both submitted_at and contest end_time.

**Observation**:
```
SUBMISSION: student_id, problem_id, contest_id, submitted_at
CONTEST: contest_id, start_time, end_time

-- Data quality issue:
-- Some submissions have submitted_at > contest.end_time
-- (late submissions, or data errors)
```

**Design Approach**:
- Both fields are necessary: submitted_at describes when student submitted; end_time describes contest window.
- This is not redundancy—they represent different concepts.
- Audit queries can detect inconsistencies:
  ```sql
  SELECT s.submission_id, s.submitted_at, c.end_time
  FROM SUBMISSION s
  JOIN CONTEST c ON s.contest_id = c.contest_id
  WHERE s.submitted_at > c.end_time;
  ```

---

### 4. **Example of Repeated Data: Batch Information**

**Observed Redundancy in Raw Data**:
```
RAW_STUDENT_IMPORT:
raw_row_id | roll_number | full_name | email | batch_code | admission_date
1          | R001        | Alice     | a@x   | B2024      | 2024-01-15
2          | R002        | Bob       | b@x   | B2024      | 2024-01-15
3          | R003        | Charlie   | c@x   | B2024      | 2024-01-15
```

**Why This Is a Problem (Denormalization for Staging)**:
- batch_code is repeated for every student in the same batch.
- In a clean normalized schema, batch_code references BATCH(batch_code), avoiding repetition.
- **But**: raw_student_import is a staging table for bulk import; denormalization here is acceptable for convenience.

**Resolution in Production Schema**:
```sql
-- After validation and cleaning:
INSERT INTO STUDENT (roll_number, full_name, email, batch_id, admission_date, ...)
SELECT DISTINCT rsi.roll_number, rsi.full_name, rsi.email, b.batch_id, rsi.admission_date
FROM RAW_STUDENT_IMPORT rsi
JOIN BATCH b ON rsi.batch_code = b.batch_code
WHERE rsi.import_status = 'Processed';
```

---

### 5. **Composite Keys vs. Surrogate Keys: Trade-off**

**Design Decision**: Use surrogate keys (e.g., enrollment_id) with unique constraints on composite candidate keys.

**Example: ENROLLMENT**
```
Option 1: Composite PK (Before Normalization)
  enrollment_id | student_id | course_id | enrolled_on | ... 
  (Attributes NOT dependent on entire composite key? → Not fully 2NF)

Option 2: Surrogate PK + Unique Constraint (Our Design - ✓ Normalized)
  PK: enrollment_id
  UK: (student_id, course_id)
  Why this is better:
  - All attributes depend on single PK → 2NF satisfied
  - Can add enrollment_id to other tables (e.g., regrade_request) for easier foreign key
  - Can track enrollment history (multiple enrollments of same student in same course)
  - Easier to update if candidate key changes
```

---

### 6. **Denormalization for Performance: None Applied Yet**

**Observation**: The schema does NOT include any deliberate denormalization.

**Why**:
- Query patterns are read-heavy (audit queries, reporting), not update-heavy.
- Foreign key joins are efficient for typical queries.
- If performance issues arise, can add indexed views or materialized aggregates (e.g., student_contest_summary).

**Example Query Without Denormalization**:
```sql
-- Fetch submission details with test results summary
SELECT 
  s.submission_id, 
  st.full_name, 
  p.problem_code,
  COUNT(tr.result_id) as test_count,
  SUM(CASE WHEN tr.result_status = 'Pass' THEN 1 ELSE 0 END) as passed_tests
FROM SUBMISSION s
JOIN STUDENT st ON s.student_id = st.student_id
JOIN PROBLEM p ON s.problem_id = p.problem_id
LEFT JOIN TEST_RESULT tr ON s.submission_id = tr.submission_id
GROUP BY s.submission_id, st.full_name, p.problem_code;
```
- Still efficient even without denormalization.

---

## Examples of Repeated or Redundant Data (Identified in Raw Data)

### Example 1: Duplicate Batch Entries
**Issue**: batch_code appears multiple times across students.

**Raw Data**:
```csv
students.csv:
student_id, roll_number, batch_id, ...
1, R001, 1
2, R002, 1
3, R003, 1
4, R004, 2
```

**Redundancy**: batch_id=1 refers to the same batch for students 1, 2, 3.

**Design Solution**: BATCH table normalizes batch into single row:
```sql
CREATE TABLE BATCH (
  batch_id INT PRIMARY KEY,
  batch_code VARCHAR(20) UNIQUE NOT NULL,
  program VARCHAR(50) NOT NULL,
  ...
);

-- Now students only store batch_id, not repeated batch details
CREATE TABLE STUDENT (
  student_id INT PRIMARY KEY,
  batch_id INT NOT NULL,
  FOREIGN KEY (batch_id) REFERENCES BATCH(batch_id),
  ...
);
```

**Result**: ✓ Redundancy eliminated; batch details stored once.

---

### Example 2: Test Case Points Repetition Across Test Results

**Observation**: Each TEST_RESULT stores awarded_points, which should be ≤ test_case.points.

**Raw Data**:
```csv
test_cases.csv:
test_case_id, problem_id, case_no, points
1, 5, 1, 10
2, 5, 2, 10

test_results.csv:
result_id, submission_id, test_case_id, awarded_points
1, 100, 1, 10
2, 100, 2, 8
```

**Potential Redundancy**: points from test_cases are implicitly repeated in test_results.

**Design Solution**: Store only awarded_points in TEST_RESULT; max points derived via JOIN:
```sql
SELECT tr.result_id, tr.awarded_points, tc.points as max_points
FROM TEST_RESULT tr
JOIN TEST_CASE tc ON tr.test_case_id = tc.test_case_id;
```

**Semantic Constraint**: `awarded_points ≤ test_case.points` enforced via application logic or CHECK constraint.

**Result**: ✓ No physical redundancy; max_points not duplicated.

---

### Example 3: Submission Score vs. Aggregated Test Results

**Observation**: SUBMISSION.score should equal the sum of TEST_RESULT.awarded_points.

**Question**: Is SUBMISSION.score redundant?

**Answer**: Partially, but **necessary for performance and atomicity**:
```
SUBMISSION.score = SUM(TEST_RESULT.awarded_points)
                    for all test results of that submission
```

**Why Keep It**:
1. **Performance**: Query for "submission score" is O(1) instead of O(N) aggregation.
2. **Atomicity**: score is recorded atomically when submission completes; test_results populated incrementally.
3. **Audit Trail**: Preserved score even if test_results are later corrected.

**Design Solution**:
```sql
-- Stored score (denormalized for performance)
ALTER TABLE SUBMISSION ADD COLUMN score INT;

-- Constraint: Validate consistency periodically via audit query
SELECT submission_id, score, SUM(awarded_points) as actual_score
FROM SUBMISSION s
LEFT JOIN TEST_RESULT tr ON s.submission_id = tr.submission_id
GROUP BY s.submission_id
HAVING score <> actual_score;
```

**Result**: ✓ Controlled denormalization for performance; validated regularly.

---

### Example 4: Enrollment Status Redundancy?

**Observation**: enrollment_status in ENROLLMENT might be implied by other fields.

**Question**: Is enrollment_status redundant?

```
ENROLLMENT:
- enrollment_status (Active, Completed, Dropped)
- final_grade (NULL or value)

-- Implied relationships:
- Active → final_grade is NULL
- Completed → final_grade is NOT NULL
- Dropped → final_grade is NULL
```

**Analysis**: NOT fully redundant because:
- Dropped ≠ Active even if both have NULL grade.
- Dropped may be different from "not yet graded".
- Status explicitly captures intent, avoiding NULL ambiguity.

**Design Solution**: Keep enrollment_status for clarity; validate consistency:
```sql
-- Validation rule:
SELECT * FROM ENROLLMENT
WHERE (enrollment_status = 'Completed' AND final_grade IS NULL)
   OR (enrollment_status IN ('Active', 'Dropped') AND final_grade IS NOT NULL);
```

**Result**: ✓ Not redundant; maintains semantic clarity.

---

### Example 5: Plagiarism Flags Self-Join

**Observation**: PLAGIARISM_FLAG links two submissions; the relationship appears twice.

**Raw Data**:
```csv
flag_id, submission_id, matched_submission_id, similarity_score
1, 100, 101, 85
2, 101, 100, 85  ← Appears to repeat the same relationship
```

**Question**: Is this redundancy?

**Answer**: Somewhat, but intentional for query performance.

**Design Rationale**:
- `(submission_id=100, matched=101)` and `(submission_id=101, matched=100)` are semantically the same (undirected edge).
- Storing both enables efficient queries: "Find all similar submissions to #100" without UNION.

**Alternative (Fully Normalized)**:
```sql
-- Store only once with constraint that ID1 < ID2
CREATE TABLE PLAGIARISM_FLAG (
  flag_id INT PRIMARY KEY,
  submission_id_1 INT NOT NULL,  -- smaller ID
  submission_id_2 INT NOT NULL,  -- larger ID
  similarity_score DECIMAL(5,2),
  CHECK (submission_id_1 < submission_id_2)
);
```

**Trade-off**:
- ✓ Avoids redundancy
- ✗ Queries require UNION to get all similar submissions

**Our Choice**: Accept minor redundancy for query performance.

```sql
-- With redundancy (current design):
SELECT * FROM PLAGIARISM_FLAG WHERE submission_id = 100;
-- Returns both (100, 101) and (101, 100)

-- Without redundancy (normalized):
SELECT * FROM PLAGIARISM_FLAG 
WHERE submission_id_1 = 100 OR submission_id_2 = 100;
-- More complex query
```

**Result**: ✓ Controlled redundancy; benefits outweigh costs.

---

## Normalization Summary Table

| Table | 1NF | 2NF | 3NF | BCNF | Notes |
|---|---|---|---|---|---|
| BATCH | ✓ | ✓ | ✓ | ✓ | All atomicity; simple PK; no transitive deps |
| COURSE | ✓ | ✓ | ✓ | ✓ | All atomicity; simple PK; no transitive deps |
| STUDENT | ✓ | ✓ | ✓ | ✓ | All atomicity; batch_id is FK, not transitive |
| PROBLEM | ✓ | ✓ | ✓ | ✓ | All atomicity; course_id is FK, not transitive |
| TEST_CASE | ✓ | ✓ | ✓ | ✓ | All atomicity; problem_id is FK, not transitive |
| CONTEST | ✓ | ✓ | ✓ | ✓ | All atomicity; course_id is FK, not transitive |
| ENROLLMENT | ✓ | ✓ | ✓ | ✓ | Surrogate PK; FKs don't cause transitive deps |
| SESSION | ✓ | ✓ | ✓ | ✓ | All atomicity; course_id is FK, not transitive |
| ATTENDANCE | ✓ | ✓ | ✓ | ✓ | Surrogate PK; FKs don't cause transitive deps |
| SUBMISSION | ✓ | ✓ | ✓ | ✓ | Atomicity; FKs valid; score is controlled denorm |
| TEST_RESULT | ✓ | ✓ | ✓ | ✓ | Surrogate PK; FKs don't cause transitive deps |
| REGRADE_REQUEST | ✓ | ✓ | ✓ | ✓ | All atomicity; FKs only |
| PLAGIARISM_FLAG | ✓ | ✓ | ✓ | ✓ | All atomicity; self-join OK; intentional redundancy |

---

## Boyce-Codd Normal Form (BCNF)

**Definition**: Every determinant is a candidate key.

**Status**: ✅ **ACHIEVED** for most tables.

**Analysis**:
- All tables have single-column PKs or clearly identified composite candidate keys.
- No non-PK columns that could serve as determinants.
- FK relationships do not violate BCNF (FKs reference candidate keys).

**Example**:
```
PROBLEM: (problem_id → problem_code, title, ...)
- problem_id is a candidate key ✓
- problem_code is also a candidate key, but depends on problem_id
- All determinants (problem_id, problem_code) are candidate keys ✓
- BCNF satisfied
```

---

## Conclusion

The CodeJudge relational schema achieves **3NF and BCNF** for all core tables:

1. ✅ **1NF**: All attributes atomic; no repeating groups.
2. ✅ **2NF**: All non-key attributes depend on entire PK; no partial dependencies.
3. ✅ **3NF**: No transitive dependencies; related data in separate tables.
4. ✅ **BCNF**: All determinants are candidate keys.

**Controlled Denormalization**:
- SUBMISSION.score stored for performance (validated periodically).
- PLAGIARISM_FLAG allows redundant edges for query efficiency.
- RAW_STUDENT_IMPORT is a staging table; denormalization acceptable.

**Result**: A well-structured, maintainable schema that minimizes anomalies while supporting efficient queries and data integrity audits.
