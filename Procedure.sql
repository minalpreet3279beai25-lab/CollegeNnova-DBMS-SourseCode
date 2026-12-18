DELIMITER $$

CREATE PROCEDURE sp_register_student (
  IN p_student_id BIGINT,
  IN p_event_id BIGINT,
  OUT p_result VARCHAR(150)
)
proc: BEGIN
  DECLARE v_status VARCHAR(12) DEFAULT NULL;
  DECLARE v_max INT DEFAULT 0;
  DECLARE v_count INT DEFAULT 0;

  DECLARE EXIT HANDLER FOR 1062
  BEGIN
    ROLLBACK;
    SET p_result = 'FAILED: student is already registered for this event.';
  END;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET p_result = 'FAILED: database error, registration rolled back.';
  END;

  START TRANSACTION;

  IF NOT EXISTS (SELECT 1 FROM student WHERE student_id = p_student_id) THEN
    ROLLBACK;
    SET p_result = 'FAILED: student not found.';
    LEAVE proc;
  END IF;

  SELECT event_status, max_capacity INTO v_status, v_max
  FROM event
  WHERE event_id = p_event_id
  FOR UPDATE;

  IF v_status IS NULL THEN
    ROLLBACK;
    SET p_result = 'FAILED: event not found.';
    LEAVE proc;
  END IF;

  IF v_status <> 'Approved' THEN
    ROLLBACK;
    SET p_result = CONCAT('FAILED: event is not open for registration (status: ', v_status, ').');
    LEAVE proc;
  END IF;

  SELECT COUNT(*) INTO v_count
  FROM registration
  WHERE event_id = p_event_id AND attendance_status <> 'Cancelled';

  IF v_count >= v_max THEN
    ROLLBACK;
    SET p_result = 'FAILED: event is full.';
    LEAVE proc;
  END IF;

  INSERT INTO registration
    (student_id, event_id, registration_date, confirmation_code, attendance_status)
  VALUES (
    p_student_id,
    p_event_id,
    NOW(),
    CONCAT('CNV-E', p_event_id, 'S', p_student_id, '-', DATE_FORMAT(NOW(), '%y%m%d%H%i%s')),
    'Confirmed'
  );

  COMMIT;
  SET p_result = CONCAT('SUCCESS: registration confirmed. Seats left: ', (v_max - v_count - 1));
END$$

CREATE PROCEDURE sp_change_event_status (
  IN p_event_id BIGINT,
  IN p_new_status VARCHAR(12),
  OUT p_result VARCHAR(150)
)
proc: BEGIN
  DECLARE v_old VARCHAR(12) DEFAULT NULL;
  DECLARE v_title VARCHAR(180);
  DECLARE v_msg TEXT;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
    ROLLBACK;
    SET p_result = CONCAT('FAILED: ', v_msg);
  END;

  IF p_new_status NOT IN ('Draft', 'Approved', 'Ongoing', 'Completed', 'Cancelled') THEN
    SET p_result = 'FAILED: invalid status value.';
    LEAVE proc;
  END IF;

  START TRANSACTION;

  SELECT event_status, title INTO v_old, v_title
  FROM event
  WHERE event_id = p_event_id
  FOR UPDATE;

  IF v_old IS NULL THEN
    ROLLBACK;
    SET p_result = 'FAILED: event not found.';
    LEAVE proc;
  END IF;

  UPDATE event
  SET event_status = p_new_status,
      approval_date = IF(p_new_status = 'Approved', CURDATE(), approval_date)
  WHERE event_id = p_event_id;

  IF p_new_status = 'Cancelled' THEN
    UPDATE registration
    SET attendance_status = 'Cancelled'
    WHERE event_id = p_event_id AND attendance_status IN ('Pending', 'Confirmed');
  END IF;

  IF p_new_status IN ('Approved', 'Cancelled') THEN
    INSERT INTO alert_notification
      (event_id, message_body, scheduled_time, channel_type, alert_status)
    VALUES (
      p_event_id,
      CONCAT(
        v_title,
        IF(p_new_status = 'Approved', ' has been approved. Registrations are open.', ' has been cancelled.')
      ),
      NOW(),
      'Email',
      'Queued'
    );
  END IF;

  COMMIT;
  SET p_result = CONCAT('SUCCESS: ', v_title, ' status changed from ', v_old, ' to ', p_new_status, '.');
END$$

DELIMITER ;
