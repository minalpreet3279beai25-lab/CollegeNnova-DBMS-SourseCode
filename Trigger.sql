DELIMITER $$

CREATE TRIGGER trg_event_before_update
BEFORE UPDATE ON event
FOR EACH ROW
BEGIN
  DECLARE v_seats INT;

  IF OLD.event_status IN ('Completed', 'Cancelled')
     AND NEW.event_status <> OLD.event_status THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Completed or Cancelled events cannot change status.';
  END IF;

  SELECT seating_capacity INTO v_seats
  FROM venue
  WHERE venue_id = NEW.venue_id;

  IF NEW.max_capacity > v_seats THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Max_Capacity cannot exceed the venue Seating_Capacity.';
  END IF;
END$$

CREATE TRIGGER trg_certificate_before_insert
BEFORE INSERT ON certificate
FOR EACH ROW
BEGIN
  DECLARE v_status VARCHAR(20) DEFAULT NULL;

  SELECT attendance_status INTO v_status
  FROM registration
  WHERE registration_id = NEW.registration_id;

  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Registration not found for this certificate.';
  ELSEIF v_status <> 'Attended' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Certificate can be issued only for a registration with attendance Attended.';
  END IF;
END$$

DELIMITER ;
