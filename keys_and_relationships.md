# Keys & Relationships: Entities, Keys, and Constraints

## Entity Identification

The CodeJudge system contains the following primary entities:

### 1. **BATCH**
**Purpose**: Represents academic cohorts/intakes  
**Primary Key**: batch_id  
**Candidate Keys**: batch_code (should be unique per program)  
**Natural Identifier**: Combination of batch_code + program  
**Attributes**: batch_code, program, start_date, end_date, batch_status

---

### 2. **COURSE**
**Purpose**: Course catalog  
**Primary Key**: course_id  
**Candidate Keys**: course_code (globally unique in practice)  
**Natural Identifier**: course_code  
**Attributes**: course_code, course_title, course_status, credit_hours  
**Constraint**: course_status must be one of: Active, Inactive, Archived

---

### 3. **STUDENT**
**Purpose**: Student master data  
**Primary Key**: student_id  
**Candidate Keys**:
  - roll_number (should be unique within a batch; not globally unique across batches)
  - email (globally unique identifier for institutional communication)
**Natural Identifier**: email (most stable globally unique key)  
**Attributes**: full_name, batch_id, admission_date, enrollment_status, graduation_year  
**Constraint**: enrollment_status must be one of: Active, Inactive, Graduated, Dropped

---

### 4. **PROBLEM**
**Purpose**: Programming problems/exercises  
**Primary Key**: problem_id  
**Candidate Keys**: problem_code (should be globally unique or unique per course)  
**Natural Identifier**: problem_code (if globally unique)  
**Attributes**: course_id, problem_code, title, difficulty, max_score, created_at, is_active  
**Constraint**: difficulty ∈ {Easy, Medium, Hard}; max_score ≥ 0

---

### 5. **TEST_CASE**
**Purpose**: Automated test cases for a problem  
**Primary Key**: test_case_id  
**Candidate Key**: (problem_id, case_no) — uniquely identifies a test case within a problem  
**Natural Identifier**: (problem_id, case_no)  
**Attributes**: input_label, expected_output_label, points, is_hidden  
**Constraint**: case_no should be sequential starting from 1 per problem; points ≥ 0

---

### 6. **CONTEST**
**Purpose**: Timed coding evaluations  
**Primary Key**: contest_id  
**Attributes**: course_id, contest_title, start_time, end_time, contest_status  
**Constraint**: start_time < end_time; contest_status ∈ {Scheduled, Active, Completed, Cancelled}

---

### 7. **CONTEST_PROBLEM**
**Purpose**: Mapping of problems to contests (many-to-many junction)  
**Primary Key**: Composite — (contest_id, problem_id)  
**Attributes**: problem_order (sequence in contest display)  
**Constraint**: Each (contest_id, problem_id) appears at most once

---

### 8. **ENROLLMENT**
**Purpose**: Student enrollment in courses  
**Primary Key**: enrollment_id (surrogate key for historical tracking)  
**Candidate Key**: (student_id, course_id) — identifies a unique enrollment  
**Natural Identifier**: (student_id, course_id)  
**Attributes**: enrolled_on, enrollment_status, final_grade  
**Constraint**: enrollment_status ∈ {Active, Completed, Dropped, Suspended}; final_grade may be NULL until completion; values in [0, 100]

---

### 9. **SESSION**
**Purpose**: Course delivery sessions (lectures, labs, tutorials)  
**Primary Key**: session_id  
**Attributes**: course_id, session_title, session_date, session_type  
**Constraint**: session_type ∈ {Lecture, Tutorial, Lab, Seminar, Practical}

---

### 10. **ATTENDANCE**
**Purpose**: Attendance records for sessions  
**Primary Key**: attendance_id (surrogate key)  
**Candidate Key**: (session_id, student_id) — uniquely identifies attendance for a session  
**Natural Identifier**: (session_id, student_id)  
**Attributes**: attendance_status, marked_at  
**Constraint**: attendance_status ∈ {Present, Absent, Late, Excused}

---

### 11. **SUBMISSION**
**Purpose**: Student code submissions  
**Primary Key**: submission_id  
**Attributes**: student_id, problem_id, contest_id, language, submitted_at, status, score, runtime_ms  
**Constraint**: status ∈ {Compilation Error, Runtime Error, Time Limit Exceeded, Wrong Answer, Accepted}  
**Composite Uniqueness**: (student_id, problem_id, submitted_at) should be nearly unique in practice (students solve same problem multiple times, so not a strict UK)  
**Nullable**: contest_id (NULL for practice submissions; populated for contest submissions)

---

### 12. **TEST_RESULT**
**Purpose**: Individual test case results for a submission  
**Primary Key**: result_id (surrogate key)  
**Candidate Key**: (submission_id, test_case_id) — uniquely identifies a test result  
**Natural Identifier**: (submission_id, test_case_id)  
**Attributes**: result_status, runtime_ms, memory_kb, awarded_points  
**Constraint**: result_status ∈ {Pass, Fail, Runtime Error, Time Limit Exceeded}  
**Semantic Constraint**: Sum of awarded_points across all test_results for a submission should equal submission.score

---

### 13. **REGRADE_REQUEST**
**Purpose**: Track requests for submission re-evaluation  
**Primary Key**: request_id  
**Attributes**: submission_id, student_id, requested_at, reason, request_status, resolved_at  
**Constraint**: request_status ∈ {Pending, In Review, Approved, Denied, Resolved}  
**Semantic Constraint**: resolved_at should be NULL if request_status is "Pending" or "In Review"

---

### 14. **PLAGIARISM_FLAG**
**Purpose**: Academic integrity monitoring  
**Primary Key**: flag_id  
**Attributes**: submission_id, matched_submission_id, similarity_score, flag_status, created_at  
**Constraint**: flag_status ∈ {Flagged, Under Review, Cleared, Confirmed Plagiarism}  
**Semantic Constraint**: similarity_score ∈ [0, 100]; submission_id ≠ matched_submission_id

---

### 15. **RAW_STUDENT_IMPORT**
**Purpose**: Staging table for bulk student imports  
**Primary Key**: raw_row_id (import sequence identifier)  
**Attributes**: roll_number, full_name, email, batch_code, admission_date, import_status, import_notes  
**Constraint**: import_status ∈ {Pending, Processed, Duplicate, Rejected}  
**Note**: This is a staging/temporary table; data is validated and then inserted into `students`

---

### 16. **OPERATION_REQUEST**
**Purpose**: Audit trail for sensitive data modifications  
**Primary Key**: operation_id  
**Attributes**: requested_by, operation_type, target_table, target_record_id, requested_at, reason, approval_status, executed_at  
**Constraint**: operation_type ∈ {INSERT, UPDATE, DELETE}; approval_status ∈ {Pending, Approved, Denied, Executed, Rolled Back}

---

## Relationship Diagram (Text Format)

```
┌─────────────────────────────────────────────────────────────────┐
│                        BATCH                                     │
│ PK: batch_id | UK: batch_code                                   │
│ batch_code, program, start_date, end_date, batch_status        │
└──────────────────┬──────────────────────────────────────────────┘
                   │ 1:N
                   │
                   ▼
        ┌──────────────────────┐
        │       STUDENT        │
        │ PK: student_id       │
        │ UK: email            │
        │ UK: (batch_id, roll) │
        └──────────┬───────────┘
                   │
         ┌─────────┴──────────┬─────────────────────┐
         │ 1:N                │ 1:N                 │ 1:N
         │                    │                     │
         ▼                    ▼                     ▼
    ┌──────────┐     ┌─────────────────┐    ┌──────────────┐
    │ENROLLMENT│     │   SUBMISSION    │    │  ATTENDANCE  │
    │(student, │     │ (student, prob) │    │(student,sess)│
    │ course)  │     └────────┬────────┘    └──────────────┘
    └──────────┘              │ 1:N
         │                    │
         │ 1:N                ▼
         │            ┌────────────────┐
         │            │  TEST_RESULT   │
         │            │ (subm, testC)  │
         │            └────────────────┘
         │
    ┌────▼─────────────┐
    │    COURSE        │
    │ PK: course_id    │
    │ UK: course_code  │
    └────┬────────┬────┘
         │ 1:N    │ 1:N
         │        │
         ▼        ▼
    ┌────────┐ ┌────────────┐
    │PROBLEM │ │  CONTEST   │
    │    ├───┼─────────────┤
    │    │   └────────┬────┘
    │    │            │ 1:N
    │    ▼            ▼
    │ ┌──────────┐ ┌─────────────────┐
    │ │TEST_CASE │ │CONTEST_PROBLEM  │
    │ │(prob,no) │ │(contest, prob)  │
    │ └──────────┘ └─────────────────┘
    │
    └─ SUBMISSION links to:
       - STUDENT (1:N, one submission per student per problem)
       - PROBLEM (1:N, one submission per problem)
       - CONTEST (0:1, nullable; only if contest submission)
       - TEST_RESULT (1:N, one test result per test case)
       - REGRADE_REQUEST (1:N, zero or more regrade requests)
       - PLAGIARISM_FLAG (1:N, zero or more plagiarism flags)

    SESSION (1:N) with COURSE
    ├─ ATTENDANCE (1:N, session + student)
    │
    REGRADE_REQUEST
    ├─ submission_id (1:N)
    ├─ student_id (1:N)
    │
    PLAGIARISM_FLAG
    ├─ submission_id (1:N)
    ├─ matched_submission_id (1:N, self-join)
    │
    RAW_STUDENT_IMPORT (staging, N:0 to STUDENT after processing)
    │
    OPERATION_REQUEST (audit log, independent)
```

---

## Functional Dependencies (FD) Analysis

### Primary Dependencies:

1. **BATCH**: batch_id → {batch_code, program, start_date, end_date, batch_status}

2. **COURSE**: course_id → {course_code, course_title, credit_hours, course_status}

3. **STUDENT**: student_id → {roll_number, full_name, email, batch_id, admission_date, enrollment_status, graduation_year}

4. **PROBLEM**: problem_id → {course_id, problem_code, title, difficulty, max_score, created_at, is_active}

5. **TEST_CASE**: test_case_id → {problem_id, case_no, input_label, expected_output_label, points, is_hidden}

6. **CONTEST**: contest_id → {course_id, contest_title, start_time, end_time, contest_status}

7. **ENROLLMENT**: enrollment_id → {student_id, course_id, enrolled_on, enrollment_status, final_grade}

8. **SESSION**: session_id → {course_id, session_title, session_date, session_type}

9. **ATTENDANCE**: attendance_id → {session_id, student_id, attendance_status, marked_at}

10. **SUBMISSION**: submission_id → {student_id, problem_id, contest_id, language, submitted_at, status, score, runtime_ms}

11. **TEST_RESULT**: result_id → {submission_id, test_case_id, result_status, runtime_ms, memory_kb, awarded_points}

---

## Referential Integrity Constraints

### Foreign Keys:

| Child Table | Parent Table | Child Column(s) | Parent Column(s) | Relationship |
|---|---|---|---|---|
| STUDENT | BATCH | batch_id | batch_id | Each student belongs to exactly one batch |
| ENROLLMENT | STUDENT | student_id | student_id | N:1 |
| ENROLLMENT | COURSE | course_id | course_id | N:1 |
| PROBLEM | COURSE | course_id | course_id | N:1 |
| TEST_CASE | PROBLEM | problem_id | problem_id | N:1 |
| CONTEST | COURSE | course_id | course_id | N:1 |
| CONTEST_PROBLEM | CONTEST | contest_id | contest_id | N:1 |
| CONTEST_PROBLEM | PROBLEM | problem_id | problem_id | N:1 |
| SESSION | COURSE | course_id | course_id | N:1 |
| ATTENDANCE | SESSION | session_id | session_id | N:1 |
| ATTENDANCE | STUDENT | student_id | student_id | N:1 |
| SUBMISSION | STUDENT | student_id | student_id | N:1 |
| SUBMISSION | PROBLEM | problem_id | problem_id | N:1 |
| SUBMISSION | CONTEST | contest_id | contest_id | 0:1 (nullable) |
| TEST_RESULT | SUBMISSION | submission_id | submission_id | N:1 |
| TEST_RESULT | TEST_CASE | test_case_id | test_case_id | N:1 |
| REGRADE_REQUEST | SUBMISSION | submission_id | submission_id | N:1 |
| REGRADE_REQUEST | STUDENT | student_id | student_id | N:1 |
| PLAGIARISM_FLAG | SUBMISSION | submission_id | submission_id | N:1 |
| PLAGIARISM_FLAG | SUBMISSION | matched_submission_id | submission_id | N:1 (self-join) |

---

## Unique Constraints (Beyond Primary Keys)

| Table | Columns | Scope | Rationale |
|---|---|---|---|
| BATCH | (batch_code, program) | Global | Code should be unique per program |
| COURSE | course_code | Global | Course codes are institutional identifiers |
| STUDENT | email | Global | Email is unique per institution |
| STUDENT | (batch_id, roll_number) | Per Batch | Roll numbers are unique within a batch |
| PROBLEM | problem_code | Global or per-course | Depends on whether codes are globally unique or per-course |
| TEST_CASE | (problem_id, case_no) | Per Problem | Sequential test case numbering per problem |
| CONTEST_PROBLEM | (contest_id, problem_id) | — | Each problem appears once per contest |
| ENROLLMENT | (student_id, course_id) | — | Student enrolls in course once (except dropped/re-enrolled) |
| SESSION | (course_id, session_date, session_type) | — | No duplicate sessions per course on same date/type |
| ATTENDANCE | (session_id, student_id) | — | Student attends session once |
| TEST_RESULT | (submission_id, test_case_id) | — | One test result per (submission, test case) |

---

## Constraints Summary

### Domain Constraints:

- **batch_status**: {Active, Inactive, Archived}
- **course_status**: {Active, Inactive, Archived}
- **enrollment_status**: {Active, Completed, Dropped, Suspended}
- **problem_difficulty**: {Easy, Medium, Hard}
- **session_type**: {Lecture, Tutorial, Lab, Seminar, Practical}
- **attendance_status**: {Present, Absent, Late, Excused}
- **submission_status**: {Compilation Error, Runtime Error, Time Limit Exceeded, Wrong Answer, Accepted}
- **test_result_status**: {Pass, Fail, Runtime Error, Time Limit Exceeded}
- **request_status** (regrade): {Pending, In Review, Approved, Denied, Resolved}
- **plagiarism_flag_status**: {Flagged, Under Review, Cleared, Confirmed Plagiarism}
- **operation_type**: {INSERT, UPDATE, DELETE}
- **approval_status**: {Pending, Approved, Denied, Executed, Rolled Back}
- **import_status**: {Pending, Processed, Duplicate, Rejected}

### Value Constraints:

- **max_score**: ≥ 0
- **credit_hours**: ≥ 0
- **points** (test_case): ≥ 0
- **similarity_score**: ∈ [0, 100]
- **runtime_ms**: ≥ 0
- **memory_kb**: ≥ 0
- **final_grade**: NULL or ∈ [0, 100]
- **score** (submission): ≤ sum of all test_case.points for the problem

---

## Relationship Cardinality Summary

| Relationship | Cardinality | Description |
|---|---|---|
| BATCH → STUDENT | 1:N | Each batch has many students |
| COURSE → ENROLLMENT | 1:N | Each course has many enrollments |
| STUDENT → ENROLLMENT | 1:N | Each student enrolls in many courses |
| COURSE → PROBLEM | 1:N | Each course has many problems |
| PROBLEM → TEST_CASE | 1:N | Each problem has many test cases |
| COURSE → SESSION | 1:N | Each course has many sessions |
| SESSION → ATTENDANCE | 1:N | Each session has many attendance records |
| STUDENT → ATTENDANCE | 1:N | Each student attends many sessions |
| COURSE → CONTEST | 1:N | Each course has many contests |
| CONTEST ⟷ PROBLEM | M:N | Many contests have many problems (via CONTEST_PROBLEM) |
| STUDENT → SUBMISSION | 1:N | Each student makes many submissions |
| PROBLEM → SUBMISSION | 1:N | Each problem receives many submissions |
| SUBMISSION → TEST_RESULT | 1:N | Each submission has many test results |
| SUBMISSION → REGRADE_REQUEST | 1:N | Each submission may have many regrade requests |
| SUBMISSION → PLAGIARISM_FLAG | 1:N | Each submission may be flagged multiple times |
