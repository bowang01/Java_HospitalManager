-- Add fictional records to the existing hospital_manager schema.
-- Reserved identifiers allow repeat imports without overwriting records.
SET @demo_today = CURRENT_DATE();
SET @fixture_password = '3d7dd7b26500bd0595573b651d0080fd';

DROP TEMPORARY TABLE IF EXISTS demo_sequence;
CREATE TEMPORARY TABLE demo_sequence (n INT PRIMARY KEY);
INSERT INTO demo_sequence (n)
WITH RECURSIVE sequence_numbers AS (
    SELECT 0 AS n
    UNION ALL
    SELECT n + 1 FROM sequence_numbers WHERE n < 359
)
SELECT n FROM sequence_numbers;

START TRANSACTION;

INSERT INTO admini (a_id, a_password, a_name, a_email)
VALUES (22401990, '123456', 'Demo Administrator', 'admin.demo@example.test')
ON DUPLICATE KEY UPDATE a_id = admini.a_id;

-- The bed workflow uses these sentinel rows for available beds.
INSERT INTO doctor (d_id, d_state) VALUES (-1, 1)
ON DUPLICATE KEY UPDATE d_id = doctor.d_id;

INSERT INTO patient (p_id, p_state) VALUES (-1, 1)
ON DUPLICATE KEY UPDATE p_id = patient.p_id;

INSERT INTO doctor
    (d_id, d_password, d_name, d_gender, d_phone, d_card, d_email, d_post, d_introduction,
     d_section, d_state, d_price, d_people, d_star, d_avg_star)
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
    1, 55 + 5 * MOD(n, 8), 10, 38 + MOD(n, 13), (38 + MOD(n, 13)) / 10
FROM demo_sequence
WHERE n < 24
ON DUPLICATE KEY UPDATE d_id = doctor.d_id;

INSERT INTO patient
    (p_id, p_password, p_name, p_gender, p_phone, p_card, p_email, p_state, p_birthday, p_age)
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
    1, DATE_SUB(@demo_today, INTERVAL (2 + MOD(n * 7, 85)) YEAR), 2 + MOD(n * 7, 85)
FROM demo_sequence
WHERE n < 192
ON DUPLICATE KEY UPDATE p_id = patient.p_id;

INSERT INTO arrange (ar_id, ar_time, d_id)
SELECT CONCAT(d.d_id, roster.roster_date), roster.roster_date, d.d_id
FROM doctor d
CROSS JOIN (
    SELECT DATE_ADD(@demo_today, INTERVAL (n - 60) DAY) AS roster_date
    FROM demo_sequence WHERE n <= 105
) roster
WHERE d.d_id BETWEEN 91000 AND 91023
  AND d.d_email = CONCAT('doctor.', d.d_id, '@example.test')
  AND d.d_state = 1
ON DUPLICATE KEY UPDATE ar_id = arrange.ar_id;

INSERT INTO bed (b_id, p_id, b_state, b_start, d_id, b_reason, version)
SELECT
    93000 + n,
    IF(n < 8, p.p_id, -1),
    IF(n < 8, 1, 0),
    IF(n < 8, DATE_SUB(@demo_today, INTERVAL MOD(n, 5) DAY), NULL),
    IF(n < 8, d.d_id, -1),
    IF(n < 8, ELT(1 + MOD(n, 4), 'Observation', 'Post-procedure monitoring',
        'Mobility assessment', 'Follow-up investigation'), NULL),
    0
FROM demo_sequence
LEFT JOIN doctor d ON d.d_id = 91000 + n AND d.d_email = CONCAT('doctor.', d.d_id, '@example.test')
LEFT JOIN patient p ON p.p_id = 92000 + n AND p.p_email = CONCAT('patient.', p.p_id, '@example.test')
WHERE n < 24 AND (n >= 8 OR (d.d_id IS NOT NULL AND p.p_id IS NOT NULL))
ON DUPLICATE KEY UPDATE b_id = bed.b_id;

INSERT INTO orders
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
JOIN doctor d ON d.d_id = 91000 + MOD(n * 7, 24) AND d.d_email = CONCAT('doctor.', d.d_id, '@example.test')
JOIN patient p ON p.p_id = 92000 + MOD(n * 37, 192) AND p.p_email = CONCAT('patient.', p.p_id, '@example.test')
ON DUPLICATE KEY UPDATE o_id = orders.o_id;

INSERT INTO orders (o_id, p_id, d_id, o_start, o_state, o_price_state)
SELECT
    9401000 + n, p.p_id, d.d_id,
    CONCAT(DATE_ADD(@demo_today, INTERVAL FLOOR(n / 12) DAY), ' ',
        IF(MOD(FLOOR(n / 6), 2) = 0, '09:30-10:30', '14:30-15:30')),
    0, 0
FROM demo_sequence
JOIN doctor d ON d.d_id = 91000 + MOD(n, 6) AND d.d_email = CONCAT('doctor.', d.d_id, '@example.test')
JOIN patient p ON p.p_id = 92001 + n AND p.p_email = CONCAT('patient.', p.p_id, '@example.test')
WHERE n < 72
ON DUPLICATE KEY UPDATE o_id = orders.o_id;

INSERT INTO orders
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
JOIN doctor d ON d.d_id = 91000 AND d.d_email = 'doctor.91000@example.test'
JOIN patient p ON p.p_id = 92000 AND p.p_email = 'patient.92000@example.test'
WHERE n < 3
ON DUPLICATE KEY UPDATE o_id = orders.o_id;

INSERT INTO drug (dr_id, dr_name, dr_price, dr_number, dr_publisher, dr_unit)
VALUES
    (101, 'Ibuprofen', 6.50, 80, 'Demo Pharmacy', 'Box'),
    (102, 'Cetirizine', 8.00, 45, 'Demo Pharmacy', 'Pack'),
    (103, 'Loratadine', 9.50, 15, 'Demo Pharmacy', 'Pack'),
    (104, 'Omeprazole', 12.00, 30, 'Demo Pharmacy', 'Box'),
    (105, 'Vitamin D', 7.00, 65, 'Demo Pharmacy', 'Bottle'),
    (106, 'Oral rehydration salts', 5.50, 0, 'Demo Pharmacy', 'Box'),
    (107, 'Saline nasal spray', 6.00, 18, 'Demo Pharmacy', 'Bottle'),
    (108, 'Hydrocortisone cream', 11.00, 3, 'Demo Pharmacy', 'Tube'),
    (109, 'Ferrous sulphate', 9.00, 42, 'Demo Pharmacy', 'Box'),
    (110, 'Folic acid', 6.50, 120, 'Demo Pharmacy', 'Box'),
    (111, 'Calcium carbonate', 8.50, 24, 'Demo Pharmacy', 'Bottle'),
    (112, 'Artificial tears', 12.50, 33, 'Demo Pharmacy', 'Bottle'),
    (113, 'Zinc oxide cream', 6.00, 12, 'Demo Pharmacy', 'Tube'),
    (114, 'Electrolyte solution', 5.00, 50, 'Demo Pharmacy', 'Bottle'),
    (115, 'Emollient cream', 10.00, 11, 'Demo Pharmacy', 'Tube')
ON DUPLICATE KEY UPDATE dr_id = drug.dr_id;

INSERT INTO checks (ch_id, ch_name, ch_price)
VALUES
    (101, 'Lipid Panel', 48.00), (102, 'Urinalysis', 26.00),
    (103, 'Renal Function', 52.00), (104, 'Spirometry', 110.00),
    (105, 'Audiometry', 85.00), (106, 'HbA1c', 35.00),
    (107, 'C-Reactive Protein', 34.00), (108, 'Bone Density Scan', 210.00),
    (109, 'Vitamin B12', 40.00), (110, 'Iron Studies', 62.00),
    (111, 'Peak Flow Assessment', 39.00), (112, 'Sleep Study', 490.00)
ON DUPLICATE KEY UPDATE ch_id = checks.ch_id;

COMMIT;
DROP TEMPORARY TABLE demo_sequence;
