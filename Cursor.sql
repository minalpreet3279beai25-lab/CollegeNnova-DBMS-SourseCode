DELIMITER $$

CREATE PROCEDURE sp_queue_event_reminders (OUT p_alerts_created INT)
BEGIN
  DECLARE v_done BOOLEAN DEFAULT FALSE;
  DECLARE v_event_id BIGINT;
  DECLARE v_title VARCHAR(180);
  DECLARE v_start DATETIME;
  DECLARE v_msg TEXT;

  DECLARE cur_events CURSOR FOR
    SELECT event_id, title, start_time
    FROM event
    WHERE event_status = 'Approved';

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET p_alerts_created = -1;
  END;

  SET p_alerts_created = 0;
  START TRANSACTION;
  OPEN cur_events;

  read_loop: LOOP
    FETCH cur_events INTO v_event_id, v_title, v_start;
    IF v_done THEN
      LEAVE read_loop;
    END IF;

    SET v_msg = CONCAT('Reminder: ', v_title, ' starts on ',
                       DATE_FORMAT(v_start, '%d %b %Y, %h:%i %p'));

    IF NOT EXISTS (
      SELECT 1 FROM alert_notification
      WHERE event_id = v_event_id AND message_body = v_msg
    ) THEN
      INSERT INTO alert_notification
        (event_id, message_body, scheduled_time, channel_type, alert_status)
      VALUES
        (v_event_id, v_msg, DATE_SUB(v_start, INTERVAL 1 DAY), 'In-App', 'Queued');
      SET p_alerts_created = p_alerts_created + 1;
    END IF;
  END LOOP;

  CLOSE cur_events;
  COMMIT;
END$$

CREATE PROCEDURE sp_issue_event_certificates (
  IN p_event_id BIGINT,
  OUT p_certs_issued INT
)
BEGIN
  DECLARE v_done BOOLEAN DEFAULT FALSE;
  DECLARE v_reg_id BIGINT;

  DECLARE cur_attended CURSOR FOR
    SELECT r.registration_id
    FROM registration r
    WHERE r.event_id = p_event_id
      AND r.attendance_status = 'Attended'
      AND NOT EXISTS (
        SELECT 1 FROM certificate c WHERE c.registration_id = r.registration_id
      );

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET p_certs_issued = -1;
  END;

  SET p_certs_issued = 0;
  START TRANSACTION;
  OPEN cur_attended;

  cert_loop: LOOP
    FETCH cur_attended INTO v_reg_id;
    IF v_done THEN
      LEAVE cert_loop;
    END IF;

    INSERT INTO certificate
      (registration_id, certificate_seq_num, issue_date, verification_url)
    VALUES (
      v_reg_id,
      1,
      CURDATE(),
      CONCAT(
        'https://collegennova.edu/verify/CERT-',
        LPAD(p_event_id, 2, '0'), '-', LPAD(v_reg_id, 4, '0')
      )
    );
    SET p_certs_issued = p_certs_issued + 1;
  END LOOP;

  CLOSE cur_attended;
  COMMIT;
END$$

DELIMITER ;
