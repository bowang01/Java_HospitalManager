-- Run by DemoDataInitializer inside the daily reset transaction.
SET @fixture_password = '3d7dd7b26500bd0595573b651d0080fd';
SET @adopt_legacy = NOT EXISTS (SELECT 1 FROM hospital_demo_reset_log);

DROP TEMPORARY TABLE IF EXISTS demo_sequence;
CREATE TEMPORARY TABLE demo_sequence (n INT PRIMARY KEY);
INSERT INTO demo_sequence (n)
WITH RECURSIVE sequence_numbers AS (
    SELECT 0 AS n
    UNION ALL
    SELECT n + 1 FROM sequence_numbers WHERE n < 359
)
SELECT n FROM sequence_numbers;

-- Adopt older fixtures only where their synthetic identity is known.
UPDATE admini SET demo_fixture = TRUE
WHERE @adopt_legacy AND a_id = 22401990 AND a_email = 'admin.demo@example.test'
  AND a_name = 'Demo Administrator';

UPDATE doctor SET demo_fixture = TRUE
WHERE @adopt_legacy AND d_id BETWEEN 91000 AND 91023
  AND d_email = CONCAT('doctor.', d_id, '@example.test') AND d_card = CAST(459000 + d_id - 91000 AS CHAR);

UPDATE patient SET demo_fixture = TRUE
WHERE @adopt_legacy AND p_id BETWEEN 92000 AND 92191
  AND p_email = CONCAT('patient.', p_id, '@example.test')
  AND p_card = CONCAT('ZZZ', LPAD(p_id - 92000 + 100, 4, '0'));

UPDATE drug SET demo_fixture = TRUE
WHERE @adopt_legacy AND dr_id BETWEEN 101 AND 115 AND dr_publisher = 'Demo Pharmacy'
  AND dr_name = ELT(dr_id - 100, 'Ibuprofen', 'Cetirizine', 'Loratadine', 'Omeprazole',
      'Vitamin D', 'Oral rehydration salts', 'Saline nasal spray', 'Hydrocortisone cream',
      'Ferrous sulphate', 'Folic acid', 'Calcium carbonate', 'Artificial tears',
      'Zinc oxide cream', 'Electrolyte solution', 'Emollient cream');

INSERT INTO admini (a_id, a_password, a_name, a_email, demo_fixture)
VALUES (22401990, '123456', 'Demo Administrator', 'admin.demo@example.test', TRUE)
ON DUPLICATE KEY UPDATE
    a_password = IF(admini.demo_fixture, VALUES(a_password), admini.a_password),
    a_name = IF(admini.demo_fixture, VALUES(a_name), admini.a_name),
    a_email = IF(admini.demo_fixture, VALUES(a_email), admini.a_email);

-- The bed workflow uses these sentinel rows for available beds.
INSERT INTO doctor (d_id, d_state) VALUES (-1, 1)
ON DUPLICATE KEY UPDATE d_id = doctor.d_id;

INSERT INTO patient (p_id, p_state) VALUES (-1, 1)
ON DUPLICATE KEY UPDATE p_id = patient.p_id;

INSERT INTO doctor
    (d_id, d_password, d_name, d_gender, d_phone, d_card, d_email, d_post, d_introduction,
     d_section, d_state, d_price, d_people, d_star, d_avg_star, demo_fixture)
SELECT
    91000 + n,
    IF(n = 0, @fixture_password, NULL),
    CONCAT(
        ELT(1 + MOD(n, 8), 'Isla', 'Noah', 'Sofia', 'Oliver', 'Amelia', 'Mikaere', 'Ava', 'Ethan'),
        ' ', ELT(1 + FLOOR(n / 8), 'Field', 'Faulkner', 'Tai')
    ),
    IF(MOD(n, 2) = 0, 'Female', 'Male'),
    CONCAT('021 555 ', 3100 + n),
    459000 + n,
    CONCAT('doctor.', 91000 + n, '@example.test'),
    ELT(1 + MOD(n, 3), 'Consultant', 'Specialist', 'Registrar'),
    'Provides outpatient appointments and follow-up consultations.',
    ELT(1 + MOD(n, 12), 'Neurology', 'Pediatrics', 'Cardiology', 'Orthopedics',
        'Dermatology', 'Endocrinology', 'Gastroenterology', 'Gynecology', 'ENT',
        'Ophthalmology', 'General Surgery', 'Rehabilitation'),
    1, 55 + 5 * MOD(n, 8), 10, 38 + MOD(n, 13), (38 + MOD(n, 13)) / 10, TRUE
FROM demo_sequence
WHERE n < 24
ON DUPLICATE KEY UPDATE
    d_password = IF(doctor.demo_fixture, VALUES(d_password), doctor.d_password),
    d_name = IF(doctor.demo_fixture, VALUES(d_name), doctor.d_name),
    d_gender = IF(doctor.demo_fixture, VALUES(d_gender), doctor.d_gender),
    d_phone = IF(doctor.demo_fixture, VALUES(d_phone), doctor.d_phone),
    d_card = IF(doctor.demo_fixture, VALUES(d_card), doctor.d_card),
    d_email = IF(doctor.demo_fixture, VALUES(d_email), doctor.d_email),
    d_post = IF(doctor.demo_fixture, VALUES(d_post), doctor.d_post),
    d_introduction = IF(doctor.demo_fixture, VALUES(d_introduction), doctor.d_introduction),
    d_section = IF(doctor.demo_fixture, VALUES(d_section), doctor.d_section),
    d_state = IF(doctor.demo_fixture, VALUES(d_state), doctor.d_state),
    d_price = IF(doctor.demo_fixture, VALUES(d_price), doctor.d_price),
    d_people = IF(doctor.demo_fixture, VALUES(d_people), doctor.d_people),
    d_star = IF(doctor.demo_fixture, VALUES(d_star), doctor.d_star),
    d_avg_star = IF(doctor.demo_fixture, VALUES(d_avg_star), doctor.d_avg_star);

INSERT INTO patient
    (p_id, p_password, p_name, p_gender, p_phone, p_card, p_email, p_state, p_birthday, p_age, demo_fixture)
SELECT
    92000 + n,
    IF(n = 0, @fixture_password, NULL),
    CONCAT(
        ELT(1 + MOD(n, 12), 'Harper', 'Leo', 'Chloe', 'Jack', 'Mia', 'Ariki',
            'Grace', 'Theo', 'Ruby', 'Wiremu', 'Zoe', 'Oscar'),
        ' ',
        ELT(1 + FLOOR(n / 12), 'Taylor', 'Walker', 'Singh', 'Martin', 'Chen',
            'Rangi', 'Evans', 'Scott', 'Brown', 'Patel', 'Young', 'Reed',
            'Harris', 'Ellis', 'Morgan', 'King')
    ),
    IF(MOD(n, 2) = 0, 'Female', 'Male'),
    CONCAT('027 555 ', 4100 + n),
    CONCAT('ZZZ', LPAD(n + 100, 4, '0')),
    CONCAT('patient.', 92000 + n, '@example.test'),
    1, DATE_SUB(@demo_today, INTERVAL (2 + MOD(n * 7, 85)) YEAR), 2 + MOD(n * 7, 85), TRUE
FROM demo_sequence
WHERE n < 192
ON DUPLICATE KEY UPDATE
    p_password = IF(patient.demo_fixture, VALUES(p_password), patient.p_password),
    p_name = IF(patient.demo_fixture, VALUES(p_name), patient.p_name),
    p_gender = IF(patient.demo_fixture, VALUES(p_gender), patient.p_gender),
    p_phone = IF(patient.demo_fixture, VALUES(p_phone), patient.p_phone),
    p_card = IF(patient.demo_fixture, VALUES(p_card), patient.p_card),
    p_email = IF(patient.demo_fixture, VALUES(p_email), patient.p_email),
    p_state = IF(patient.demo_fixture, VALUES(p_state), patient.p_state),
    p_birthday = IF(patient.demo_fixture, VALUES(p_birthday), patient.p_birthday),
    p_age = IF(patient.demo_fixture, VALUES(p_age), patient.p_age);

INSERT INTO arrange (ar_id, ar_time, d_id, demo_fixture)
SELECT CONCAT(d.d_id, roster.roster_date), roster.roster_date, d.d_id, TRUE
FROM doctor d
CROSS JOIN (
    SELECT DATE_ADD(@demo_today, INTERVAL (n - 60) DAY) AS roster_date
    FROM demo_sequence WHERE n <= 105
) roster
WHERE d.d_id BETWEEN 91000 AND 91023
  AND d.demo_fixture
  AND d.d_state = 1
ON DUPLICATE KEY UPDATE ar_id = arrange.ar_id;

-- Existing empty legacy beds have no reliable provenance. Use new IDs for empty fixtures.
UPDATE bed b
JOIN doctor d ON d.d_id = b.d_id AND d.demo_fixture
JOIN patient p ON p.p_id = b.p_id AND p.demo_fixture
SET b.demo_fixture = TRUE
WHERE @adopt_legacy AND b.b_id BETWEEN 93000 AND 93007
  AND b.d_id = 91000 + (b.b_id - 93000) AND b.p_id = 92000 + (b.b_id - 93000)
  AND b.b_reason = ELT(1 + MOD(b.b_id - 93000, 4), 'Observation', 'Post-procedure monitoring',
      'Mobility assessment', 'Follow-up investigation');

DROP TEMPORARY TABLE IF EXISTS demo_bed;
CREATE TEMPORARY TABLE demo_bed LIKE bed;
INSERT INTO demo_bed (b_id, p_id, b_state, b_start, d_id, b_reason, version, demo_fixture)
SELECT
    IF(n < 8, 93000 + n, 95000 + n),
    IF(n < 8, p.p_id, -1),
    IF(n < 8, 1, 0),
    IF(n < 8, DATE_SUB(@demo_today, INTERVAL MOD(n, 5) DAY), NULL),
    IF(n < 8, d.d_id, -1),
    IF(n < 8, ELT(1 + MOD(n, 4), 'Observation', 'Post-procedure monitoring',
        'Mobility assessment', 'Follow-up investigation'), NULL),
    0, TRUE
FROM demo_sequence
LEFT JOIN doctor d ON d.d_id = 91000 + n AND d.demo_fixture
LEFT JOIN patient p ON p.p_id = 92000 + n AND p.demo_fixture
WHERE n < 24 AND (n >= 8 OR (d.d_id IS NOT NULL AND p.p_id IS NOT NULL));

UPDATE bed b
JOIN demo_bed fixture ON fixture.b_id = b.b_id
LEFT JOIN doctor d ON d.d_id = b.d_id
LEFT JOIN patient p ON p.p_id = b.p_id
SET b.p_id = fixture.p_id, b.b_state = fixture.b_state, b.b_start = fixture.b_start,
    b.d_id = fixture.d_id, b.b_reason = fixture.b_reason, b.version = COALESCE(b.version, 0) + 1
WHERE b.demo_fixture
  AND (b.d_id IS NULL OR b.d_id = -1 OR d.demo_fixture)
  AND (b.p_id IS NULL OR b.p_id = -1 OR p.demo_fixture);

INSERT INTO bed (b_id, p_id, b_state, b_start, d_id, b_reason, version, demo_fixture)
SELECT b_id, p_id, b_state, b_start, d_id, b_reason, version, demo_fixture FROM demo_bed
ON DUPLICATE KEY UPDATE b_id = bed.b_id;

DROP TEMPORARY TABLE IF EXISTS demo_orders;
CREATE TEMPORARY TABLE demo_orders LIKE orders;
INSERT INTO demo_orders
    (o_id, p_id, d_id, o_record, o_start, o_end, o_state,
     o_drug, o_check, o_total_price, o_price_state, o_advice)
SELECT
    9400000 + n, p.p_id, d.d_id,
    ELT(1 + MOD(n, 5), 'Routine follow-up', 'Headache assessment',
        'Joint pain review', 'Respiratory review', 'General check-up'),
    CONCAT(visit_date, ' ', ELT(1 + MOD(n, 6),
        '08:30-09:30', '09:30-10:30', '10:30-11:30',
        '14:30-15:30', '15:30-16:30', '16:30-17:30')),
    CONCAT(visit_date, ' 18:00:00'), 1,
    IF(MOD(n, 3) = 0, 'Paracetamol*4.5(NZD)*1  Drug total 4.50 NZD ', ''),
    IF(MOD(n, 2) = 0, 'CBC*45(NZD)  Exam total 45.00 NZD ', ''),
    IF(MOD(n, 4) = 0, 45 + IF(MOD(n, 3) = 0, 4.50, 0), 0),
    IF(MOD(n, 4) = 0, 0, 1),
    ELT(1 + MOD(n, 3), 'Follow-up appointment recorded for the demo.',
        'Review results at the next appointment.', 'Visit summary available.')
FROM (
    SELECT n, DATE_SUB(@demo_today, INTERVAL (1 + MOD(n * 7 + FLOOR(n / 11), 60)) DAY) AS visit_date
    FROM demo_sequence
) historical
JOIN doctor d ON d.d_id = 91000 + MOD(n * 7, 24) AND d.demo_fixture
JOIN patient p ON p.p_id = 92000 + MOD(n * 37, 192) AND p.demo_fixture;

INSERT INTO demo_orders (o_id, p_id, d_id, o_start, o_state, o_price_state)
SELECT
    9401000 + n, p.p_id, d.d_id,
    CONCAT(DATE_ADD(@demo_today, INTERVAL FLOOR(n / 12) DAY), ' ',
        IF(MOD(FLOOR(n / 6), 2) = 0, '09:30-10:30', '14:30-15:30')),
    0, 0
FROM demo_sequence
JOIN doctor d ON d.d_id = 91000 + MOD(n, 6) AND d.demo_fixture
JOIN patient p ON p.p_id = 92001 + n AND p.demo_fixture
WHERE n < 72;

INSERT INTO demo_orders
    (o_id, p_id, d_id, o_record, o_start, o_end, o_state,
     o_drug, o_check, o_total_price, o_price_state, o_advice)
SELECT
    9402000 + n, p.p_id, d.d_id,
    ELT(n + 1, 'Follow-up consultation', 'Outpatient review'),
    CONCAT(DATE_ADD(@demo_today, INTERVAL ELT(n + 1, -4, -2, 2) DAY), ' ',
        ELT(n + 1, '08:30-09:30', '14:30-15:30', '10:30-11:30')),
    CONCAT(DATE_SUB(@demo_today, INTERVAL ELT(n + 1, 4, 2) DAY), ' ',
        ELT(n + 1, '09:10:00', '15:20:00')),
    IF(n < 2, 1, 0), IF(n < 2, '', NULL),
    ELT(n + 1, 'CBC*45(NZD)  Exam total 45.00 NZD ', 'ECG*75(NZD)  Exam total 75.00 NZD '),
    ELT(n + 1, 0, 75), IF(n = 0, 1, 0),
    ELT(n + 1, 'Visit complete.', 'Results ready for review.')
FROM demo_sequence
JOIN doctor d ON d.d_id = 91000 AND d.demo_fixture
JOIN patient p ON p.p_id = 92000 AND p.demo_fixture
WHERE n < 3;

-- Orders inserted by the old seed used fixed IDs and synthetic account pairs.
UPDATE orders o
JOIN demo_orders fixture ON fixture.o_id = o.o_id AND fixture.p_id = o.p_id AND fixture.d_id = o.d_id
SET o.demo_fixture = TRUE
WHERE @adopt_legacy;

UPDATE orders o
JOIN demo_orders fixture ON fixture.o_id = o.o_id AND fixture.p_id = o.p_id AND fixture.d_id = o.d_id
SET o.o_record = fixture.o_record, o.o_start = fixture.o_start, o.o_end = fixture.o_end,
    o.o_state = fixture.o_state, o.o_drug = fixture.o_drug, o.o_check = fixture.o_check,
    o.o_total_price = fixture.o_total_price, o.o_price_state = fixture.o_price_state,
    o.o_advice = fixture.o_advice
WHERE o.demo_fixture;

INSERT INTO orders
    (o_id, p_id, d_id, o_record, o_start, o_end, o_state,
     o_drug, o_check, o_total_price, o_price_state, o_advice, demo_fixture)
SELECT o_id, p_id, d_id, o_record, o_start, o_end, o_state,
       o_drug, o_check, o_total_price, o_price_state, o_advice, TRUE
FROM demo_orders
ON DUPLICATE KEY UPDATE o_id = orders.o_id;

-- The catalogue uses the same stock and fees in each reset.
INSERT INTO drug (dr_id, dr_name, dr_price, dr_number, dr_publisher, dr_unit, demo_fixture)
VALUES
    (101, 'Ibuprofen', 6.50, 80, 'Demo Pharmacy', 'Box', TRUE),
    (102, 'Cetirizine', 8.00, 45, 'Demo Pharmacy', 'Pack', TRUE),
    (103, 'Loratadine', 9.50, 15, 'Demo Pharmacy', 'Pack', TRUE),
    (104, 'Omeprazole', 12.00, 30, 'Demo Pharmacy', 'Box', TRUE),
    (105, 'Vitamin D', 7.00, 65, 'Demo Pharmacy', 'Bottle', TRUE),
    (106, 'Oral rehydration salts', 5.50, 0, 'Demo Pharmacy', 'Box', TRUE),
    (107, 'Saline nasal spray', 6.00, 18, 'Demo Pharmacy', 'Bottle', TRUE),
    (108, 'Hydrocortisone cream', 11.00, 3, 'Demo Pharmacy', 'Tube', TRUE),
    (109, 'Ferrous sulphate', 9.00, 42, 'Demo Pharmacy', 'Box', TRUE),
    (110, 'Folic acid', 6.50, 120, 'Demo Pharmacy', 'Box', TRUE),
    (111, 'Calcium carbonate', 8.50, 24, 'Demo Pharmacy', 'Bottle', TRUE),
    (112, 'Artificial tears', 12.50, 33, 'Demo Pharmacy', 'Bottle', TRUE),
    (113, 'Zinc oxide cream', 6.00, 12, 'Demo Pharmacy', 'Tube', TRUE),
    (114, 'Electrolyte solution', 5.00, 50, 'Demo Pharmacy', 'Bottle', TRUE),
    (115, 'Emollient cream', 10.00, 11, 'Demo Pharmacy', 'Tube', TRUE)
ON DUPLICATE KEY UPDATE
    dr_name = IF(drug.demo_fixture, VALUES(dr_name), drug.dr_name),
    dr_price = IF(drug.demo_fixture, VALUES(dr_price), drug.dr_price),
    dr_number = IF(drug.demo_fixture, VALUES(dr_number), drug.dr_number),
    dr_publisher = IF(drug.demo_fixture, VALUES(dr_publisher), drug.dr_publisher),
    dr_unit = IF(drug.demo_fixture, VALUES(dr_unit), drug.dr_unit);

-- Legacy exam rows had no distinguishing marker. Use dedicated exam records.
INSERT INTO checks (ch_id, ch_name, ch_price, demo_fixture)
VALUES
    (95001, 'Lipid Panel (Demo)', 48.00, TRUE), (95002, 'Urinalysis (Demo)', 26.00, TRUE),
    (95003, 'Renal Function (Demo)', 52.00, TRUE), (95004, 'Spirometry (Demo)', 110.00, TRUE),
    (95005, 'Audiometry (Demo)', 85.00, TRUE), (95006, 'HbA1c (Demo)', 35.00, TRUE),
    (95007, 'C-Reactive Protein (Demo)', 34.00, TRUE), (95008, 'Bone Density Scan (Demo)', 210.00, TRUE),
    (95009, 'Vitamin B12 (Demo)', 40.00, TRUE), (95010, 'Iron Studies (Demo)', 62.00, TRUE),
    (95011, 'Peak Flow Assessment (Demo)', 39.00, TRUE), (95012, 'Sleep Study (Demo)', 490.00, TRUE)
ON DUPLICATE KEY UPDATE
    ch_name = IF(checks.demo_fixture, VALUES(ch_name), checks.ch_name),
    ch_price = IF(checks.demo_fixture, VALUES(ch_price), checks.ch_price);

-- Preserve scheduled dates with any appointments, including bookings made by real users.
DELETE a FROM arrange a
JOIN doctor d ON d.d_id = a.d_id AND d.demo_fixture
WHERE a.demo_fixture AND a.ar_time < DATE_SUB(@demo_today, INTERVAL 60 DAY)
  AND NOT EXISTS (
    SELECT 1 FROM orders o WHERE o.d_id = a.d_id AND o.o_start LIKE CONCAT(a.ar_time, ' %')
  );

DROP TEMPORARY TABLE demo_orders;
DROP TEMPORARY TABLE demo_bed;
DROP TEMPORARY TABLE demo_sequence;
