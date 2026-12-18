DELIMITER $$

CREATE FUNCTION fn_available_seats (p_event_id BIGINT)
RETURNS INT
READS SQL DATA
BEGIN
  DECLARE v_max INT DEFAULT 0;
  DECLARE v_taken INT DEFAULT 0;
  DECLARE v_found BOOLEAN DEFAULT TRUE;

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = FALSE;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION RETURN -1;

  SELECT max_capacity INTO v_max
  FROM event
  WHERE event_id = p_event_id;

  IF NOT v_found THEN
    RETURN -1;
  END IF;

  SELECT COUNT(*) INTO v_taken
  FROM registration
  WHERE event_id = p_event_id AND attendance_status <> 'Cancelled';

  RETURN v_max - v_taken;
END$$

CREATE FUNCTION fn_event_funding_total (p_event_id BIGINT)
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
  DECLARE v_exists INT DEFAULT 0;
  DECLARE v_total DECIMAL(12,2) DEFAULT 0;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION RETURN -1;

  SELECT COUNT(*) INTO v_exists
  FROM event
  WHERE event_id = p_event_id;

  IF v_exists = 0 THEN
    RETURN -1;
  END IF;

  SELECT COALESCE(SUM(contribution_amount), 0) INTO v_total
  FROM event_sponsor
  WHERE event_id = p_event_id;

  RETURN v_total;
END$$

DELIMITER ;
