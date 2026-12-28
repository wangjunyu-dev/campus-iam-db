-- ============================================================
-- 02_seed.sql  演示数据（全部虚构，无真实学号/手机号）
-- ============================================================
USE campus_iam;

INSERT INTO department (dept_name, parent_id) VALUES
 ('平台运营部', NULL),
 ('用户服务组', 1),
 ('技术支持部', 1),
 ('用户支持组', 2);

INSERT INTO sys_role (role_code, role_name, description) VALUES
 ('SUPER_ADMIN', '超级管理员', '拥有系统全部权限'),
 ('DEPT_ADMIN',  '部门管理员', '管理本部门及下属用户'),
 ('MEMBER',      '普通成员',   '只有查询权限');

INSERT INTO sys_permission (perm_code, perm_name, perm_type, parent_id) VALUES
 ('system',           '系统管理', '菜单', NULL),
 ('system:user:list', '用户查询', '按钮', 1),
 ('system:user:add',  '用户新增', '按钮', 1),
 ('system:user:del',  '用户删除', '按钮', 1),
 ('system:role:list', '角色查询', '菜单', 1);

INSERT INTO sys_user (username, password_hash, real_name, student_no, phone, dept_id, status) VALUES
 ('admin',   SHA2('Passw0rd!', 256), '管理员甲', '2025000001', '13800000001', 2, 1),
 ('manager', SHA2('Passw0rd!', 256), '管理员乙', '2025000002', '13800000002', 2, 1),
 ('member1', SHA2('Passw0rd!', 256), '成员丙',   '2025000003', '13800000003', 3, 0),
 ('member2', SHA2('Passw0rd!', 256), '成员丁',   '2025000004', '13800000004', 4, 1);

INSERT INTO user_role (user_id, role_id) VALUES (1,1),(2,2),(2,3),(4,3);

INSERT INTO role_permission (role_id, perm_id) VALUES
 (1,1),(1,2),(1,3),(1,4),(1,5),
 (2,1),(2,2),(2,3),
 (3,2);

INSERT INTO login_log (user_id, login_ip, login_status, fail_reason) VALUES
 (1, '192.168.1.10', 1, NULL),
 (2, '192.168.1.11', 0, '密码错误'),
 (2, '192.168.1.11', 1, NULL),
 (3, '192.168.1.12', 0, '账号已停用');
