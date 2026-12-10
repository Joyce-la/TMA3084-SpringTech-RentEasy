-- Track whether an in-app Payments reminder has been read by staff.
ALTER TABLE reminders
  ADD COLUMN read_at datetime DEFAULT NULL AFTER sent_at,
  ADD KEY idx_reminder_in_app_read (reminder_type, read_at, schedule_datetime);
