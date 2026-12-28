-- ============================================================
-- 03_triggers.sql  触发器：把"业务规则"下沉到数据库
-- 注意：mysql 命令行执行时需要 DELIMITER，图形工具里可直接整段跑
-- ============================================================
USE campus_iam;

DROP TRIGGER IF EXISTS trg_ur_check_status;
DROP TRIGGER IF EXISTS trg_user_after_delete;

DELIMITER //

-- 规则 1：停用账号不允许被授权（应用层可能漏判，库层再兜一次）
CREATE TRIGGER trg_ur_check_status BEFORE INSERT ON user_role
FOR EACH ROW
BEGIN
  DECLARE v_status TINYINT;
  SELECT status INTO v_status FROM sys_user WHERE user_id = NEW.user_id;
  IF v_status = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '该账号已停用，禁止授权';
  END IF;
END//

-- 规则 2：用户被删除时留痕（user_id 已被外键置空，靠 fail_reason 记住是谁）
CREATE TRIGGER trg_user_after_delete AFTER DELETE ON sys_user
FOR EACH ROW
BEGIN
  INSERT INTO login_log (user_id, login_ip, login_status, fail_reason)
  VALUES (NULL, '127.0.0.1', 1, CONCAT('账号已注销：', OLD.username));
END//

DELIMITER ;
