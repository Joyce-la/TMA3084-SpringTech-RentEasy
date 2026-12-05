-- Run once against the development database before using vehicle photo URLs.
ALTER TABLE vehicles
  ADD COLUMN photo_url varchar(2048) DEFAULT NULL AFTER road_tax_expiry_date;
