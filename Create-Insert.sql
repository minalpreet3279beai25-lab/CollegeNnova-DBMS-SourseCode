
-- CollegeNnova Phase 3
-- Combined source from sections 7, 8 and 9
-- PostgreSQL 16

DROP SCHEMA IF EXISTS collegennova CASCADE;
CREATE SCHEMA collegennova;
SET search_path TO collegennova;

-- 1. CREATE TABLES

CREATE TABLE student (
    student_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name VARCHAR(60) NOT NULL,
    last_name VARCHAR(60) NOT NULL,
    email VARCHAR(254) NOT NULL UNIQUE,
    department VARCHAR(100) NOT NULL,
    year_of_study SMALLINT NOT NULL CHECK (year_of_study BETWEEN 1 AND 8),
    registration_date DATE NOT NULL
);

CREATE TABLE student_phone (
    student_id BIGINT NOT NULL REFERENCES student(student_id) ON DELETE CASCADE,
    phone_number VARCHAR(20) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY (student_id, phone_number)
);

CREATE TABLE organizer (
    organizer_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    department VARCHAR(100) NOT NULL,
    contact_email VARCHAR(254) NOT NULL UNIQUE,
    role_title VARCHAR(80) NOT NULL
);

CREATE TABLE venue (
    venue_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    seating_capacity INTEGER NOT NULL CHECK (seating_capacity > 0),
    building_name VARCHAR(100) NOT NULL,
    room_number VARCHAR(30) NOT NULL
);

CREATE TABLE event (
    event_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title VARCHAR(180) NOT NULL,
    description TEXT,
    category VARCHAR(80) NOT NULL,
    start_time TIMESTAMPTZ NOT NULL,
    end_time TIMESTAMPTZ NOT NULL,
    event_status VARCHAR(12) NOT NULL DEFAULT 'Draft',
    max_capacity INTEGER NOT NULL CHECK (max_capacity > 0),
    organizer_id BIGINT NOT NULL REFERENCES organizer(organizer_id),
    venue_id BIGINT NOT NULL REFERENCES venue(venue_id),
    approval_date DATE,
    booking_slot VARCHAR(100) NOT NULL,
    CONSTRAINT ck_event_time CHECK (end_time > start_time),
    CONSTRAINT ck_event_status CHECK (
        event_status IN ('Draft','Approved','Ongoing','Completed','Cancelled')
    )
);

CREATE TABLE registration (
    registration_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    student_id BIGINT NOT NULL REFERENCES student(student_id),
    event_id BIGINT NOT NULL REFERENCES event(event_id),
    registration_date TIMESTAMPTZ NOT NULL,
    confirmation_code VARCHAR(80) NOT NULL UNIQUE,
    attendance_status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    check_in_time TIMESTAMPTZ,
    CONSTRAINT uq_registration_student_event UNIQUE (student_id, event_id),
    CONSTRAINT ck_attendance_status CHECK (
        attendance_status IN ('Pending','Confirmed','Attended','No-Show','Cancelled')
    )
);

CREATE TABLE alert_notification (
    alert_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    event_id BIGINT NOT NULL REFERENCES event(event_id) ON DELETE CASCADE,
    message_body TEXT NOT NULL,
    scheduled_time TIMESTAMPTZ NOT NULL,
    channel_type VARCHAR(10) NOT NULL,
    alert_status VARCHAR(20) NOT NULL DEFAULT 'Queued',
    CONSTRAINT ck_channel CHECK (channel_type IN ('Email','SMS','In-App')),
    CONSTRAINT ck_alert_status CHECK (
        alert_status IN ('Queued','Sent','Delivered','Failed')
    )
);

CREATE TABLE sponsor (
    sponsor_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    company_name VARCHAR(160) NOT NULL,
    contact_person VARCHAR(120),
    phone VARCHAR(20),
    sponsorship_level VARCHAR(50)
);

CREATE TABLE event_sponsor (
    sponsor_id BIGINT NOT NULL REFERENCES sponsor(sponsor_id),
    event_id BIGINT NOT NULL REFERENCES event(event_id),
    contribution_amount NUMERIC(12,2) NOT NULL CHECK (contribution_amount >= 0),
    contract_date DATE NOT NULL,
    PRIMARY KEY (sponsor_id, event_id)
);

CREATE TABLE certificate (
    registration_id BIGINT NOT NULL REFERENCES registration(registration_id)
        ON DELETE CASCADE,
    certificate_seq_num SMALLINT NOT NULL CHECK (certificate_seq_num > 0),
    issue_date DATE NOT NULL,
    verification_url TEXT UNIQUE,
    PRIMARY KEY (registration_id, certificate_seq_num),
    CONSTRAINT uq_certificate_per_registration UNIQUE (registration_id)
);

-- 2. INSERT SAMPLE RECORDS

INSERT INTO student
(first_name,last_name,email,department,year_of_study,registration_date)
VALUES
('Aarav','Sharma','aarav.sharma@collegennova.edu','Computer Science',2,'2026-07-15'),
('Simran','Kaur','simran.kaur@collegennova.edu','Electronics',3,'2026-07-16'),
('Rohan','Verma','rohan.verma@collegennova.edu','Mechanical',1,'2026-07-20'),
('Neha','Thakur','neha.thakur@collegennova.edu','Computer Science',4,'2026-07-22'),
('Karan','Mehta','karan.mehta@collegennova.edu','Civil',2,'2026-08-01');

INSERT INTO student_phone (student_id,phone_number,is_active) VALUES
(1,'9816000001',TRUE),(1,'9816000002',FALSE),
(2,'9816000003',TRUE),(3,'9816000004',TRUE),
(4,'9816000005',TRUE),(4,'9816000006',TRUE),
(5,'9816000007',TRUE);

INSERT INTO organizer (name,department,contact_email,role_title) VALUES
('Dr. Anita Rana','Computer Science','anita.rana@collegennova.edu','Faculty Coordinator'),
('Tech Club','Computer Science','techclub@collegennova.edu','Club President'),
('Cultural Society','Humanities','culture@collegennova.edu','Secretary');

INSERT INTO venue (seating_capacity,building_name,room_number) VALUES
(300,'Main Auditorium','A-101'),
(80,'Block B','B-204'),
(150,'Open Air Theatre','OAT-1');

INSERT INTO event
(title,description,category,start_time,end_time,event_status,
max_capacity,organizer_id,venue_id,approval_date,booking_slot)
VALUES
('HackNova 2026','24-hour coding hackathon','Technical',
'2026-11-20 09:00+05:30','2026-11-21 09:00+05:30',
'Approved',250,2,1,'2026-10-25','20-21 Nov, full day'),
('AI Workshop','Hands-on intro to machine learning','Workshop',
'2026-11-18 14:00+05:30','2026-11-18 17:00+05:30',
'Approved',60,1,2,'2026-10-28','18 Nov, 2-5 PM'),
('Cultural Night','Annual cultural evening','Cultural',
'2026-12-05 18:00+05:30','2026-12-05 21:30+05:30',
'Draft',140,3,3,NULL,'5 Dec, evening'),
('Orientation Day','Welcome session for new students','Academic',
'2026-08-10 10:00+05:30','2026-08-10 12:00+05:30',
'Completed',280,1,1,'2026-07-30','10 Aug, 10-12');

INSERT INTO registration
(student_id,event_id,registration_date,confirmation_code,attendance_status,check_in_time)
VALUES
(1,1,'2026-11-01 10:15+05:30','CNV-HN-0001','Confirmed',NULL),
(2,1,'2026-11-02 11:00+05:30','CNV-HN-0002','Confirmed',NULL),
(1,2,'2026-11-03 09:30+05:30','CNV-AI-0001','Confirmed',NULL),
(3,4,'2026-08-01 12:00+05:30','CNV-OR-0001','Attended','2026-08-10 09:50+05:30'),
(4,4,'2026-08-02 15:20+05:30','CNV-OR-0002','Attended','2026-08-10 09:58+05:30'),
(5,4,'2026-08-03 16:45+05:30','CNV-OR-0003','No-Show',NULL);

INSERT INTO alert_notification
(event_id,message_body,scheduled_time,channel_type,alert_status)
VALUES
(1,'HackNova 2026 has been approved. Registrations are open.','2026-10-26 09:00+05:30','Email','Sent'),
(1,'Reminder: HackNova starts tomorrow at 9 AM.','2026-11-19 18:00+05:30','SMS','Queued'),
(2,'AI Workshop venue changed to Block B, B-204.','2026-11-10 12:00+05:30','In-App','Sent'),
(4,'Orientation Day completed. Certificates are available.','2026-08-11 10:00+05:30','Email','Delivered');

INSERT INTO sponsor (company_name,contact_person,phone,sponsorship_level) VALUES
('TechNova Solutions','Ritu Malhotra','9810011111','Gold'),
('CloudBridge Pvt Ltd','Amit Joshi','9810022222','Silver'),
('Green Earth Foundation',NULL,NULL,NULL);

INSERT INTO event_sponsor
(sponsor_id,event_id,contribution_amount,contract_date)
VALUES
(1,1,150000.00,'2026-10-20'),
(2,1,75000.00,'2026-10-22'),
(1,2,25000.00,'2026-10-30'),
(3,4,10000.00,'2026-07-28');

INSERT INTO certificate
(registration_id,certificate_seq_num,issue_date,verification_url)
VALUES
(4,1,'2026-08-11','https://collegennova.edu/verify/CERT-OR-0001'),
(5,1,'2026-08-11','https://collegennova.edu/verify/CERT-OR-0002');

-- 3. SELECT AND JOIN QUERIES

-- Row counts of all tables
SELECT 'student' AS tbl, COUNT(*) FROM student
UNION ALL SELECT 'student_phone', COUNT(*) FROM student_phone
UNION ALL SELECT 'organizer', COUNT(*) FROM organizer
UNION ALL SELECT 'venue', COUNT(*) FROM venue
UNION ALL SELECT 'event', COUNT(*) FROM event
UNION ALL SELECT 'registration', COUNT(*) FROM registration
UNION ALL SELECT 'alert_notification', COUNT(*) FROM alert_notification
UNION ALL SELECT 'sponsor', COUNT(*) FROM sponsor
UNION ALL SELECT 'event_sponsor', COUNT(*) FROM event_sponsor
UNION ALL SELECT 'certificate', COUNT(*) FROM certificate;

-- V3: Duplicate primary key test (expected to fail)
-- INSERT INTO event_sponsor VALUES (1,1,5000,'2026-11-01');

-- V4: Foreign key violation test (expected to fail)
-- INSERT INTO registration
-- (student_id,event_id,registration_date,confirmation_code)
-- VALUES (99,1,NOW(),'CNV-BAD-1');

-- V5: Duplicate registration test (expected to fail)
-- INSERT INTO registration
-- (student_id,event_id,registration_date,confirmation_code)
-- VALUES (1,1,NOW(),'CNV-DUP-1');

-- V6: Invalid event time test (expected to fail)
-- INSERT INTO event
-- (title,category,start_time,end_time,max_capacity,organizer_id,venue_id,booking_slot)
-- VALUES ('Bad Event','Technical','2026-12-01 10:00+05:30',
-- '2026-12-01 09:00+05:30',50,1,1,'x');

-- V7: Invalid year test (expected to fail)
-- INSERT INTO student
-- (first_name,last_name,email,department,year_of_study,registration_date)
-- VALUES ('Test','User','t.user@collegennova.edu','CS',9,'2026-09-01');

-- V8: NOT NULL violation test (expected to fail)
-- INSERT INTO organizer (name,department,contact_email)
-- VALUES ('X','Y','x@collegennova.edu');

-- V9: Certificate for non-existent registration (expected to fail)
-- INSERT INTO certificate VALUES (999,1,'2026-09-01',NULL);

-- V10: Second certificate for same registration (expected to fail)
-- INSERT INTO certificate VALUES (4,2,'2026-09-01',NULL);

-- J1: Students with their registered events
SELECT s.student_id,
       s.first_name || ' ' || s.last_name AS student,
       e.title AS event,
       r.confirmation_code,
       r.attendance_status
FROM student s
JOIN registration r ON r.student_id=s.student_id
JOIN event e ON e.event_id=r.event_id
ORDER BY r.registration_id;

-- J2: Event, organizer and venue
SELECT e.title,o.name AS organizer,
       v.building_name || ' ' || v.room_number AS venue,
       v.seating_capacity AS seats,e.max_capacity AS cap,e.event_status
FROM event e
JOIN organizer o ON o.organizer_id=e.organizer_id
JOIN venue v ON v.venue_id=e.venue_id
ORDER BY e.event_id;

-- J3: Total sponsorship per event
SELECT e.title,COUNT(es.sponsor_id) AS sponsors,
       SUM(es.contribution_amount) AS total_funding
FROM event e
LEFT JOIN event_sponsor es ON es.event_id=e.event_id
GROUP BY e.event_id,e.title
ORDER BY e.event_id;

-- J4: Certificates with student and event
SELECT s.first_name || ' ' || s.last_name AS student,
       e.title AS event,c.certificate_seq_num AS seq,
       c.issue_date,c.verification_url
FROM certificate c
JOIN registration r ON r.registration_id=c.registration_id
JOIN student s ON s.student_id=r.student_id
JOIN event e ON e.event_id=r.event_id;

-- J5: Alerts per event with channel
SELECT e.title,a.channel_type,a.alert_status,
       a.scheduled_time::date AS sched
FROM alert_notification a
JOIN event e ON e.event_id=a.event_id
ORDER BY a.alert_id;

-- J6: Registrations versus capacity
SELECT e.title,COUNT(r.registration_id) AS registered,
       e.max_capacity,v.seating_capacity
FROM event e
JOIN venue v ON v.venue_id=e.venue_id
LEFT JOIN registration r ON r.event_id=e.event_id
GROUP BY e.event_id,e.title,e.max_capacity,v.seating_capacity
ORDER BY e.event_id;

-- L1: Build the flat relation
CREATE TEMP TABLE r_flat AS
SELECT r.registration_id,r.student_id,s.first_name,s.last_name,
       s.email,s.department AS stu_dept,s.year_of_study,
       r.event_id,e.title,e.organizer_id,o.name AS org_name,
       e.venue_id,v.building_name,v.room_number,
       r.confirmation_code,r.attendance_status
FROM registration r
JOIN student s USING (student_id)
JOIN event e USING (event_id)
JOIN organizer o USING (organizer_id)
JOIN venue v USING (venue_id);

SELECT COUNT(*) AS rows_in_flat_relation FROM r_flat;

-- L2: Project into normalized pieces
CREATE TEMP TABLE p_reg AS
SELECT DISTINCT registration_id,student_id,event_id,
       confirmation_code,attendance_status FROM r_flat;

CREATE TEMP TABLE p_stu AS
SELECT DISTINCT student_id,first_name,last_name,email,
       stu_dept,year_of_study FROM r_flat;

CREATE TEMP TABLE p_evt AS
SELECT DISTINCT event_id,title,organizer_id,venue_id FROM r_flat;

CREATE TEMP TABLE p_org AS
SELECT DISTINCT organizer_id,org_name FROM r_flat;

CREATE TEMP TABLE p_ven AS
SELECT DISTINCT venue_id,building_name,room_number FROM r_flat;

CREATE TEMP TABLE r_back AS
SELECT registration_id,student_id,first_name,last_name,email,
       stu_dept,year_of_study,event_id,title,organizer_id,
       org_name,venue_id,building_name,room_number,
       confirmation_code,attendance_status
FROM p_reg
NATURAL JOIN p_stu
NATURAL JOIN p_evt
NATURAL JOIN p_org
NATURAL JOIN p_ven;

SELECT COUNT(*) AS rows_after_rejoin FROM r_back;

-- L3: Lossless join test (expected missing_rows = 0 and spurious_rows = 0)
SELECT
 (SELECT COUNT(*) FROM
  (SELECT * FROM r_flat EXCEPT SELECT * FROM r_back) a) AS missing_rows,
 (SELECT COUNT(*) FROM
  (SELECT * FROM r_back EXCEPT SELECT * FROM r_flat) b) AS spurious_rows;

-- L4: Events with no registrations
SELECT e.event_id,e.title
FROM event e
WHERE NOT EXISTS (
    SELECT 1 FROM registration r WHERE r.event_id=e.event_id
);

-- End of SQL source from the PDF.
