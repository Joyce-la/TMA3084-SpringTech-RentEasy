-- Payments invoice API test data.
-- Safe to run repeatedly: these rows use reserved SEED markers and fixed
-- identifiers. Requires the existing schema and the payment_transactions
-- migration to have been applied.

START TRANSACTION;

INSERT INTO users (firebase_uid, full_name, email, phone, role, account_status)
VALUES (
  'seed-invoice-pdf-test-user',
  'Invoice PDF Test Staff',
  'invoice-pdf-seed@example.invalid',
  '+601155500001',
  'staff',
  'active'
)
ON DUPLICATE KEY UPDATE user_id = LAST_INSERT_ID(user_id);
SET @seed_user_id = LAST_INSERT_ID();

INSERT INTO customers (full_name, ic_no, phone, email, address,
  driving_license_no, license_expiry_date)
SELECT
  'Invoice PDF Test Customer',
  'SEED-IC-001',
  '+601155500002',
  'invoice-pdf-customer@example.invalid',
  'Test address, Kuala Lumpur',
  'SEED-LICENSE-001',
  '2030-12-31'
WHERE NOT EXISTS (
  SELECT 1 FROM customers WHERE email = 'invoice-pdf-customer@example.invalid'
);
SET @seed_customer_id = (
  SELECT customer_id FROM customers
  WHERE email = 'invoice-pdf-customer@example.invalid'
  ORDER BY customer_id LIMIT 1
);

INSERT INTO vehicles (plate_no, model, category, status,
  insurance_no, insurance_expiry_date, road_tax_expiry_date)
VALUES (
  'SEED-INV-001',
  'Test Sedan',
  'Sedan',
  'available',
  'SEED-INSURANCE-001',
  '2030-12-31',
  '2030-12-31'
)
ON DUPLICATE KEY UPDATE vehicle_id = LAST_INSERT_ID(vehicle_id);
SET @seed_vehicle_id = LAST_INSERT_ID();

INSERT INTO rentals (customer_id, user_id, vehicle_id, rental_category,
  start_datetime, end_datetime, rental_price, is_outstation,
  outstation_details, has_driver, driver_cost, rental_total, status, notes)
SELECT
  @seed_customer_id,
  @seed_user_id,
  @seed_vehicle_id,
  'Daily',
  '2026-12-01 09:00:00',
  '2026-12-04 09:00:00',
  600.00,
  0,
  NULL,
  0,
  0.00,
  790.00,
  'completed',
  'SEED: INVOICE-PDF-TEST-20261210'
WHERE NOT EXISTS (
  SELECT 1 FROM rentals WHERE notes = 'SEED: INVOICE-PDF-TEST-20261210'
);
SET @seed_rental_id = (
  SELECT rental_id FROM rentals
  WHERE notes = 'SEED: INVOICE-PDF-TEST-20261210'
  ORDER BY rental_id LIMIT 1
);

INSERT INTO rental_charges (rental_id, charge_type, amount, description)
SELECT @seed_rental_id, charge_type, amount, description
FROM (
  SELECT 'delivery' AS charge_type, 40.00 AS amount,
    'SEED: INVOICE-PDF-TEST delivery' AS description
  UNION ALL SELECT 'pickup', 30.00,
    'SEED: INVOICE-PDF-TEST pickup'
  UNION ALL SELECT 'outstation', 20.00,
    'SEED: INVOICE-PDF-TEST outstation'
  UNION ALL SELECT 'other', 100.00,
    'SEED: INVOICE-PDF-TEST add-on'
) AS seed_charges
WHERE NOT EXISTS (
  SELECT 1 FROM rental_charges c
  WHERE c.rental_id = @seed_rental_id
    AND c.description = seed_charges.description
);

INSERT INTO deposits (rental_id, deposit_amount, status, description)
VALUES (@seed_rental_id, 100.00, 'holding', 'SEED: invoice PDF test deposit')
ON DUPLICATE KEY UPDATE
  deposit_id = LAST_INSERT_ID(deposit_id),
  deposit_amount = VALUES(deposit_amount),
  status = VALUES(status),
  description = VALUES(description);
SET @seed_deposit_id = LAST_INSERT_ID();
DELETE FROM deposit_deductions WHERE deposit_id = @seed_deposit_id;
UPDATE deposits SET checking_start_datetime = NULL, refund_due_datetime = NULL,
  is_deducted = 0, refunded_amount = 0.00
WHERE deposit_id = @seed_deposit_id;

-- Reuse this seed rental's invoice number on reruns; otherwise use the next
-- available yearly invoice sequence, e.g. INV-2026-000001.
SET @seed_invoice_year = YEAR(
  CONVERT_TZ(UTC_TIMESTAMP(), '+00:00', '+08:00')
);
SET @seed_invoice_next_number = GREATEST(
  COALESCE(
    (
      SELECT last_number FROM invoice_number_sequences
      WHERE invoice_year = @seed_invoice_year
    ),
    0
  ),
  COALESCE(
    (
      SELECT MAX(CAST(SUBSTRING(invoice_no, 10) AS UNSIGNED))
      FROM invoices
      WHERE invoice_no REGEXP CONCAT(
        '^INV-', @seed_invoice_year, '-[0-9]+$'
      )
    ),
    0
  )
) + 1;
SET @seed_invoice_no = COALESCE(
  (
    SELECT invoice_no FROM invoices
    WHERE rental_id = @seed_rental_id
    ORDER BY invoice_id LIMIT 1
  ),
  CONCAT(
    'INV-', @seed_invoice_year, '-',
    LPAD(
      @seed_invoice_next_number,
      GREATEST(
        6,
        CHAR_LENGTH(CAST(@seed_invoice_next_number AS CHAR))
      ),
      '0'
    )
  )
);

INSERT INTO invoices (rental_id, invoice_no, rental_total, deposit_amount,
  total_amount, paid_amount, payment_status, issue_date)
VALUES (
  @seed_rental_id,
  @seed_invoice_no,
  790.00,
  100.00,
  890.00,
  400.00,
  'partially_paid',
  '2026-12-01 09:00:00'
)
ON DUPLICATE KEY UPDATE invoice_id = LAST_INSERT_ID(invoice_id);
SET @seed_invoice_id = LAST_INSERT_ID();

INSERT INTO invoice_number_sequences (invoice_year, last_number)
SELECT @seed_invoice_year, CAST(SUBSTRING(@seed_invoice_no, 10) AS UNSIGNED)
 WHERE @seed_invoice_no REGEXP CONCAT(
   '^INV-', @seed_invoice_year, '-[0-9]+$'
 )
ON DUPLICATE KEY UPDATE
  last_number = GREATEST(last_number, VALUES(last_number));

INSERT INTO payment_transactions (receipt_number, total_amount, payment_method,
  reference_no, payment_date_time, notes)
VALUES (
  'RCT-SEED-PDF-001',
  400.00,
  'bank_transfer',
  'SEED-REF-PDF-001',
  '2026-12-01 10:00:00',
  'SEED: invoice PDF test receipt'
)
ON DUPLICATE KEY UPDATE
  payment_transaction_id = LAST_INSERT_ID(payment_transaction_id),
  total_amount = VALUES(total_amount),
  payment_method = VALUES(payment_method),
  reference_no = VALUES(reference_no),
  payment_date_time = VALUES(payment_date_time),
  notes = VALUES(notes);
SET @seed_transaction_id = LAST_INSERT_ID();

-- Reset only the reserved seed receipt's allocations before recreating them.
DELETE FROM payments WHERE payment_transaction_id = @seed_transaction_id;

INSERT INTO payments (payment_transaction_id, invoice_id, deposit_id,
  payment_type, payment_amount, payment_method, reference_no,
  payment_date_time, receipt_number, notes)
VALUES
  (@seed_transaction_id, @seed_invoice_id, NULL, 'rental', 300.00,
   'bank_transfer', 'SEED-REF-PDF-001', '2026-12-01 10:00:00',
   'RCT-SEED-PDF-001', 'SEED: rental allocation'),
  (@seed_transaction_id, @seed_invoice_id, @seed_deposit_id, 'deposit', 100.00,
   'bank_transfer', 'SEED-REF-PDF-001', '2026-12-01 10:00:00',
   'RCT-SEED-PDF-001', 'SEED: deposit allocation');

UPDATE invoices SET rental_total = 790.00, deposit_amount = 100.00,
  total_amount = 890.00, paid_amount = 400.00,
  payment_status = 'partially_paid'
WHERE invoice_id = @seed_invoice_id;

COMMIT;

SELECT
  @seed_user_id AS user_id,
  @seed_customer_id AS customer_id,
  @seed_vehicle_id AS vehicle_id,
  @seed_rental_id AS rental_id,
  @seed_invoice_id AS invoice_id,
  @seed_deposit_id AS deposit_id,
  @seed_transaction_id AS payment_transaction_id,
  @seed_invoice_no AS invoice_no,
  'RCT-SEED-PDF-001' AS receipt_number;
