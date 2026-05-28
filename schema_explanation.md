# Schema Explanation: Raw Data & Understanding

## Overview
The CodeJudge dataset represents a comprehensive online coding-practice and evaluation platform. The platform tracks students, courses, programming problems, code submissions, test case execution, attendance, plagiarism detection, and administrative operations.

## Core Tables Explained

### Academic Structure

#### `batches`
Represents academic cohorts/batches (e.g., "Batch 2024", "Batch 2025").
- **batch_id**: Unique identifier for a batch
- **batch_code**: Human-readable code (e.g., "B2024")
- **program**: Program name (e.g., "CSE", "ECE")
- **start_date, end_date**: Batch duration
- **batch_status**: Active/Inactive status

**Interpretation**: Each student belongs to one batch, representing their academic cohort/intake year.

#### `courses`
Course catalog maintained by the department.
- **course_id**: Unique identifier
- **course_code**: Short code (e.g., "CS101")
- **course_title**: Full course name
- **credit_hours**: Academic credit value
- **course_status**: Active/Inactive status

**Interpretation**: Courses are offered independently; students enroll in specific courses via `enrollments`.

#### `students`
Master student registry.
- **student_id**: Unique identifier
- **roll_number**: Institutional roll number (expected unique per batch)
- **full_name**: Student name
- **email**: Contact email
- **batch_id**: References the student's batch
- **admission_date**: When student joined
- **enrollment_status**: Active/Inactive
- **graduation_year**: Expected graduation year

**Interpretation**: Students are grouped by batch; enrollment_status tracks whether they remain active in the program.

### Course Delivery & Learning

#### `enrollments`
Records student participation in specific courses.
- **enrollment_id**: Raw row identifier
- **student_id**: Which student
- **course_id**: Which course
- **enrolled_on**: Enrollment date
- **enrollment_status**: Active/Completed/Dropped
- **final_grade**: Final grade earned (may be NULL until completion)

**Interpretation**: Many-to-many relationship between students and courses. Each enrollment is unique per (student, course) pair.

#### `sessions`
Scheduled course sessions (lectures, tutorials, labs).
- **session_id**: Unique identifier
- **course_id**: Course this session belongs to
- **session_title**: Title (e.g., "Lecture 1: Intro", "Lab Session 3")
- **session_date**: When session occurs
- **session_type**: Type (Lecture, Tutorial, Lab, etc.)

**Interpretation**: Sessions are instances within a course. One course may have many sessions.

#### `attendance`
Records attendance for sessions.
- **attendance_id**: Raw row identifier
- **session_id**: Which session
- **student_id**: Which student
- **attendance_status**: Present/Absent/Late
- **marked_at**: When attendance was recorded

**Interpretation**: Tracks which students attended which sessions. Uniqueness expected on (session, student).

### Programming Problems & Evaluation

#### `problems`
Programming problems assigned to courses.
- **problem_id**: Unique identifier
- **course_id**: Associated course
- **problem_code**: Short code (e.g., "P001")
- **title**: Problem title
- **difficulty**: Level (Easy, Medium, Hard)
- **max_score**: Maximum score possible
- **created_at**: Creation timestamp
- **is_active**: Whether currently available

**Interpretation**: Problems are "question banks" tied to courses. Students solve problems through submissions.

#### `test_cases`
Test cases for automated evaluation of submissions.
- **test_case_id**: Unique identifier
- **problem_id**: Which problem
- **case_no**: Sequential number within problem
- **input_label**: Label/description of test input
- **expected_output_label**: Label/description of expected output
- **points**: Points awarded if test passes
- **is_hidden**: Whether hidden from students

**Interpretation**: Each problem has multiple test cases; submissions are tested against all cases.

#### `contests`
Coding contests/evaluations (timed or scheduled problem sets).
- **contest_id**: Unique identifier
- **course_id**: Associated course
- **contest_title**: Title
- **start_time, end_time**: Contest window
- **contest_status**: Active/Completed/Cancelled

**Interpretation**: Contests are scheduled evaluations; problems are included in contests via `contest_problems`.

#### `contest_problems`
Junction table: maps problems to contests.
- **contest_id**: Which contest
- **problem_id**: Which problem
- **problem_order**: Sequence in contest

**Interpretation**: Defines which problems appear in a contest and their order.

### Submission & Evaluation

#### `submissions`
Code submissions by students against problems.
- **submission_id**: Unique identifier
- **student_id**: Which student
- **problem_id**: Which problem
- **contest_id**: Contest (if part of one; may be NULL for practice submissions)
- **language**: Programming language used
- **submitted_at**: Submission timestamp
- **status**: Compilation/Execution status
- **score**: Total score earned
- **runtime_ms**: Execution time

**Interpretation**: Records all student code submissions. Submissions may be practice (contest_id = NULL) or during contests (contest_id populated).

#### `test_results`
Detailed test case results for each submission.
- **result_id**: Raw row identifier
- **submission_id**: Which submission being tested
- **test_case_id**: Which test case
- **result_status**: Pass/Fail/Error
- **runtime_ms**: Time taken for this test
- **memory_kb**: Memory used
- **awarded_points**: Points earned

**Interpretation**: For each submission, one row per test case. Aggregating test_results scores gives submission score.

### Administrative & Quality Assurance

#### `regrade_requests`
Student requests for re-evaluation of submissions.
- **request_id**: Unique identifier
- **submission_id**: Which submission to regrade
- **student_id**: Student requesting
- **requested_at**: Request timestamp
- **reason**: Why regrade requested
- **request_status**: Pending/Approved/Denied/Resolved
- **resolved_at**: When resolved

**Interpretation**: Tracks academic disputes and regrade workflow.

#### `plagiarism_flags`
Similarity detection between submissions.
- **flag_id**: Unique identifier
- **submission_id**: First submission
- **matched_submission_id**: Similar submission
- **similarity_score**: Percentage similarity (0-100)
- **flag_status**: Flagged/Cleared/Under Review
- **created_at**: Detection timestamp

**Interpretation**: Academic integrity monitoring; flags similar code submissions for manual review.

#### `raw_student_import`
Staging table for bulk student imports.
- **raw_row_id**: Import row identifier
- **roll_number**: Student roll number
- **full_name**: Name
- **email**: Email
- **batch_code**: Batch (not ID; matches batch.batch_code)
- **admission_date**: Admission date
- **import_status**: Processed/Pending/Rejected/Duplicate
- **import_notes**: Notes (e.g., missing fields, duplicates found)

**Interpretation**: Temporary staging for bulk imports before validation and insertion into `students`.

#### `operation_requests`
Administrative data-change requests.
- **operation_id**: Unique identifier
- **requested_by**: Who requested
- **operation_type**: UPDATE/DELETE/INSERT type
- **target_table**: Table to modify
- **target_record_id**: Record ID
- **requested_at**: Request timestamp
- **reason**: Business reason for change
- **approval_status**: Pending/Approved/Denied/Executed
- **executed_at**: When executed (if approved)

**Interpretation**: Audit trail for sensitive data modifications; enables change control and rollback analysis.

## Data Quality Observations

### Expected Issues & Quirks

1. **contest_id nullability in submissions**: Practice submissions have NULL contest_id; only contest submissions have values.

2. **final_grade nullability in enrollments**: Grade may be NULL until course completion.

3. **Potential duplicate roll numbers**: The dataset includes `raw_student_import` with flagged duplicates in `import_notes`; real `students` table may have duplicates across batches.

4. **Composite uniqueness candidates**:
   - `enrollments`: (student_id, course_id)
   - `test_cases`: (problem_id, case_no)
   - `contest_problems`: (contest_id, problem_id)
   - `test_results`: (submission_id, test_case_id)
   - `attendance`: (session_id, student_id)

5. **Referential integrity**: Some submissions may reference contest_id values not in `contests`, or student_id not in `students` due to data staging.

6. **Timestamp inconsistencies**: Submission times may postdate contest end times (clock skew, late submissions allowed, or data errors).

## Conceptual Model Summary

```
BATCH (Academic cohort)
  ├── STUDENT (belongs to batch)
  │   ├── ENROLLMENT (in courses)
  │   ├── SUBMISSION (code solutions)
  │   ├── REGRADE_REQUEST
  │   └── ATTENDANCE (at sessions)
  │
COURSE (Catalog)
  ├── ENROLLMENT (students enroll)
  ├── PROBLEM (practice problems)
  ├── CONTEST (evaluations)
  ├── SESSION (lectures, labs)
  │   └── ATTENDANCE
  │
PROBLEM (Programming exercises)
  ├── TEST_CASE (automated test cases)
  ├── SUBMISSION (student solutions)
  │   └── TEST_RESULT (per test case)
  └── CONTEST_PROBLEM (included in contests)
  
CONTEST (Scheduled evaluations)
  └── CONTEST_PROBLEM
      └── SUBMISSION (during contest)
      
SUBMISSION
  ├── TEST_RESULT (one per test case)
  └── REGRADE_REQUEST
  └── PLAGIARISM_FLAG

RAW_STUDENT_IMPORT (Staging for bulk import)
OPERATION_REQUEST (Audit log for changes)
```

## Design Observations for Relational Schema

1. **Natural Primary Keys**:
   - Batch, Course, Problem, Contest: IDs are natural primary keys (generated system IDs)
   - Student: student_id is PK; roll_number and email are candidate keys (with batch scope for roll_number)

2. **Foreign Keys**:
   - students.batch_id → batches.batch_id
   - enrollments.student_id → students.student_id
   - enrollments.course_id → courses.course_id
   - problems.course_id → courses.course_id
   - contests.course_id → courses.course_id
   - submissions.student_id → students.student_id
   - submissions.problem_id → problems.problem_id
   - test_results.submission_id → submissions.submission_id
   - test_results.test_case_id → test_cases.test_case_id

3. **Unique Constraints**:
   - courses.course_code (should be globally unique)
   - problems.problem_code (should be globally unique or per-course)
   - students.roll_number (unique per batch, or globally if roll numbers assigned uniquely)
   - students.email (globally unique)

4. **Staging vs. Production**:
   - raw_student_import is a staging table used for validation before insertion into students
   - operation_requests is an audit/change control table (not production business data)
