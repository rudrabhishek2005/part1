# Design Assumptions & Inferences

This document outlines the assumptions made during the relational schema design for the CodeJudge platform, based on the CSV raw data and assignment requirements.

---

## 1. Data Type Assumptions

### Numeric Types

**Assumption**: IDs are positive integers.
- **Rationale**: All `*_id` columns (batch_id, course_id, student_id, etc.) are assumed to be positive integers generated sequentially or by database systems.
- **Impact**: Defined as `INT PRIMARY KEY` in schema.

**Assumption**: Scores and points are non-negative integers.
- **Rationale**: Grades, scores, and test case points cannot be negative.
- **Constraints Applied**: `CHECK (score >= 0)`, `CHECK (points >= 0)`

**Assumption**: Grade values are between 0 and 100.
- **Rationale**: Academic grades are typically on a 0-100 scale or proportional.
- **Constraints Applied**: `CHECK (final_grade IS NULL OR (final_grade >= 0 AND final_grade <= 100))`

**Assumption**: Similarity scores for plagiarism detection are between 0 and 100 (percentage).
- **Rationale**: Similarity is expressed as a percentage match.
- **Constraints Applied**: `CHECK (similarity_score >= 0 AND similarity_score <= 100)`

**Assumption**: Runtime and memory metrics are non-negative.
- **Rationale**: Time (ms) and memory (KB) cannot be negative.
- **Constraints Applied**: `CHECK (runtime_ms >= 0)`, `CHECK (memory_kb >= 0)`

---

### String/Text Types

**Assumption**: Status fields are fixed-set enumerations.
- **Rationale**: batch_status, enrollment_status, submission_status, etc., represent state machines with limited valid values.
- **Constraints Applied**: CHECK constraints with IN clause (e.g., `CHECK (batch_status IN ('Active', 'Inactive', 'Archived'))`)

**Assumption**: Email addresses are globally unique identifiers.
- **Rationale**: Each student has a unique email for institutional communication.
- **Constraints Applied**: `email VARCHAR(100) NOT NULL UNIQUE`

**Assumption**: Roll numbers are unique within a batch but not globally unique.
- **Rationale**: Roll numbers are batch-specific institutional identifiers.
- **Constraints Applied**: `UNIQUE (batch_id, roll_number)`

**Assumption**: Course codes are globally unique.
- **Rationale**: Course codes like "CS101" or "MATH201" identify courses across all batches.
- **Constraints Applied**: `course_code VARCHAR(20) NOT NULL UNIQUE`

**Assumption**: Problem codes are globally unique (or unique per course).
- **Rationale**: Problems are authored uniquely or reused across years.
- **Constraints Applied**: `problem_code VARCHAR(20) NOT NULL UNIQUE`

---

### Date/Time Types

**Assumption**: All timestamps use a standard datetime format (DATETIME or TIMESTAMP).
- **Rationale**: Enables accurate sequencing of events (submission times, contest windows, session scheduling).
- **Examples**: submitted_at, created_at, marked_at, start_time, end_time

**Assumption**: Date ranges are valid (start_date < end_date, start_time < end_time).
- **Rationale**: Logical consistency for batch durations and contest windows.
- **Constraints Applied**: `CONSTRAINT batch_date_check CHECK (start_date < end_date)`

---

## 2. Semantic Assumptions

### Primary Key Selection

**Assumption**: System-generated surrogate keys (INT) are preferable to natural keys.
- **Rationale**: 
  - Stability: Natural keys may change (e.g., student email updated)
  - Efficiency: INT PKs are smaller and faster for joins
  - Flexibility: Surrogate PKs allow tracking of entity evolution
- **Implementation**: All tables use surrogate INT primary keys; candidate keys enforced via UNIQUE constraints

**Assumption**: Enrollment tracking requires a surrogate key.
- **Rationale**: 
  - Students may enroll, drop, and re-enroll in the same course
  - Surrogate key (enrollment_id) enables historical tracking
  - Candidate key (student_id, course_id) would break on re-enrollment
- **Implementation**: `enrollment_id INT PRIMARY KEY` with `UNIQUE (student_id, course_id)`

---

### Relationship Cardinalities

**Assumption**: One-to-many (1:N) relationships between students and submissions.
- **Rationale**: 
  - Each submission belongs to exactly one student
  - Each student submits many solutions
- **Implementation**: `SUBMISSION.student_id FOREIGN KEY REFERENCES STUDENT(student_id)`

**Assumption**: Contest submissions are optional (0:1 relationship with CONTEST).
- **Rationale**: 
  - Students make practice submissions (contest_id = NULL)
  - Students make contest submissions (contest_id populated)
- **Implementation**: `SUBMISSION.contest_id INT` without NOT NULL; nullable FK

**Assumption**: One-to-many relationship between contests and problems via junction table.
- **Rationale**: 
  - A contest includes multiple problems
  - A problem can be reused in multiple contests
  - Many-to-many (M:N) relationship
- **Implementation**: `CONTEST_PROBLEM` junction table with composite PK (contest_id, problem_id)

---

### Nullable Fields

**Assumption**: final_grade in ENROLLMENT is nullable.
- **Rationale**: 
  - Grades are assigned only after course completion
  - In-progress enrollments don't have grades yet
- **Semantics**: NULL means "not yet assigned"; 0 means "failing grade"

**Assumption**: contest_id in SUBMISSION is nullable.
- **Rationale**: 
  - Practice submissions exist outside contests
  - Only contest submissions have contest_id
- **Semantics**: NULL = practice submission; valued = contest submission

**Assumption**: runtime_ms and memory_kb in SUBMISSION may be NULL.
- **Rationale**: 
  - Compilation errors may not generate runtime metrics
  - Not all systems measure memory usage
- **Semantics**: NULL = metric not available or not applicable

**Assumption**: resolved_at in REGRADE_REQUEST is nullable.
- **Rationale**: 
  - Pending/In Review requests haven't been resolved yet
  - Resolved requests have non-NULL resolved_at
- **Semantics**: NULL = request pending; valued = request resolved

---

### Composite Candidate Keys

**Assumption**: (problem_id, case_no) uniquely identifies a test case within a problem.
- **Rationale**: 
  - Test cases are numbered sequentially within a problem
  - case_no=1, case_no=2, etc., are unique per problem
- **Implementation**: `UNIQUE (problem_id, case_no)`

**Assumption**: (session_id, student_id) uniquely identifies attendance.
- **Rationale**: 
  - A student attends a session at most once
  - No duplicate attendance records for same student in same session
- **Implementation**: `UNIQUE (session_id, student_id)`

**Assumption**: (submission_id, test_case_id) uniquely identifies a test result.
- **Rationale**: 
  - Each submission is tested exactly once against each test case
  - Running tests multiple times overwrites results (single result per pair)
- **Implementation**: `UNIQUE (submission_id, test_case_id)`

---

## 3. Behavioral Assumptions

### Contest Windows

**Assumption**: Contest submission times may exceed contest end times.
- **Rationale**: 
  - Late submissions are sometimes allowed by platforms
  - System clock skew may cause timestamp discrepancies
  - Data export may include backdated submissions
- **Design Decision**: No CHECK constraint on (submitted_at vs contest.end_time); validated via audit queries

---

### Regrade Workflow

**Assumption**: Regrade resolution follows a state machine.
- **Rationale**: 
  - Pending → In Review → Approved/Denied → Resolved
  - Tracks request lifecycle
- **Constraints**: `request_status IN ('Pending', 'In Review', 'Approved', 'Denied', 'Resolved')`

**Assumption**: Resolved regrade requests have a resolved_at timestamp.
- **Rationale**: 
  - Audit trail for when resolution occurred
  - Distinguishes pending vs. completed requests
- **Semantics**: `resolved_at IS NULL` ⟺ `request_status NOT IN ('Resolved')`

---

### Test Result Aggregation

**Assumption**: A submission's total score equals the sum of test case points earned.
- **Rationale**: 
  - Score is deterministic based on test results
  - Enables validation and consistency checks
- **Design Decision**: Store score in SUBMISSION for performance; validate via audit view `VW_SUBMISSION_SCORE_CHECK`

**Assumption**: Test results are accumulated as tests run.
- **Rationale**: 
  - Tests run sequentially or in parallel
  - Results inserted incrementally
  - Final submission score is atomic snapshot
- **Implementation**: Foreign key from TEST_RESULT to SUBMISSION ensures referential integrity

---

### Plagiarism Detection

**Assumption**: Plagiarism flags represent directed similarity (submission A similar to B, B similar to A stored separately).
- **Rationale**: 
  - Supports efficient queries ("find submissions similar to X")
  - Reflects platform's bidirectional comparison logic
- **Design Decision**: Accept intentional redundancy; store both (A→B) and (B→A)

**Assumption**: Plagiarism comparison is reflexivity-free (submission_id ≠ matched_submission_id).
- **Rationale**: 
  - A submission cannot be plagiarized from itself
  - Eliminates meaningless self-matches
- **Constraint Applied**: `CHECK (submission_id != matched_submission_id)`

---

## 4. Data Quality Assumptions

### Raw Student Import Staging

**Assumption**: raw_student_import is a staging table for validation.
- **Rationale**: 
  - Raw CSV imports may contain errors, duplicates, incomplete records
  - Staging enables data cleansing before insertion into production STUDENT table
- **Workflow**: Import CSV → validate in raw table → identify duplicates → insert into STUDENT

**Assumption**: import_notes tracks validation results.
- **Rationale**: 
  - Documents why records were rejected (missing email, invalid batch_code, duplicate roll)
  - Enables operators to fix and re-import
- **Semantics**: import_notes may contain error messages, suggested corrections, or manual notes

---

### Referential Integrity

**Assumption**: Foreign keys should be enforced at the database level.
- **Rationale**: 
  - Prevents orphaned records
  - Ensures data consistency
  - Validates related entities exist
- **Implementation**: FOREIGN KEY constraints on all *_id FK columns

**Assumption**: Cascading deletes are not applied.
- **Rationale**: 
  - Auditing requires historical data to persist
  - Deleting a course should NOT auto-delete enrollments
  - Deleting a student should NOT auto-delete submissions
- **Design Decision**: ON DELETE RESTRICT (default); require explicit cleanup

---

### Timestamps

**Assumption**: All timestamps are recorded in UTC or system time zone.
- **Rationale**: 
  - Ensures consistency across platform
  - Supports audit trails
- **Note**: Specific timezone not enforced in schema; handled by application layer

**Assumption**: Submitted_at is recorded by the server, not client.
- **Rationale**: 
  - Prevents client-side timestamp manipulation
  - Ensures fairness in contest deadlines
- **Implication**: Submission time is authoritative; client time may differ

---

## 5. Business Logic Assumptions

### Grade Assignment

**Assumption**: Grades in ENROLLMENT are assigned after course completion.
- **Rationale**: 
  - In-progress courses have NULL grades
  - Only completed/evaluated courses have grades
- **Validation**: Query for inconsistencies: `WHERE enrollment_status = 'Active' AND final_grade IS NOT NULL`

---

### Batch Lifecycle

**Assumption**: A batch moves through states: Active → Inactive → Archived.
- **Rationale**: 
  - Active batches are ongoing
  - Inactive batches have completed but records retained
  - Archived batches are historical
- **Constraint**: `batch_status IN ('Active', 'Inactive', 'Archived')`

---

### Attendance Tracking

**Assumption**: Attendance is recorded per session, per student.
- **Rationale**: 
  - Allows tracking of course engagement
  - Supports academic probation decisions
- **Cardinality**: One attendance record per (session, student) pair; multiple sessions per course

---

### Problem Difficulty

**Assumption**: Difficulty levels are discrete: Easy, Medium, Hard.
- **Rationale**: 
  - Categories for problem organization and filtering
  - Influences contest problem selection
- **Constraint**: `difficulty IN ('Easy', 'Medium', 'Hard')`

---

### Operation Requests

**Assumption**: Operation requests are approved before execution.
- **Rationale**: 
  - Change control prevents accidental data modifications
  - Audit trail records all changes
- **Workflow**: Request created → reviewed → approved/denied → executed → recorded

---

## 6. Query Pattern Assumptions

### Common Use Cases

**Assumption 1: Student Progress Tracking**
- Query: "Show all submissions by student X for course Y"
- Design Support: FK from SUBMISSION to STUDENT; JOIN on course via PROBLEM

**Assumption 2: Contest Performance Analysis**
- Query: "Rank students by score in contest Z"
- Design Support: SUBMISSION links to CONTEST; aggregate score via TEST_RESULT

**Assumption 3: Test Case Verification**
- Query: "Did submission X pass test case Y?"
- Design Support: Direct FK from TEST_RESULT to SUBMISSION and TEST_CASE

**Assumption 4: Plagiarism Alerts**
- Query: "Find all submissions with similarity > 80%"
- Design Support: PLAGIARISM_FLAG with similarity_score column; indexes on submission_id

**Assumption 5: Attendance Reports**
- Query: "Attendance summary by course and student"
- Design Support: VIEW `VW_STUDENT_ATTENDANCE_SUMMARY` pre-joins ATTENDANCE, SESSION, COURSE, STUDENT

---

## 7. Assumptions NOT Made (Relaxed Constraints)

### Assumption NOT 1: Timestamps Cannot Be Tampered

- **Why**: Data is imported from CSV exports; modification dates may be inaccurate.
- **Mitigation**: Audit query validation; manual review of outliers.

### Assumption NOT 2: Roll Numbers Are Globally Unique

- **Why**: Roll numbers are batch-specific; different batches may reuse numbers.
- **Implementation**: Composite UK on (batch_id, roll_number).

### Assumption NOT 3: All Submissions Complete Evaluation

- **Why**: Some submissions may be stuck (timeout, crash) without test results.
- **Mitigation**: Audit query checks for orphaned submissions; periodic cleanup jobs.

### Assumption NOT 4: Contest Problems Are Always in Chronological Order

- **Why**: problem_order is explicit; contests may reorder problems.
- **Implementation**: CONTEST_PROBLEM stores problem_order separately.

---

## 8. Trade-offs & Design Decisions

### Trade-off 1: Surrogate vs. Natural Keys
- **Choice**: Surrogate INT PKs with natural keys as UNIQUE constraints.
- **Benefit**: Stability, performance, flexibility.
- **Cost**: Extra column, slight overhead in queries (but mitigated by indexes).

### Trade-off 2: Stored Score vs. Computed Score
- **Choice**: Store score in SUBMISSION; validate with audit view.
- **Benefit**: O(1) query performance for submission leaderboards.
- **Cost**: Risk of inconsistency if not validated regularly.
- **Mitigation**: VW_SUBMISSION_SCORE_CHECK view detects mismatches.

### Trade-off 3: Plagiarism Flag Redundancy
- **Choice**: Store (A→B) and (B→A) separately.
- **Benefit**: Simpler queries; no UNION needed.
- **Cost**: 2x storage for relationship.
- **Mitigation**: Index on submission_id enables efficient filtering.

### Trade-off 4: Nullable contest_id vs. Separate Tables
- **Choice**: Single SUBMISSION table with nullable contest_id.
- **Benefit**: Simpler schema; avoids UNION in queries.
- **Cost**: Nullable column; less explicit data model.
- **Mitigation**: CHECK constraints and audit queries enforce semantics.

---

## 9. Validation Queries

### Verify Score Consistency
```sql
SELECT submission_id, score, SUM(awarded_points) as calculated
FROM SUBMISSION s
LEFT JOIN TEST_RESULT tr ON s.submission_id = tr.submission_id
GROUP BY s.submission_id
HAVING score <> COALESCE(SUM(awarded_points), 0);
```

### Detect Late Submissions
```sql
SELECT s.submission_id, s.submitted_at, c.end_time
FROM SUBMISSION s
JOIN CONTEST c ON s.contest_id = c.contest_id
WHERE s.submitted_at > c.end_time;
```

### Find Incomplete Evaluations
```sql
SELECT s.submission_id, COUNT(DISTINCT tc.test_case_id) as expected_tests,
       COUNT(DISTINCT tr.test_case_id) as actual_tests
FROM SUBMISSION s
JOIN PROBLEM p ON s.problem_id = p.problem_id
JOIN TEST_CASE tc ON p.problem_id = tc.problem_id
LEFT JOIN TEST_RESULT tr ON s.submission_id = tr.submission_id
GROUP BY s.submission_id
HAVING expected_tests <> actual_tests;
```

### Detect Plagiarism Self-Matches
```sql
SELECT * FROM PLAGIARISM_FLAG
WHERE submission_id = matched_submission_id;
```

---

## Summary

The relational schema is designed based on:
1. **Type Safety**: Strong typing for IDs, scores, timestamps
2. **Integrity**: FK constraints, CHECK constraints, UNIQUE constraints
3. **Normalization**: 3NF/BCNF schema eliminates anomalies
4. **Flexibility**: Nullable fields for optional relationships; surrogate keys for stability
5. **Performance**: Indexed columns, materialized views for common queries
6. **Auditability**: Operation tracking, regrade workflows, plagiarism detection
7. **Data Quality**: Staging table for imports; validation views for consistency

All assumptions are documented here and should be validated during data load and ongoing audit processes.
