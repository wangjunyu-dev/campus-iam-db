-- ============================================================
-- 校园服务平台 · 用户权限管理模块
-- 01_schema.sql  建库建表（MySQL 8.0+）
-- 设计要点：RBAC 五表 + 部门自引用树 + 登录日志
-- ============================================================
DROP DATABASE IF EXISTS campus_iam;
CREATE DATABASE campus_iam DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE campus_iam;

-- 部门：自引用树（parent_id 指向本表），删父部门时子部门挂空而不是级联删
CREATE TABLE department (
  dept_id     INT PRIMARY KEY AUTO_INCREMENT,
  dept_name   VARCHAR(50) NOT NULL,
  parent_id   INT DEFAULT NULL,
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uk_dept_name UNIQUE (dept_name),
  CONSTRAINT fk_dept_parent FOREIGN KEY (parent_id) REFERENCES department(dept_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- 用户：手机号用 CHECK 约束在库层兜底，不只靠前端校验
CREATE TABLE sys_user (
  user_id         INT PRIMARY KEY AUTO_INCREMENT,
  username        VARCHAR(30) NOT NULL,
  password_hash   CHAR(64) NOT NULL,          -- SHA-256 十六进制
  real_name       VARCHAR(30) NOT NULL,
  student_no      CHAR(10) DEFAULT NULL,
  phone           CHAR(11) DEFAULT NULL,
  dept_id         INT DEFAULT NULL,
  status          TINYINT NOT NULL DEFAULT 1, -- 1 正常 / 0 停用
  create_time     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  last_login_time DATETIME DEFAULT NULL,
  CONSTRAINT uk_user_username UNIQUE (username),
  CONSTRAINT uk_user_student_no UNIQUE (student_no),
  CONSTRAINT chk_user_phone  CHECK (phone IS NULL OR phone REGEXP '^1[3-9][0-9]{9}$'),
  CONSTRAINT chk_user_status CHECK (status IN (0,1)),
  CONSTRAINT fk_user_dept FOREIGN KEY (dept_id) REFERENCES department(dept_id) ON DELETE SET NULL
) ENGINE=InnoDB;
CREATE INDEX idx_user_dept ON sys_user(dept_id);

CREATE TABLE sys_role (
  role_id     INT PRIMARY KEY AUTO_INCREMENT,
  role_code   VARCHAR(30) NOT NULL,
  role_name   VARCHAR(30) NOT NULL,
  description VARCHAR(200),
  CONSTRAINT uk_role_code UNIQUE (role_code)
) ENGINE=InnoDB;

-- 权限：自引用树，perm_type 区分 菜单 / 按钮 / 接口
CREATE TABLE sys_permission (
  perm_id   INT PRIMARY KEY AUTO_INCREMENT,
  perm_code VARCHAR(50) NOT NULL,
  perm_name VARCHAR(50) NOT NULL,
  perm_type VARCHAR(4) NOT NULL,
  parent_id INT DEFAULT NULL,
  CONSTRAINT uk_perm_code UNIQUE (perm_code),
  CONSTRAINT chk_perm_type CHECK (perm_type IN ('菜单','按钮','接口')),
  CONSTRAINT fk_perm_parent FOREIGN KEY (parent_id) REFERENCES sys_permission(perm_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 用户-角色：联合主键即去重，授权时间单独记录
CREATE TABLE user_role (
  user_id    INT NOT NULL,
  role_id    INT NOT NULL,
  grant_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id, role_id),
  CONSTRAINT fk_ur_user FOREIGN KEY (user_id) REFERENCES sys_user(user_id) ON DELETE CASCADE,
  CONSTRAINT fk_ur_role FOREIGN KEY (role_id) REFERENCES sys_role(role_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 角色-权限
CREATE TABLE role_permission (
  role_id INT NOT NULL,
  perm_id INT NOT NULL,
  PRIMARY KEY (role_id, perm_id),
  CONSTRAINT fk_rp_role FOREIGN KEY (role_id) REFERENCES sys_role(role_id) ON DELETE CASCADE,
  CONSTRAINT fk_rp_perm FOREIGN KEY (perm_id) REFERENCES sys_permission(perm_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 登录日志：user_id 允许为空（账号被删后日志仍要留），靠 ON DELETE SET NULL
CREATE TABLE login_log (
  log_id       BIGINT PRIMARY KEY AUTO_INCREMENT,
  user_id      INT DEFAULT NULL,
  login_time   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  login_ip     VARCHAR(45),
  login_status TINYINT NOT NULL,
  fail_reason  VARCHAR(100),
  CONSTRAINT chk_log_status CHECK (login_status IN (0,1)),
  CONSTRAINT fk_log_user FOREIGN KEY (user_id) REFERENCES sys_user(user_id) ON DELETE SET NULL
) ENGINE=InnoDB;
CREATE INDEX idx_log_time ON login_log(login_time);

SHOW TABLES;
