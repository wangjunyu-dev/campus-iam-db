-- ============================================================
-- 05_queries.sql  设计与约束的验证查询（逐条跑一遍，结果即课设截图）
-- ============================================================
USE campus_iam;

-- Q1 部门树（递归 CTE，MySQL 8.0+）：带层级缩进
WITH RECURSIVE dept_tree AS (
  SELECT dept_id, dept_name, parent_id, 0 AS lvl,
         CAST(dept_name AS CHAR(200)) AS path
  FROM department WHERE parent_id IS NULL
  UNION ALL
  SELECT d.dept_id, d.dept_name, d.parent_id, t.lvl + 1,
         CONCAT(t.path, ' / ', d.dept_name)
  FROM department d JOIN dept_tree t ON d.parent_id = t.dept_id
)
SELECT lvl, path FROM dept_tree ORDER BY path;

-- Q2 一个用户到底有哪些权限（三表连接 + 去重）
SELECT u.username, r.role_name, p.perm_code, p.perm_name, p.perm_type
FROM sys_user u
JOIN user_role ur       ON ur.user_id = u.user_id
JOIN sys_role r         ON r.role_id  = ur.role_id
JOIN role_permission rp ON rp.role_id = r.role_id
JOIN sys_permission p   ON p.perm_id  = rp.perm_id
WHERE u.username = 'manager'
ORDER BY p.perm_code;

-- Q3 每个角色被几个用户持有、挂了多少权限（聚合 + 子查询）
SELECT r.role_code, r.role_name,
       (SELECT COUNT(*) FROM user_role       x WHERE x.role_id = r.role_id) AS user_cnt,
       (SELECT COUNT(*) FROM role_permission y WHERE y.role_id = r.role_id) AS perm_cnt
FROM sys_role r
ORDER BY user_cnt DESC;

-- Q4 各部门人数与停用比例
SELECT d.dept_name,
       COUNT(u.user_id)                                        AS total,
       SUM(CASE WHEN u.status = 0 THEN 1 ELSE 0 END)           AS disabled,
       ROUND(SUM(CASE WHEN u.status = 0 THEN 1 ELSE 0 END) / COUNT(u.user_id) * 100, 1) AS disabled_pct
FROM department d LEFT JOIN sys_user u ON u.dept_id = d.dept_id
GROUP BY d.dept_id, d.dept_name
ORDER BY total DESC;

-- Q5 登录失败次数排行（按 IP）
SELECT login_ip, COUNT(*) AS fail_cnt
FROM login_log
WHERE login_status = 0
GROUP BY login_ip
HAVING fail_cnt >= 1
ORDER BY fail_cnt DESC;

-- Q6 约束验证：下面三条应该分别被 CHECK / UNIQUE / 外键拦下
-- （单独执行，观察报错信息）
-- INSERT INTO sys_user (username, password_hash, real_name, phone) VALUES ('bad1', REPEAT('a',64), '测试', '12345');
-- INSERT INTO sys_user (username, password_hash, real_name) VALUES ('admin', REPEAT('b',64), '重名测试');
-- INSERT INTO user_role (user_id, role_id) VALUES (999, 1);

-- Q7 触发器验证：给停用账号（user_id=3）授权应报错
-- CALL sp_grant_role(3, 2);
