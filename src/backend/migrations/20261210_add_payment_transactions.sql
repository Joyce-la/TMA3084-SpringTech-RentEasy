-- Add a payment transaction header so one receipt can have multiple
-- allocation rows (for example, rental and deposit allocations).
-- Run once against the target database. Existing payment rows are copied
-- into one transaction each before the unique receipt index is removed.

CREATE TABLE payment_transactions (
  payment_transaction_id int unsigned NOT NULL AUTO_INCREMENT,
  receipt_number varchar(50) NOT NULL,
  total_amount decimal(10,2) NOT NULL,
  payment_method enum('cash','bank_transfer','online_transfer','other') NOT NULL,
  reference_no varchar(100) DEFAULT NULL,
  payment_date_time datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  notes text,
  created_at timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (payment_transaction_id),
  UNIQUE KEY uq_payment_transactions_receipt_number (receipt_number)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

ALTER TABLE payments
  ADD COLUMN payment_transaction_id int unsigned DEFAULT NULL AFTER payment_id;

INSERT INTO payment_transactions (
  receipt_number,
  total_amount,
  payment_method,
  reference_no,
  payment_date_time,
  notes
)
SELECT
  receipt_number,
  payment_amount,
  payment_method,
  reference_no,
  payment_date_time,
  notes
FROM payments;

UPDATE payments AS p
JOIN payment_transactions AS t
  ON t.receipt_number = p.receipt_number
SET p.payment_transaction_id = t.payment_transaction_id;

ALTER TABLE payments
  MODIFY COLUMN payment_transaction_id int unsigned NOT NULL,
  DROP INDEX receipt_number,
  ADD KEY idx_payments_transaction (payment_transaction_id),
  ADD CONSTRAINT fk_payments_transaction
    FOREIGN KEY (payment_transaction_id)
    REFERENCES payment_transactions (payment_transaction_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE;
