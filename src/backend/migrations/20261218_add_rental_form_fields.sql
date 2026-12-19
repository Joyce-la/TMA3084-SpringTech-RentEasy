-- Store every field from the Create New Rental form.
ALTER TABLE customers
  ADD COLUMN emergency_contact varchar(20) DEFAULT NULL AFTER phone;

ALTER TABLE rentals
  ADD COLUMN discount decimal(10,2) NOT NULL DEFAULT '0.00' AFTER driver_cost,
  ADD COLUMN driver_phone varchar(20) DEFAULT NULL AFTER driver_name,
  ADD COLUMN document_url varchar(2048) DEFAULT NULL AFTER notes,
  ADD COLUMN document_name varchar(255) DEFAULT NULL AFTER document_url;