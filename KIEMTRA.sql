CREATE DATABASE management_student_db;
USE management_student_db;

CREATE TABLE departments (
	dept_id VARCHAR(5) PRIMARY KEY,
    dept_name VARCHAR(50) NOT NULL
 );
 
 CREATE TABLE Student (
    StudentID VARCHAR(6) PRIMARY KEY,
    FullName VARCHAR(50),
    Gender VARCHAR(10),
    BirthDate DATE,
    DeptID VARCHAR(5),
    FOREIGN KEY (DeptID) REFERENCES departments(dept_id)
);

-- 3. Bảng MonHoc
CREATE TABLE Course (
    CourseID VARCHAR(6) PRIMARY KEY,
    CourseName VARCHAR(50),
    Credits INT
);

INSERT INTO Course 
VALUES 
('BC001','Triết Học',5),
('BC002','Kinh tế vi mô',3),
('BC003','Python Pro',7),
('BC004','Tư duy phản biện',10);

-- 4. Bảng DangKy
CREATE TABLE Enrollment (
    StudentID VARCHAR(6),
    CourseID VARCHAR(6),
    Score DECIMAL(4,2), 
    PRIMARY KEY (StudentID, CourseID),
    FOREIGN KEY (StudentID) REFERENCES Student(StudentID),
    FOREIGN KEY (CourseID) REFERENCES Course(CourseID)
);

INSERT INTO Enrollment 
VALUES
('S00001','BC001',8.5),
('S00002','BC002',3.5),
('S00003','BC003',5.5),
('S00008','BC004',6.5);

-- Chèn dữ liệu mẫu
INSERT INTO departments VALUES
('IT','Information Technology'),
('BA','Business Administration'),
('ACC','Accounting');

INSERT INTO Student VALUES
('S00001','Nguyen An','Male','2003-05-10','IT'),
('S00002','Tran Binh','Male','2003-06-15','IT'),
('S00003','Le Hoa','Female','2003-08-20','BA'),
('S00004','Pham Minh','Male','2002-12-12','ACC'),
('S00005','Vo Lan','Female','2003-03-01','IT'),
('S00006','Do Hung','Male','2002-11-11','BA'),
('S00007','Nguyen Mai','Female','2003-07-07','ACC'),
('S00008','Tran Phuc','Male','2003-09-09','IT');




CREATE VIEW view_student_basic
AS
SELECT S.StudentID,S.FullName,D.dept_name
FROM Student S
JOIN departments D ON D.dept_id = S.DeptID;

SELECT * FROM view_student_basic;

CREATE INDEX idx_full_name 
ON Student(FullName);

DROP INDEX idx_full_name 

EXPLAIN ANALYZE
SELECT StudentID FROM Student 
WHERE FullName = 'Nguyen Mai';

-- '-> Filter: (student.FullName = \'Nguyen Mai\')  (cost=1.05 rows=1) (actual time=0.0422..0.0465 rows=1 loops=1)\n    -> Table scan on Student  (cost=1.05 rows=8) (actual time=0.0357..0.0415 rows=8 loops=1)\n'
-- '-> Covering index lookup on Student using idx_full_name (FullName=\'Nguyen Mai\')  (cost=0.35 rows=1) (actual time=0.0269..0.0296 rows=1 loops=1)\n'

DELIMITER //
	CREATE PROCEDURE get_student_id ()
		BEGIN 
			SELECT *  FROM Student S
            LEFT JOIN departments D ON D.dept_id = S.DeptID
			WHERE S.DeptID = 'IT' ;
        END //
DELIMITER ;
DROP PROCEDURE get_student_id;
CALL get_student_id();

CREATE VIEW student_count_bydept 
AS 
SELECT dept_name,COUNT(StudentID) total_students
FROM departments  D
JOIN Student S ON S.DeptID = D.dept_id
GROUP BY D.dept_name;

SELECT * FROM student_count_bydept;
SELECT MAX(total_students) dept_name_bigest FROM student_count_bydept;



