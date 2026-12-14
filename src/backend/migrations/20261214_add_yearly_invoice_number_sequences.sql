CREATE TABLE IF NOT EXISTS invoice_number_sequences (
  invoice_year smallint unsigned NOT NULL,
  last_number int unsigned NOT NULL DEFAULT 0,
  PRIMARY KEY (invoice_year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO invoice_number_sequences (invoice_year, last_number)
SELECT CAST(SUBSTRING(invoice_no, 5, 4) AS UNSIGNED),
       MAX(CAST(SUBSTRING(invoice_no, 10) AS UNSIGNED))
  FROM invoices
 WHERE invoice_no REGEXP '^INV-[0-9]{4}-[0-9]+$'
 GROUP BY CAST(SUBSTRING(invoice_no, 5, 4) AS UNSIGNED)
ON DUPLICATE KEY UPDATE
  last_number = GREATEST(last_number, VALUES(last_number));
