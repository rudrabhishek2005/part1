-- ============================================================================
-- CodeJudge SQL & DBMS Schema v2
-- Relational Database Design for SQL/DBMS Assignment - Part 1
-- ============================================================================
-- This schema implements a normalized relational design for the CodeJudge
-- platform, supporting data integrity, efficient queries, and comprehensive
-- audit trails.
-- ============================================================================

-- ============================================================================
-- 1. BATCH TABLE
-- ============================================================================
CREATE TABLE BATCH (
    batch_id INT PRIMARY KEY,
    batch_code VARCHAR(20) NOT NULL UNIQUE,
    program VARCHAR(50) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    batch_status VARCHAR(20) NOT NULL DEFAULT 'Active'
        CHECK (batch_status IN ('Active', 'Inactive', 'Archived')),
    CONSTRAINT batch_date_check CHECK (start_date < end_date)
);

-- ============================================================================
-- 2. COURSE TABLE
-- ============================================================================
CREATE TABLE COURSE (
    course_id INT PRIMARY KEY,
    course_code VARCHAR(20) NOT NULL UNIQUE,
    course_title VARCHAR(100) NOT NULL,
    course_status VARCHAR(20) NOT NULL DEFAULT 'Active'
        CHECK (course_status IN ('Active', 'Inactive', 'Archived')),
    credit_hours DECIMAL(3,1) NOT NULL 
        CHECK (credit_hours >= 0),
    CONSTRAINT course_code_format CHECK (course_code LIKE '[A-Z]%')
);

-- ============================================================================
-- 3. STUDENT TABLE
-- ============================================================================
CREATE TABLE STUDENT (
    student_id INT PRIMARY KEY,
    roll_number VARCHAR(20) NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    batch_id INT NOT NULL,
    admission_date DATE NOT NULL,
    enrollment_status VARCHAR(20) NOT NULL DEFAULT 'Active'
        CHECK (enrollment_status IN ('Active', 'Inactive', 'Graduated', 'Dropped')),
    graduation_year INT,
    FOREIGN KEY (batch_id) REFERENCES BATCH(batch_id),
    UNIQUE (batch_id, roll_number)
);

-- ============================================================================
-- 4. ENROLLMENT TABLE
-- ============================================================================
CREATE TABLE ENROLLMENT (
    enrollment_id INT PRIMARY KEY,
    student_id INT NOT NULL,
    course_id INT NOT NULL,
    enrolled_on DATE NOT NULL,
    enrollment_status VARCHAR(20) NOT NULL DEFAULT 'Active'
        CHECK (enrollment_status IN ('Active', 'Completed', 'Dropped', 'Suspended')),
    final_grade DECIMAL(5,2)
        CHECK (final_grade IS NULL OR (final_grade >= 0 AND final_grade <= 100)),
    FOREIGN KEY (student_id) REFERENCES STUDENT(student_id),
    FOREIGN KEY (course_id) REFERENCES COURSE(course_id),
    UNIQUE (student_id, course_id)
);

-- ============================================================================
-- 5. PROBLEM TABLE
-- ============================================================================
CREATE TABLE PROBLEM (
    problem_id INT PRIMARY KEY,
    course_id INT NOT NULL,
    problem_code VARCHAR(20) NOT NULL UNIQUE,
    title VARCHAR(200) NOT NULL,
    difficulty VARCHAR(20) NOT NULL
        CHECK (difficulty IN ('Easy', 'Medium', 'Hard')),
    max_score INT NOT NULL 
        CHECK (max_score > 0),
    created_at DATETIME NOT NULL,
    is_active BOOLEAN DEFAULT 1,
    FOREIGN KEY (course_id) REFERENCES COURSE(course_id)
);

-- ============================================================================
-- 6. TEST_CASE TABLE
-- ============================================================================
CREATE TABLE TEST_CASE (
    test_case_id INT PRIMARY KEY,
    problem_id INT NOT NULL,
    case_no INT NOT NULL,
    input_label VARCHAR(200),
    expected_output_label VARCHAR(200),
    points INT NOT NULL 
        CHECK (points >= 0),
    is_hidden BOOLEAN DEFAULT 0,
    FOREIGN KEY (problem_id) REFERENCES PROBLEM(problem_id),
    UNIQUE (problem_id, case_no)
);

-- ============================================================================
-- 7. CONTEST TABLE
-- ============================================================================
CREATE TABLE CONTEST (
    contest_id INT PRIMARY KEY,
    course_id INT NOT NULL,
    contest_title VARCHAR(200) NOT NULL,
    start_time DATETIME NOT NULL,
    end_time DATETIME NOT NULL,
    contest_status VARCHAR(20) NOT NULL DEFAULT 'Scheduled'
        CHECK (contest_status IN ('Scheduled', 'Active', 'Completed', 'Cancelled')),
    FOREIGN KEY (course_id) REFERENCES COURSE(course_id),
    CONSTRAINT contest_time_check CHECK (start_time < end_time)
);

-- ============================================================================
-- 8. CONTEST_PROBLEM TABLE (Junction Table)
-- ============================================================================
CREATE TABLE CONTEST_PROBLEM (
    contest_id INT NOT NULL,
    problem_id INT NOT NULL,
    problem_order INT NOT NULL,
    PRIMARY KEY (contest_id, problem_id),
    FOREIGN KEY (contest_id) REFERENCES CONTEST(contest_id),
    FOREIGN KEY (problem_id) REFERENCES PROBLEM(problem_id)
);

-- ============================================================================
-- 9. SESSION TABLE
-- ============================================================================
CREATE TABLE SESSION (
    session_id INT PRIMARY KEY,
    course_id INT NOT NULL,
    session_title VARCHAR(200) NOT NULL,
    session_date DATE NOT NULL,
    session_type VARCHAR(20) NOT NULL
        CHECK (session_type IN ('Lecture', 'Tutorial', 'Lab', 'Seminar', 'Practical')),
    FOREIGN KEY (course_id) REFERENCES COURSE(course_id)
);

-- ============================================================================
-- 10. ATTENDANCE TABLE
-- ============================================================================
CREATE TABLE ATTENDANCE (
    attendance_id INT PRIMARY KEY,
    session_id INT NOT NULL,
    student_id INT NOT NULL,
    attendance_status VARCHAR(20) NOT NULL
        CHECK (attendance_status IN ('Present', 'Absent', 'Late', 'Excused')),
    marked_at DATETIME NOT NULL,
    FOREIGN KEY (session_id) REFERENCES SESSION(session_id),
    FOREIGN KEY (student_id) REFERENCES STUDENT(student_id),
    UNIQUE (session_id, student_id)
);

-- ============================================================================
-- 11. SUBMISSION TABLE
-- ============================================================================
CREATE TABLE SUBMISSION (
    submission_id INT PRIMARY KEY,
    student_id INT NOT NULL,
    problem_id INT NOT NULL,
    contest_id INT,
    language VARCHAR(20) NOT NULL,
    submitted_at DATETIME NOT NULL,
    status VARCHAR(50) NOT NULL
        CHECK (status IN ('Compilation Error', 'Runtime Error', 'Time Limit Exceeded', 'Wrong Answer', 'Accepted')),
    score INT NOT NULL DEFAULT 0
        CHECK (score >= 0),
    runtime_ms INT 
        CHECK (runtime_ms IS NULL OR runtime_ms >= 0),
    FOREIGN KEY (student_id) REFERENCES STUDENT(student_id),
    FOREIGN KEY (problem_id) REFERENCES PROBLEM(problem_id),
    FOREIGN KEY (contest_id) REFERENCES CONTEST(contest_id)
);

-- ============================================================================
-- 12. TEST_RESULT TABLE
-- ============================================================================
CREATE TABLE TEST_RESULT (
    result_id INT PRIMARY KEY,
    submission_id INT NOT NULL,
    test_case_id INT NOT NULL,
    result_status VARCHAR(50) NOT NULL
        CHECK (result_status IN ('Pass', 'Fail', 'Runtime Error', 'Time Limit Exceeded')),
    runtime_ms INT 
        CHECK (runtime_ms IS NULL OR runtime_ms >= 0),
    memory_kb INT 
        CHECK (memory_kb IS NULL OR memory_kb >= 0),
    awarded_points INT NOT NULL DEFAULT 0
        CHECK (awarded_points >= 0),
    FOREIGN KEY (submission_id) REFERENCES SUBMISSION(submission_id),
    FOREIGN KEY (test_case_id) REFERENCES TEST_CASE(test_case_id),
    UNIQUE (submission_id, test_case_id)
);

-- ============================================================================
-- 13. REGRADE_REQUEST TABLE
-- ============================================================================
CREATE TABLE REGRADE_REQUEST (
    request_id INT PRIMARY KEY,
    submission_id INT NOT NULL,
    student_id INT NOT NULL,
    requested_at DATETIME NOT NULL,
    reason TEXT,
    request_status VARCHAR(20) NOT NULL DEFAULT 'Pending'
        CHECK (request_status IN ('Pending', 'In Review', 'Approved', 'Denied', 'Resolved')),
    resolved_at DATETIME,
    FOREIGN KEY (submission_id) REFERENCES SUBMISSION(submission_id),
    FOREIGN KEY (student_id) REFERENCES STUDENT(student_id)
);

-- ============================================================================
-- 14. PLAGIARISM_FLAG TABLE
-- ============================================================================
CREATE TABLE PLAGIARISM_FLAG (
    flag_id INT PRIMARY KEY,
    submission_id INT NOT NULL,
    matched_submission_id INT NOT NULL,
    similarity_score DECIMAL(5,2) NOT NULL
        CHECK (similarity_score >= 0 AND similarity_score <= 100),
    flag_status VARCHAR(30) NOT NULL DEFAULT 'Flagged'
        CHECK (flag_status IN ('Flagged', 'Under Review', 'Cleared', 'Confirmed Plagiarism')),
    created_at DATETIME NOT NULL,
    FOREIGN KEY (submission_id) REFERENCES SUBMISSION(submission_id),
    FOREIGN KEY (matched_submission_id) REFERENCES SUBMISSION(submission_id),
    CONSTRAINT no_self_match CHECK (submission_id != matched_submission_id)
);

-- ============================================================================
-- 15. RAW_STUDENT_IMPORT TABLE (Staging Table)
-- ============================================================================
CREATE TABLE RAW_STUDENT_IMPORT (
    raw_row_id INT PRIMARY KEY,
    roll_number VARCHAR(20),
    full_name VARCHAR(100),
    email VARCHAR(100),
    batch_code VARCHAR(20),
    admission_date DATE,
    import_status VARCHAR(20) NOT NULL DEFAULT 'Pending'
        CHECK (import_status IN ('Pending', 'Processed', 'Duplicate', 'Rejected')),
    import_notes TEXT
);

-- ============================================================================
-- 16. OPERATION_REQUEST TABLE (Audit Log)
-- ============================================================================
CREATE TABLE OPERATION_REQUEST (
    operation_id INT PRIMARY KEY,
    requested_by VARCHAR(100) NOT NULL,
    operation_type VARCHAR(20) NOT NULL
        CHECK (operation_type IN ('INSERT', 'UPDATE', 'DELETE')),
    target_table VARCHAR(100) NOT NULL,
    target_record_id INT,
    requested_at DATETIME NOT NULL,
    reason TEXT,
    approval_status VARCHAR(20) NOT NULL DEFAULT 'Pending'
        CHECK (approval_status IN ('Pending', 'Approved', 'Denied', 'Executed', 'Rolled Back')),
    executed_at DATETIME
);

-- ============================================================================
-- INDEXES FOR PERFORMANCE OPTIMIZATION
-- ============================================================================

-- Students by batch
CREATE INDEX idx_student_batch ON STUDENT(batch_id);

-- Enrollments by student and course
CREATE INDEX idx_enrollment_student ON ENROLLMENT(student_id);
CREATE INDEX idx_enrollment_course ON ENROLLMENT(course_id);

-- Problems by course
CREATE INDEX idx_problem_course ON PROBLEM(course_id);

-- Test cases by problem
CREATE INDEX idx_testcase_problem ON TEST_CASE(problem_id);

-- Contests by course
CREATE INDEX idx_contest_course ON CONTEST(course_id);

-- Sessions by course
CREATE INDEX idx_session_course ON SESSION(course_id);

-- Attendance by session and student
CREATE INDEX idx_attendance_session ON ATTENDANCE(session_id);
CREATE INDEX idx_attendance_student ON ATTENDANCE(student_id);

-- Submissions by student and problem
CREATE INDEX idx_submission_student ON SUBMISSION(student_id);
CREATE INDEX idx_submission_problem ON SUBMISSION(problem_id);
CREATE INDEX idx_submission_contest ON SUBMISSION(contest_id);
CREATE INDEX idx_submission_timestamp ON SUBMISSION(submitted_at);

-- Test results by submission and test case
CREATE INDEX idx_testresult_submission ON TEST_RESULT(submission_id);
CREATE INDEX idx_testresult_testcase ON TEST_RESULT(test_case_id);

-- Regrade requests by submission and student
CREATE INDEX idx_regrade_submission ON REGRADE_REQUEST(submission_id);
CREATE INDEX idx_regrade_student ON REGRADE_REQUEST(student_id);
CREATE INDEX idx_regrade_status ON REGRADE_REQUEST(request_status);

-- Plagiarism flags by submission
CREATE INDEX idx_plagiarism_submission ON PLAGIARISM_FLAG(submission_id);
CREATE INDEX idx_plagiarism_matched ON PLAGIARISM_FLAG(matched_submission_id);

-- Raw student import by status
CREATE INDEX idx_raw_import_status ON RAW_STUDENT_IMPORT(import_status);
CREATE INDEX idx_raw_import_email ON RAW_STUDENT_IMPORT(email);

-- Operation requests by status
CREATE INDEX idx_operation_status ON OPERATION_REQUEST(approval_status);

-- ============================================================================
-- VIEWS FOR COMMON QUERIES
-- ============================================================================

-- Submission summary with all details
CREATE VIEW VW_SUBMISSION_DETAIL AS
SELECT 
    s.submission_id,
    s.submitted_at,
    st.student_id,
    st.full_name,
    st.email,
    st.roll_number,
    p.problem_id,
    p.problem_code,
    p.title as problem_title,
    p.difficulty,
    p.max_score,
    c.course_id,
    c.course_code,
    c.course_title,
    con.contest_id,
    con.contest_title,
    s.language,
    s.status,
    s.score,
    s.runtime_ms
FROM SUBMISSION s
JOIN STUDENT st ON s.student_id = st.student_id
JOIN PROBLEM p ON s.problem_id = p.problem_id
JOIN COURSE c ON p.course_id = c.course_id
LEFT JOIN CONTEST con ON s.contest_id = con.contest_id;

-- Test results with case and submission details
CREATE VIEW VW_TEST_RESULT_DETAIL AS
SELECT 
    tr.result_id,
    tr.submission_id,
    tr.result_status,
    tr.awarded_points,
    tr.runtime_ms,
    tr.memory_kb,
    tc.test_case_id,
    tc.case_no,
    tc.points as max_points,
    tc.is_hidden,
    p.problem_id,
    p.problem_code
FROM TEST_RESULT tr
JOIN TEST_CASE tc ON tr.test_case_id = tc.test_case_id
JOIN PROBLEM p ON tc.problem_id = p.problem_id;

-- Student enrollment summary
CREATE VIEW VW_STUDENT_ENROLLMENT AS
SELECT 
    st.student_id,
    st.full_name,
    st.email,
    st.roll_number,
    st.batch_id,
    c.course_id,
    c.course_code,
    c.course_title,
    e.enrollment_id,
    e.enrolled_on,
    e.enrollment_status,
    e.final_grade
FROM STUDENT st
JOIN ENROLLMENT e ON st.student_id = e.student_id
JOIN COURSE c ON e.course_id = c.course_id;

-- Submission score consistency check
CREATE VIEW VW_SUBMISSION_SCORE_CHECK AS
SELECT 
    s.submission_id,
    s.student_id,
    s.score as recorded_score,
    COALESCE(SUM(tr.awarded_points), 0) as calculated_score,
    CASE 
        WHEN s.score = COALESCE(SUM(tr.awarded_points), 0) THEN 'OK'
        ELSE 'MISMATCH'
    END as score_status
FROM SUBMISSION s
LEFT JOIN TEST_RESULT tr ON s.submission_id = tr.submission_id
GROUP BY s.submission_id, s.student_id, s.score;

-- Student attendance summary
CREATE VIEW VW_STUDENT_ATTENDANCE_SUMMARY AS
SELECT 
    st.student_id,
    st.full_name,
    c.course_id,
    c.course_code,
    COUNT(DISTINCT a.attendance_id) as total_sessions,
    SUM(CASE WHEN a.attendance_status = 'Present' THEN 1 ELSE 0 END) as attended,
    SUM(CASE WHEN a.attendance_status = 'Absent' THEN 1 ELSE 0 END) as absent,
    SUM(CASE WHEN a.attendance_status = 'Late' THEN 1 ELSE 0 END) as late,
    SUM(CASE WHEN a.attendance_status = 'Excused' THEN 1 ELSE 0 END) as excused
FROM STUDENT st
JOIN SESSION s ON s.course_id IN (
    SELECT course_id FROM COURSE
)
LEFT JOIN ATTENDANCE a ON s.session_id = a.session_id AND st.student_id = a.student_id
JOIN COURSE c ON s.course_id = c.course_id
GROUP BY st.student_id, st.full_name, c.course_id, c.course_code;

-- ============================================================================
-- END OF SCHEMA
-- ============================================================================
