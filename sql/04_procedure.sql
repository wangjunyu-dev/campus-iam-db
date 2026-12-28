-- ============================================================
-- 04_procedure.sql  存储过程：带事务的授权
-- 一次授权要写 user_role，还要保证用户存在、角色存在、用户可用，
-- 任一步失败就整体回滚，不留下半条数据。
-- ============================================================
USE campus_iam;

DROP PROCEDURE IF EXISTS sp_grant_role;

DELIMITER //

CREATE PROCEDURE sp_grant_role(IN p_uid INT, IN p_rid INT)
BEGIN
  DECLARE v_cnt INT DEFAULT 0;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SELECT '授权失败，事务已回滚' AS result;
  END;

  START TRANSACTION;

  SELECT COUNT(*) INTO v_cnt FROM sys_user WHERE user_id = p_uid AND status = 1;
  IF v_cnt = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '用户不存在或已停用';
  END IF;

  SELECT COUNT(*) INTO v_cnt FROM sys_role WHERE role_id = p_rid;
  IF v_cnt = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '角色不存在';
  END IF;

  INSERT INTO user_role (user_id, role_id) VALUES (p_uid, p_rid);

  COMMIT;
  SELECT '授权成功，事务已提交' AS result;
END//

DELIMITER ;

-- 调用示例：
-- CALL sp_grant_role(4, 3);
