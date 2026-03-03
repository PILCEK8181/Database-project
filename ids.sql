--4th phase of IDS project

-- Date: 2025
-- Authors:
--   xzacekp00
--   xtichyt00


-------------------------------------------
--Implementation of generalization/specialization:

-- 1. User/Worker Generalization Implementation
-- Method: Class Table Inheritance (Shared PK)
-- Rationale:
--   - Library workers are specialized users
--   - Common attributes stored in library_user
--   - Worker-specific attributes in library_worker

-- 2. Title/Book/Magazine Generalization
-- Method: Class Table Inheritance
-- Rationale:
--   - Common attributes in title supertype
--   - Book/magazine specifics in subtype tables
-------------------------------------------

-- DROP existing tables (with cascade) to avoid conflicts
DROP TABLE reservation CASCADE CONSTRAINTS;
DROP TABLE specimen CASCADE CONSTRAINTS;
DROP TABLE borrowing CASCADE CONSTRAINTS;
DROP TABLE fine CASCADE CONSTRAINTS;
DROP TABLE magazine CASCADE CONSTRAINTS;
DROP TABLE book CASCADE CONSTRAINTS;
DROP TABLE title CASCADE CONSTRAINTS;
DROP TABLE genre CASCADE CONSTRAINTS;
DROP TABLE author CASCADE CONSTRAINTS;
DROP TABLE library_worker CASCADE CONSTRAINTS;
DROP TABLE library_user CASCADE CONSTRAINTS;

-- DROP sequences if they exist
DROP SEQUENCE lib_user_seq;
DROP SEQUENCE worker_seq;
DROP SEQUENCE author_seq;
DROP SEQUENCE genre_seq;
DROP SEQUENCE title_seq;
DROP SEQUENCE book_seq;
DROP SEQUENCE magazine_seq;
DROP SEQUENCE specimen_seq;
DROP SEQUENCE reservation_seq;
DROP SEQUENCE borrowing_seq;
DROP SEQUENCE fine_seq;


-- Create sequences for auto-incrementing IDs
CREATE SEQUENCE lib_user_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE worker_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE author_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE genre_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE title_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE book_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE magazine_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE specimen_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE reservation_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE borrowing_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE fine_seq START WITH 1 INCREMENT BY 1;

-- Create tables

-- Table: Library User 
CREATE TABLE library_user (
    id VARCHAR2(12) PRIMARY KEY,  
    name VARCHAR2(30) NOT NULL,
    phone_number VARCHAR2(20),
    email VARCHAR2(30) UNIQUE,
    address VARCHAR2(30),
    date_of_registration DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT chk_lib_user_id CHECK (REGEXP_LIKE(id, '^\d{11,12}$'))
);

-- Table: Library Worker (inherits from library_user)
CREATE TABLE library_worker (
    id VARCHAR2(12) PRIMARY KEY,  -- worker's birth number
    work_id VARCHAR2(12) UNIQUE,  -- a separate worker identifier if needed
    date_of_employment DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_worker_lib_user FOREIGN KEY (id) 
         REFERENCES library_user(id) ON DELETE CASCADE
);

-- Table: Author
CREATE TABLE author (
    id NUMBER PRIMARY KEY,
    name VARCHAR2(30) NOT NULL
);

-- Table: Genre
CREATE TABLE genre (
    id NUMBER PRIMARY KEY,
    name VARCHAR2(30) NOT NULL
);

-- Table: Title (common attributes for books and magazines)
CREATE TABLE title (
    id NUMBER PRIMARY KEY,
    name VARCHAR2(30) NOT NULL,
    publisher VARCHAR2(30),
    release_date DATE,
    description VARCHAR2(200),
    author_id NUMBER,
    genre_id NUMBER,
    CONSTRAINT fk_title_author FOREIGN KEY (author_id) REFERENCES author(id) ON DELETE SET NULL,
    CONSTRAINT fk_title_genre FOREIGN KEY (genre_id) REFERENCES genre(id) ON DELETE SET NULL
);

-- Table: Book (child of Title)
CREATE TABLE book (
    id NUMBER PRIMARY KEY,
    title_id NUMBER NOT NULL,
    ISBN VARCHAR2(13) UNIQUE,  -- ISBN format
    number_of_pages NUMBER,
    CONSTRAINT fk_book_title FOREIGN KEY (title_id) REFERENCES title(id) ON DELETE CASCADE,
    CONSTRAINT chk_isbn CHECK (REGEXP_LIKE(ISBN, '^[0-9]{13}$'))
);

-- Table: Magazine (child of Title)
CREATE TABLE magazine (
    id NUMBER PRIMARY KEY,
    title_id NUMBER NOT NULL,
    ISSN VARCHAR2(9) UNIQUE,  -- XXXX-XXXX format
    serial_number NUMBER,
    publication_frequency VARCHAR2(50),
    CONSTRAINT fk_magazine_title FOREIGN KEY (title_id) REFERENCES title(id) ON DELETE CASCADE,
    CONSTRAINT chk_issn CHECK (REGEXP_LIKE(ISSN, '^[0-9]{4}-[0-9]{4}$'))
);

-- Table: Specimen (each copy of a title)
CREATE TABLE specimen (
    id NUMBER PRIMARY KEY,
    title_id NUMBER NOT NULL,
    is_reserved NUMBER(1) DEFAULT 0 NOT NULL CHECK (is_reserved IN (0, 1)),
    CONSTRAINT fk_specimen_title FOREIGN KEY (title_id) REFERENCES title(id) ON DELETE CASCADE
);

-- Table: Reservation
CREATE TABLE reservation (
    id NUMBER PRIMARY KEY,
    state VARCHAR2(20) DEFAULT 'Active' CHECK (state IN ('Active', 'Fulfilled', 'Cancelled')),
    date_of_reservation DATE DEFAULT SYSDATE NOT NULL,
    date_of_expiration DATE,
    user_id VARCHAR2(12) NOT NULL,
    specimen_id NUMBER NOT NULL, 
    borrowing_id NUMBER,
    CONSTRAINT fk_reservation_user FOREIGN KEY (user_id) REFERENCES library_user(id) ON DELETE CASCADE,
    CONSTRAINT fk_reservation_specimen FOREIGN KEY (specimen_id) REFERENCES specimen(id) ON DELETE CASCADE
);
--tweaked the ERD a little bit, it makes sense to us that:
--  the user/worker searches for a certain book in the system and after finding it clicks "reserve" in this moment a new reservation is made, so its not "batch" reserving 


-- Table: Borrowing
CREATE TABLE borrowing (
    id NUMBER PRIMARY KEY,
    date_of_borrowing DATE DEFAULT SYSDATE NOT NULL,
    date_of_return DATE,
    borrowing_state VARCHAR2(20) DEFAULT 'Active' CHECK (borrowing_state IN ('Active', 'Returned', 'Overdue')),
    specimen_id NUMBER NOT NULL,
    user_id VARCHAR2(12) NOT NULL,
    reservation_id NUMBER,
    CONSTRAINT fk_borrowing_user FOREIGN KEY (user_id) REFERENCES library_user(id) ON DELETE CASCADE,
    CONSTRAINT fk_borrowing_specimen FOREIGN KEY (specimen_id) REFERENCES specimen(id) ON DELETE CASCADE,
    CONSTRAINT fk_borrowing_reservation FOREIGN KEY (reservation_id) REFERENCES reservation(id)
);

-- Table: Fine
CREATE TABLE fine (
    id NUMBER PRIMARY KEY,
    amount NUMBER NOT NULL,
    paid NUMBER(1) DEFAULT 0 CHECK (paid IN (0, 1)),
    user_id VARCHAR2(12) NOT NULL,
    CONSTRAINT fk_fine_user FOREIGN KEY (user_id) REFERENCES library_user(id) ON DELETE CASCADE
);

-- Create triggers for auto-incrementing primary keys (except library_user and library_worker which use natural keys)

CREATE OR REPLACE TRIGGER trg_author_pk
BEFORE INSERT ON author
FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        SELECT author_seq.NEXTVAL INTO :NEW.id FROM dual;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_genre_pk
BEFORE INSERT ON genre
FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        SELECT genre_seq.NEXTVAL INTO :NEW.id FROM dual;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_title_pk
BEFORE INSERT ON title
FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        SELECT title_seq.NEXTVAL INTO :NEW.id FROM dual;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_book_pk
BEFORE INSERT ON book
FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        SELECT book_seq.NEXTVAL INTO :NEW.id FROM dual;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_magazine_pk
BEFORE INSERT ON magazine
FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        SELECT magazine_seq.NEXTVAL INTO :NEW.id FROM dual;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_specimen_pk
BEFORE INSERT ON specimen
FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        SELECT specimen_seq.NEXTVAL INTO :NEW.id FROM dual;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_reservation_pk
BEFORE INSERT ON reservation
FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        SELECT reservation_seq.NEXTVAL INTO :NEW.id FROM dual;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_borrowing_pk
BEFORE INSERT ON borrowing
FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        SELECT borrowing_seq.NEXTVAL INTO :NEW.id FROM dual;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_fine_pk
BEFORE INSERT ON fine
FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        SELECT fine_seq.NEXTVAL INTO :NEW.id FROM dual;
    END IF;
END;
/

-- Sample Data Inserts

-- Library Users (IDs as birth numbers - must match regex)
INSERT INTO library_user (id, name, phone_number, email, address, date_of_registration)
VALUES ('19900101001', 'John Doe', '123456789', 'johndoe@example.com', '123 Main St', TO_DATE('2023-01-01','YYYY-MM-DD'));

INSERT INTO library_user (id, name, phone_number, email, address, date_of_registration)
VALUES ('19850202002', 'Jane Smith', '987654321', 'janesmith@example.com', '456 Elm St', TO_DATE('2023-02-01','YYYY-MM-DD'));

INSERT INTO library_user (id, name, phone_number, email, address, date_of_registration)
VALUES ('19770303003', 'Alice Johnson', '555123456', 'alicejohnson@example.com', '789 Oak St', TO_DATE('2023-03-01','YYYY-MM-DD'));

-- Additional Library Users
INSERT INTO library_user (id, name, phone_number, email, address, date_of_registration)
VALUES ('19920101004', 'Chris Evans', '222333444', 'chrisevans@example.com', '101 Cedar St', TO_DATE('2023-07-01','YYYY-MM-DD'));

INSERT INTO library_user (id, name, phone_number, email, address, date_of_registration)
VALUES ('19930303005', 'Natalie Portman', '333444555', 'natalieportman@example.com', '202 Spruce St', TO_DATE('2023-08-01','YYYY-MM-DD'));

INSERT INTO library_user (id, name, phone_number, email, address, date_of_registration)
VALUES ('19940404006', 'Robert Downey', '444555666', 'robertdowney@example.com', '303 Maple St', TO_DATE('2023-09-01','YYYY-MM-DD'));

INSERT INTO library_user (id, name, phone_number, email, address, date_of_registration)
VALUES ('19950505007', 'Scarlett Johansson', '555666777', 'scarlettj@example.com', '404 Birch St', TO_DATE('2023-10-01','YYYY-MM-DD'));

-- Library Workers
INSERT INTO library_worker (id, work_id, date_of_employment)
VALUES ('19900101001', 'W001', TO_DATE('2023-04-01','YYYY-MM-DD'));

INSERT INTO library_worker (id, work_id, date_of_employment)
VALUES ('19850202002', 'W002', TO_DATE('2023-05-01','YYYY-MM-DD'));

INSERT INTO library_worker (id, work_id, date_of_employment)
VALUES ('19770303003', 'W003', TO_DATE('2023-06-01','YYYY-MM-DD'));


-- Authors
INSERT INTO author (id, name) VALUES (author_seq.NEXTVAL, 'Author A');
INSERT INTO author (id, name) VALUES (author_seq.NEXTVAL, 'Author B');
INSERT INTO author (id, name) VALUES (author_seq.NEXTVAL, 'Author C');

-- Additional Authors
INSERT INTO author (id, name) VALUES (author_seq.NEXTVAL, 'Author D');
INSERT INTO author (id, name) VALUES (author_seq.NEXTVAL, 'Author E');
INSERT INTO author (id, name) VALUES (author_seq.NEXTVAL, 'Author F');
INSERT INTO author (id, name) VALUES (author_seq.NEXTVAL, 'Author G');

-- Genres
INSERT INTO genre (id, name) VALUES (genre_seq.NEXTVAL, 'Fiction');
INSERT INTO genre (id, name) VALUES (genre_seq.NEXTVAL, 'Non-Fiction');
INSERT INTO genre (id, name) VALUES (genre_seq.NEXTVAL, 'Mystery');

-- Additional Genres
INSERT INTO genre (id, name) VALUES (genre_seq.NEXTVAL, 'Science Fiction');
INSERT INTO genre (id, name) VALUES (genre_seq.NEXTVAL, 'Biography');
INSERT INTO genre (id, name) VALUES (genre_seq.NEXTVAL, 'Romance');
INSERT INTO genre (id, name) VALUES (genre_seq.NEXTVAL, 'Thriller');

-- Titles
INSERT INTO title (id, name, publisher, release_date, description, author_id, genre_id)
VALUES (title_seq.NEXTVAL, 'The Great Adventure', 'Adventure Press', TO_DATE('2022-07-01','YYYY-MM-DD'), 'An epic journey.', 
        (SELECT id FROM author WHERE name = 'Author A'), (SELECT id FROM genre WHERE name = 'Fiction'));

INSERT INTO title (id, name, publisher, release_date, description, author_id, genre_id)
VALUES (title_seq.NEXTVAL, 'Mystery of the Old House', 'Mystery House', TO_DATE('2021-05-15','YYYY-MM-DD'), 'A thrilling mystery.', 
        (SELECT id FROM author WHERE name = 'Author B'), (SELECT id FROM genre WHERE name = 'Mystery'));

-- Additional Titles
INSERT INTO title (id, name, publisher, release_date, description, author_id, genre_id)
VALUES (title_seq.NEXTVAL, 'Journey to Mars', 'Sci-Fi Press', TO_DATE('2023-01-01','YYYY-MM-DD'), 'A thrilling space adventure.', 
        (SELECT id FROM author WHERE name = 'Author D'), (SELECT id FROM genre WHERE name = 'Science Fiction'));

INSERT INTO title (id, name, publisher, release_date, description, author_id, genre_id)
VALUES (title_seq.NEXTVAL, 'Life of a Legend', 'Biography House', TO_DATE('2022-12-01','YYYY-MM-DD'), 'An inspiring biography.', 
        (SELECT id FROM author WHERE name = 'Author E'), (SELECT id FROM genre WHERE name = 'Biography'));

INSERT INTO title (id, name, publisher, release_date, description, author_id, genre_id)
VALUES (title_seq.NEXTVAL, 'Love in Paris', 'Romance Press', TO_DATE('2022-02-14','YYYY-MM-DD'), 'A romantic story in Paris.', 
        (SELECT id FROM author WHERE name = 'Author F'), (SELECT id FROM genre WHERE name = 'Romance'));

INSERT INTO title (id, name, publisher, release_date, description, author_id, genre_id)
VALUES (title_seq.NEXTVAL, 'The Final Chase', 'Thriller House', TO_DATE('2023-03-01','YYYY-MM-DD'), 'An intense thriller.', 
        (SELECT id FROM author WHERE name = 'Author G'), (SELECT id FROM genre WHERE name = 'Thriller'));

-- Books
INSERT INTO book (id, title_id, ISBN, number_of_pages)
VALUES (book_seq.NEXTVAL, (SELECT id FROM title WHERE name = 'The Great Adventure'), '9781234567890', 350);

-- Additional Books
INSERT INTO book (id, title_id, ISBN, number_of_pages)
VALUES (book_seq.NEXTVAL, (SELECT id FROM title WHERE name = 'Journey to Mars'), '9789876543210', 400);

INSERT INTO book (id, title_id, ISBN, number_of_pages)
VALUES (book_seq.NEXTVAL, (SELECT id FROM title WHERE name = 'Love in Paris'), '9781122334455', 250);

INSERT INTO book (id, title_id, ISBN, number_of_pages)
VALUES (book_seq.NEXTVAL, (SELECT id FROM title WHERE name = 'The Final Chase'), '9789988776655', 300);

-- Magazines
INSERT INTO magazine (id, title_id, ISSN, serial_number, publication_frequency)
VALUES (magazine_seq.NEXTVAL, (SELECT id FROM title WHERE name = 'Mystery of the Old House'), '1234-5678', 5, 'Monthly');

-- Additional Magazines
INSERT INTO magazine (id, title_id, ISSN, serial_number, publication_frequency)
VALUES (magazine_seq.NEXTVAL, (SELECT id FROM title WHERE name = 'Life of a Legend'), '5678-1234', 10, 'Quarterly');

INSERT INTO magazine (id, title_id, ISSN, serial_number, publication_frequency)
VALUES (magazine_seq.NEXTVAL, (SELECT id FROM title WHERE name = 'Love in Paris'), '4321-8765', 15, 'Weekly');

INSERT INTO magazine (id, title_id, ISSN, serial_number, publication_frequency)
VALUES (magazine_seq.NEXTVAL, (SELECT id FROM title WHERE name = 'The Final Chase'), '8765-4321', 20, 'Monthly');

-- Specimens (copies)
INSERT INTO specimen (id, title_id)
VALUES (specimen_seq.NEXTVAL, (SELECT id FROM title WHERE name = 'The Great Adventure'));

-- Additional Specimens
INSERT INTO specimen (id, title_id)
VALUES (specimen_seq.NEXTVAL, (SELECT id FROM title WHERE name = 'Journey to Mars'));

INSERT INTO specimen (id, title_id)
VALUES (specimen_seq.NEXTVAL, (SELECT id FROM title WHERE name = 'Life of a Legend'));

INSERT INTO specimen (id, title_id)
VALUES (specimen_seq.NEXTVAL, (SELECT id FROM title WHERE name = 'Love in Paris'));

INSERT INTO specimen (id, title_id)
VALUES (specimen_seq.NEXTVAL, (SELECT id FROM title WHERE name = 'The Final Chase'));

-- Reservations
INSERT INTO reservation (id, state, date_of_reservation, date_of_expiration, user_id, specimen_id)
VALUES (reservation_seq.NEXTVAL, 'Active', TO_DATE('2023-08-01','YYYY-MM-DD'), TO_DATE('2023-08-08','YYYY-MM-DD'), 
        '19900101001', (SELECT id FROM specimen WHERE title_id = (SELECT id FROM title WHERE name = 'The Great Adventure')));

-- Additional Reservations
INSERT INTO reservation (id, state, date_of_reservation, date_of_expiration, user_id, specimen_id)
VALUES (reservation_seq.NEXTVAL, 'Active', TO_DATE('2023-09-01','YYYY-MM-DD'), TO_DATE('2023-09-08','YYYY-MM-DD'), 
        '19930303005', (SELECT id FROM specimen WHERE title_id = (SELECT id FROM title WHERE name = 'Journey to Mars')));

INSERT INTO reservation (id, state, date_of_reservation, date_of_expiration, user_id, specimen_id)
VALUES (reservation_seq.NEXTVAL, 'Active', TO_DATE('2023-10-01','YYYY-MM-DD'), TO_DATE('2023-10-08','YYYY-MM-DD'), 
        '19900101001', (SELECT id FROM specimen WHERE title_id = (SELECT id FROM title WHERE name = 'Journey to Mars')));

INSERT INTO reservation (id, state, date_of_reservation, date_of_expiration, user_id, specimen_id)
VALUES (reservation_seq.NEXTVAL, 'Active', TO_DATE('2023-11-01','YYYY-MM-DD'), TO_DATE('2023-11-08','YYYY-MM-DD'), 
        '19940404006', (SELECT id FROM specimen WHERE title_id = (SELECT id FROM title WHERE name = 'Love in Paris')));

INSERT INTO reservation (id, state, date_of_reservation, date_of_expiration, user_id, specimen_id)
VALUES (reservation_seq.NEXTVAL, 'Active', TO_DATE('2023-12-01','YYYY-MM-DD'), TO_DATE('2023-12-08','YYYY-MM-DD'), 
        '19950505007', (SELECT id FROM specimen WHERE title_id = (SELECT id FROM title WHERE name = 'The Final Chase')));

-- Borrowings


-- Additional Borrowings
INSERT INTO borrowing (id, date_of_borrowing, date_of_return, borrowing_state, specimen_id, user_id, reservation_id)
VALUES (borrowing_seq.NEXTVAL, TO_DATE('2023-09-02','YYYY-MM-DD'), NULL, 'Active', 
        (SELECT id FROM specimen WHERE title_id = (SELECT id FROM title WHERE name = 'Journey to Mars')), 
        '19930303005', (SELECT id FROM reservation WHERE user_id = '19930303005'));

INSERT INTO borrowing (id, date_of_borrowing, date_of_return, borrowing_state, specimen_id, user_id, reservation_id)
VALUES (borrowing_seq.NEXTVAL, TO_DATE('2023-11-02','YYYY-MM-DD'), NULL, 'Active', 
        (SELECT id FROM specimen WHERE title_id = (SELECT id FROM title WHERE name = 'Love in Paris')), 
        '19940404006', (SELECT id FROM reservation WHERE user_id = '19940404006'));

-- Fines
INSERT INTO fine (id, amount, paid, user_id)
VALUES (fine_seq.NEXTVAL, 50, 0, '19900101001');

INSERT INTO fine (id, amount, paid, user_id)
VALUES (fine_seq.NEXTVAL, 30, 1, '19850202002');

INSERT INTO fine (id, amount, paid, user_id)
VALUES (fine_seq.NEXTVAL, 20, 0, '19770303003');

-- Additional Fines
INSERT INTO fine (id, amount, paid, user_id)
VALUES (fine_seq.NEXTVAL, 40, 0, '19930303005');

INSERT INTO fine (id, amount, paid, user_id)
VALUES (fine_seq.NEXTVAL, 25, 1, '19920101004');

INSERT INTO fine (id, amount, paid, user_id)
VALUES (fine_seq.NEXTVAL, 60, 0, '19950505007');

INSERT INTO fine (id, amount, paid, user_id)
VALUES (fine_seq.NEXTVAL, 35, 1, '19940404006');

--------------------------------------------------- 3rd phase ---------------------------------------------------

-- Queries

-- Show information about library workers
SELECT 
    lu.name AS worker_name, 
    lw.id AS worker_id, 
    lu.phone_number, 
    lu.email, 
    lu.address, 
    lw.work_id, 
    lw.date_of_employment
FROM library_worker lw
JOIN library_user lu ON lw.id = lu.id;

-- Show information about library users
SELECT lu.name AS user_name, lu.id AS user_id, lu.phone_number, lu.email, lu.address
FROM library_user lu;

-- Show information about reservations
SELECT 
    lu.name AS user_name, 
    r.specimen_id, 
    r.date_of_reservation AS reservation_date, 
    r.date_of_expiration AS expiration_date, 
    r.state
FROM reservation r
JOIN library_user lu ON r.user_id = lu.id;

-- Show all users and indicate if they are workers or readers
SELECT 
    lu.name AS user_name,
    lu.id AS user_id,
    CASE 
        WHEN lw.id IS NOT NULL THEN 'Worker'
        ELSE 'Reader'
    END AS user_type
FROM library_user lu
LEFT JOIN library_worker lw ON lu.id = lw.id;

-- Show active borrowings
SELECT
    lu.name AS user_name,
    t.name AS title_name,
    b.date_of_borrowing
FROM borrowing b
JOIN library_user lu ON b.user_id = lu.id
JOIN specimen s ON b.specimen_id = s.id
JOIN title t ON s.title_id = t.id
WHERE b.borrowing_state = 'Active';

-- Show how many borrowings and reservations a user has made
SELECT
    lu.name AS user_name,
    lu.id AS user_id,
    COUNT(DISTINCT b.id) AS borrow_count,
    COUNT(DISTINCT r.id) AS reservation_count
FROM library_user lu
LEFT JOIN borrowing b ON lu.id = b.user_id
LEFT JOIN reservation r ON lu.id = r.user_id
GROUP BY lu.name, lu.id;

-- Show users who have made at least one reservation
SELECT
    lu.id AS user_id,
    lu.name AS user_name
FROM library_user lu
WHERE EXISTS (
    SELECT 1
    FROM reservation r
    WHERE r.user_id = lu.id
);

-- Show users who have not returned borrowed specimens
SELECT lu.name AS user_name
FROM library_user lu
WHERE EXISTS (
    SELECT 1
    FROM borrowing b
    WHERE b.user_id = lu.id
    AND b.date_of_return IS NULL
);

-- Show titles based on genre
SELECT t.name AS title_name, g.name AS genre_name
FROM title t
JOIN genre g ON t.genre_id = g.id
WHERE g.name = 'Biography';


-- Show titles that belong to specific genres
SELECT t.name AS title_name
FROM title t
WHERE t.genre_id IN (
    SELECT g.id
    FROM genre g
    WHERE g.name IN ('Fiction', 'Mystery')
);


--------------------------------------------------- 4th phase ---------------------------------------------------

-- Grant privileges on all tables to the second team member

GRANT SELECT, INSERT, UPDATE, DELETE ON library_user TO xtichyt00;
GRANT SELECT, INSERT, UPDATE, DELETE ON library_worker TO xtichyt00;
GRANT SELECT, INSERT, UPDATE, DELETE ON author TO xtichyt00;
GRANT SELECT, INSERT, UPDATE, DELETE ON genre TO xtichyt00;
GRANT SELECT, INSERT, UPDATE, DELETE ON title TO xtichyt00;
GRANT SELECT, INSERT, UPDATE, DELETE ON book TO xtichyt00;
GRANT SELECT, INSERT, UPDATE, DELETE ON magazine TO xtichyt00;
GRANT SELECT, INSERT, UPDATE, DELETE ON specimen TO xtichyt00;
GRANT SELECT, INSERT, UPDATE, DELETE ON reservation TO xtichyt00;
GRANT SELECT, INSERT, UPDATE, DELETE ON borrowing TO xtichyt00;
GRANT SELECT, INSERT, UPDATE, DELETE ON fine TO xtichyt00;

-- Grant SELECT privilege on sequences to the second team member

GRANT SELECT ON lib_user_seq TO xtichyt00;
GRANT SELECT ON worker_seq TO xtichyt00;
GRANT SELECT ON author_seq TO xtichyt00;
GRANT SELECT ON genre_seq TO xtichyt00;
GRANT SELECT ON title_seq TO xtichyt00;
GRANT SELECT ON book_seq TO xtichyt00;
GRANT SELECT ON magazine_seq TO xtichyt00;
GRANT SELECT ON specimen_seq TO xtichyt00;
GRANT SELECT ON reservation_seq TO xtichyt00;
GRANT SELECT ON borrowing_seq TO xtichyt00;
GRANT SELECT ON fine_seq TO xtichyt00;


-- Show all users and their borrowing activity level
SELECT lu.id AS user_id,
    lu.name,
    COUNT(b.id) AS borrowings,
    CASE
        WHEN COUNT(b.id) > 5 THEN 'Active'
        WHEN COUNT(b.id) BETWEEN 1 AND 5 THEN 'Moderately active'
        ELSE 'Inactive'
    END AS activity_level
FROM library_user lu
LEFT JOIN borrowing b ON lu.id = b.user_id
GROUP BY lu.id, lu.name;


----------- TRIGGER -----------

-- Trigger to automatically update the state of a reservation to 'Fulfilled' when a borrowing is created for the reserved specimen
CREATE OR REPLACE TRIGGER trg_reservation_fulfilled
AFTER INSERT ON borrowing
FOR EACH ROW
BEGIN
    UPDATE reservation
    SET state = 'Fulfilled'
    WHERE id = :NEW.reservation_id;
END;
/

-- Demonstration
-- Insert a borrowing for an existing reservation
INSERT INTO borrowing (id, date_of_borrowing, specimen_id, user_id, reservation_id)
VALUES (borrowing_seq.NEXTVAL, SYSDATE, 
        (SELECT id FROM specimen WHERE title_id = (SELECT id FROM title WHERE name = 'The Great Adventure') AND ROWNUM = 1), 
        '19900101001', 
        (SELECT MIN(id) FROM reservation WHERE user_id = '19900101001' AND state = 'Active'));

-- Verify the reservation state is updated to 'Fulfilled'
SELECT id, state FROM reservation WHERE user_id = '19900101001';


-- Trigger to automatically calculate and insert a fine if a borrowing is overdue
CREATE OR REPLACE TRIGGER trg_overdue_fine
AFTER UPDATE OF borrowing_state ON borrowing
FOR EACH ROW
WHEN (NEW.borrowing_state = 'Overdue')
BEGIN
    INSERT INTO fine (id, amount, paid, user_id)
    VALUES (fine_seq.NEXTVAL, 100, 0, :NEW.user_id);
END;
/

-- Demonstration
-- Update a borrowing to 'Overdue'
UPDATE borrowing
SET borrowing_state = 'Overdue'
WHERE id = (SELECT id FROM borrowing WHERE user_id = '19930303005' AND borrowing_state = 'Active');

-- Verify the fine is created
SELECT * FROM fine WHERE user_id = '19930303005';

----------- TRIGGER -----------





---------------- PROCEDURE ----------------

-- Procedure to list all users with unpaid fines
CREATE OR REPLACE PROCEDURE list_users_with_fines IS
    CURSOR users_cur IS
        SELECT lu.id AS user_id, lu.name AS user_name, SUM(f.amount) AS total_fines
        FROM library_user lu
        JOIN fine f ON lu.id = f.user_id
        WHERE f.paid = 0
        GROUP BY lu.id, lu.name;

BEGIN
    FOR user_rec IN users_cur LOOP
        DBMS_OUTPUT.PUT_LINE('User: ' || user_rec.user_name || ' (ID: ' || user_rec.user_id || ') has unpaid fines totaling: ' || user_rec.total_fines || ' CZK');
    END LOOP;
END;
/

-- Procedure to mark a fine as paid
CREATE OR REPLACE PROCEDURE pay_fine(p_fine_id IN fine.id%TYPE) IS
    v_exists NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_exists
    FROM fine
    WHERE id = p_fine_id AND paid = 0;

    IF v_exists = 0 THEN
        DBMS_OUTPUT.PUT_LINE('No unpaid fine found with ID: ' || p_fine_id);
    ELSE
        UPDATE fine
        SET paid = 1
        WHERE id = p_fine_id;

        DBMS_OUTPUT.PUT_LINE('Fine ID ' || p_fine_id || ' has been marked as paid.');
    END IF;

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('An error occurred while updating the fine: ' || SQLERRM);
END;
/

-- Demonstration
SET SERVEROUTPUT ON;
EXEC list_users_with_fines;
EXEC pay_fine(4);

SELECT * FROM fine WHERE user_id = '19930303005';

---------------- PROCEDURE ----------------





------------------- MATERIALIZED VIEW ----------------

-- works on xtihchyt00

-- xtichyt00.mv_user_reservation // this is the name of the materialized view in xtichyt00 
-- Materialized view for the second team member, showing information about users and their current reservations.

DROP MATERIALIZED VIEW mv_user_reservation;

CREATE MATERIALIZED VIEW mv_user_reservation AS
SELECT lu.id AS user_id, lu.name AS user_name, r.id AS reservation_id, r.date_of_reservation, r.date_of_expiration, r.state
FROM xzacekp00.library_user lu
LEFT JOIN xzacekp00.reservation r ON lu.id = r.user_id AND r.state = 'Active';

-- Grant SELECT privilege on the materialized view to the second team member
GRANT SELECT ON mv_user_reservation TO xtichyt00;

-- Example query for the materialized view:
SELECT * FROM mv_user_reservation;

------------------- MATERIALIZED VIEW ----------------


