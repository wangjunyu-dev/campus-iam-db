# 校园服务平台 · 用户权限管理模块（数据库课程设计）

> **时间** 2026.11–12（大二上，配套中心管理系统）· **当时水平** 刚学完数据库原理，第一次认真设计表结构和触发器 · **现在回看** 索引只建了主键和几个外键，没有按查询模式反推；权限表可以再拆一层资源维度


> 一个可以直接跑的 RBAC 用户权限库设计：7 张表、完整的约束体系、触发器与带事务的存储过程，外加一套验证查询。

[![MySQL](https://img.shields.io/badge/MySQL-8.0%2B-4479A1)](https://www.mysql.com/)
[![License](https://img.shields.io/badge/License-MIT-blue)](LICENSE)

## 一、要解决的问题

校园服务平台里，同一套用户要分不同身份用：超管能管所有人，部门管理员只能管自己部门，普通成员只能查。如果权限判断全写在业务代码里，会出现三个问题——**规则分散**（每个接口都要写一遍）、**改不动**（加一个角色要改十处代码）、**说不清**（谁给了谁什么权限无从追溯）。

所以把权限模型下沉到数据库层：用标准的 **RBAC（用户-角色-权限）** 建模，约束交给库，业务层只做读取。

## 二、权限模型

```
用户 ──(user_role)── 角色 ──(role_permission)── 权限
  │                     │                          │
  └─ 部门（树）          └─ 可多个                    └─ 类型：菜单 / 按钮 / 接口
```

之所以用「用户 → 角色 → 权限」三级而不是「用户 → 权限」两级：角色是稳定的（就那几种），权限是细碎的（一个页面好几个按钮）。中间加一层角色，改权限分配时只动关系表，不动用户数据。

## 三、表结构

```mermaid
erDiagram
    department ||--o{ department : "parent_id 自引用"
    department ||--o{ sys_user : "所属部门"
    sys_user   ||--o{ user_role : ""
    sys_role   ||--o{ user_role : ""
    sys_role   ||--o{ role_permission : ""
    sys_permission ||--o{ role_permission : ""
    sys_permission ||--o{ sys_permission : "parent_id 权限树"
    sys_user   ||--o{ login_log : "登录留痕"

    department {
        int dept_id PK
        varchar dept_name
        int parent_id FK
    }
    sys_user {
        int user_id PK
        varchar username
        char password_hash
        char student_no
        char phone
        int dept_id FK
        tinyint status
    }
    sys_role {
        int role_id PK
        varchar role_code
        varchar role_name
    }
    sys_permission {
        int perm_id PK
        varchar perm_code
        varchar perm_type
        int parent_id FK
    }
    user_role {
        int user_id PK
        int role_id PK
        datetime grant_time
    }
    role_permission {
        int role_id PK
        int perm_id PK
    }
    login_log {
        bigint log_id PK
        int user_id FK
        tinyint login_status
        varchar fail_reason
    }
```

| 表 | 职责 | 关键设计 |
|---|---|---|
| `department` | 组织架构 | `parent_id` 自引用成树，`ON DELETE SET NULL` 让父部门删除后子部门不消失 |
| `sys_user` | 用户主表 | 用户名 / 学号双唯一，手机号用 `CHECK + REGEXP` 在库层校验 |
| `sys_role` | 角色 | `role_code` 唯一，代码里用 code 判断，不用自增 id |
| `sys_permission` | 权限点 | 自引用树，`perm_type` 区分菜单 / 按钮 / 接口 |
| `user_role` | 用户-角色 | 联合主键天然去重，单独记 `grant_time` 便于审计 |
| `role_permission` | 角色-权限 | 联合主键 |
| `login_log` | 登录日志 | `user_id` 可空，`ON DELETE SET NULL`——人删了日志还得留 |

## 四、约束体系（库层兜底，不只靠代码）

1. **实体完整性**：全部主键自增或联合主键
2. **参照完整性**：8 个外键，删除策略按语义区分——部门用 `SET NULL`（子部门留着）、关联表用 `CASCADE`（关系随主体消失）、日志用 `SET NULL`（记录要留）
3. **域完整性**：`status IN (0,1)`、`perm_type IN ('菜单','按钮','接口')`、手机号正则、`NOT NULL` 与默认值
4. **用户自定义完整性**：触发器「停用账号禁止授权」、删除用户自动留痕

## 五、触发器与存储过程

| 对象 | 作用 |
|---|---|
| `trg_ur_check_status` | 授权前查用户状态，停用账号直接 `SIGNAL SQLSTATE '45000'` 抛错 |
| `trg_user_after_delete` | 用户被删后往 `login_log` 写一条注销记录（外键已置空，靠 `fail_reason` 记住是谁） |
| `sp_grant_role(uid, rid)` | 带事务的授权：校验用户存在且可用 → 校验角色存在 → 插入关系 → 提交；任一步失败整体回滚 |

## 六、验证查询

`sql/05_queries.sql` 里 7 组语句，跑一遍就能出课设要的截图：

1. 递归 CTE 打印部门层级路径
2. 三表连接查「某个用户到底有哪些权限」
3. 每个角色被多少用户持有、挂了多少权限
4. 各部门人数与停用比例
5. 登录失败 IP 排行
6. 三条预期被拦下的非法插入（CHECK / UNIQUE / 外键）
7. 给停用账号授权——应被触发器拦下

## 七、跑起来

```bash
mysql -uroot -p < sql/01_schema.sql
mysql -uroot -p < sql/02_seed.sql
mysql -uroot -p < sql/03_triggers.sql
mysql -uroot -p < sql/04_procedure.sql
mysql -uroot -p < sql/05_queries.sql
```

演示账号统一密码 `Passw0rd!`（`SHA2(...,256)` 存哈希），数据全部虚构。

> 用 Navicat / DataGrip 这类工具时，`03` 和 `04` 里的 `DELIMITER` 可能不认，去掉 `DELIMITER //` 和 `//` 结束符直接整段执行即可。

## 八、还可以做得更好

- 权限点没有做「按部门继承」，目前部门只影响数据范围，不影响权限
- `login_log` 缺分区/归档策略，数据量大后要按时间分区
- 密码是裸 SHA-256，没有加盐迭代，生产环境应换 bcrypt / Argon2
- 没做「角色的数据权限（只能看本部门数据）」这类行级控制，需要配合视图或应用层拼接条件

## 九、License

MIT，见 [LICENSE](LICENSE)。
