# 校园社团管理平台 · 测试计划与核心测试用例表

## 一、测试计划概览

### 1.1 测试目标与范围
覆盖校园社团与活动管理平台后端核心链路，验证功能正确性、状态机合法性、三层权限隔离、高并发防超卖一致性、Redis 缓存容灾及接口稳态性能。

| 测试类型 | 工具 / 框架 | 测试对象 | 对应自动化类 |
| --- | --- | --- | --- |
| 单元测试 | JUnit 5 + Mockito | Service 状态机、阶段推导、签到时间窗、归属校验、缓存编排 | `ActivityAdminServiceTest`、`ActivityPhaseTest`、`RegistrationServiceImplTest`、`AttendanceServiceImplTest`、`ClubOwnershipGuardTest`、`ActivityServiceCacheTest` |
| 接口集成测试 | MockMvc + MySQL 8 | 活动 CRUD、报名/取消、签到/代签、认证与越权、事务回滚异步通知 | `ActivityApiIntegrationTest`、`ActivityAdminApiIntegrationTest`、`RegistrationApiIntegrationTest`、`AttendanceApiIntegrationTest`、`AuthApiIntegrationTest`、`RegistrationPermissionApiIntegrationTest`、`NotificationFlowIntegrationTest` |
| 并发与破坏性测试 | JUnit 5 + `CountDownLatch` + MySQL 8 | 40 线程抢名额防超卖、死锁防交叉锁、删条件必败破坏性验证 | `RegistrationConcurrencyTest` |
| 缓存专项测试 | `embedded-redis` + JUnit 5 | 空值防穿透、30 线程冷 Key 防击穿、TTL 抖动防雪崩、故障降级 | `ActivityCacheTest`、`CacheStampedeTest` |
| 性能与容灾测试 | JMeter 5.6 + `bench/loadtest.js` | 活动详情/列表/穿透读路径开关缓存对比、Redis 杀进程故障注入 | `backend/bench/jmeter/`、`backend/PERFORMANCE.md` |

### 1.2 准入与准出标准
- **准入**：数据库初始化脚本（`01_schema.sql`、`02_seed.sql`）执行无报错，应用 `/actuator/health/readiness` 返回 `UP`。
- **准出**：219 个自动化用例通过率 100%；P0 / P1 级缺陷清零；并发压测无超卖、无 500 异常；敏感字段（密码）不进入日志。

---

## 二、核心测试用例表

### 2.1 活动报名与并发防超卖（等价类 / 边界值 / 并发场景）

| 用例编号 | 模块 | 测试点 | 设计方法 | 前置条件 | 操作步骤 | 预期结果 | 优先级 | 自动化映射 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| TC-REG-01 | 报名 | 正常报名 | 有效等价类 | 活动已发布、未截止、剩余名额 ≥ 1、学生未报名 | 学生调用 `POST /api/activities/{id}/registrations` | HTTP 200，生成有效报名记录，`joined_count + 1`，事务提交后异步投递站内信 | P0 | `RegistrationApiIntegrationTest` |
| TC-REG-02 | 报名 | 重复报名拦截 | 无效等价类 | 学生已存在有效报名（`status=1`） | 再次调用同一活动报名接口 | 拒绝重复报名，返回业务冲突码，数据库仅 1 条有效记录且计数不变 | P0 | `RegistrationServiceImplTest` |
| TC-REG-03 | 报名 | 名额边界（剩余 1 个名额） | 边界值 | `capacity=10, joined_count=9` | 1 名学生发起报名 | 成功报名，`joined_count=10`，活动展示阶段变为 `FULL` | P0 | `RegistrationServiceImplTest` |
| TC-REG-04 | 报名 | 名额已满（`joined_count == capacity`） | 边界值 | `capacity=10, joined_count=10` | 新学生发起报名 | 占位条件 UPDATE 影响 0 行，返回名额已满冲突码，不超卖 | P0 | `RegistrationServiceImplTest` |
| TC-REG-05 | 报名 | 40 线程并发抢有限名额 | 并发压力 | 活动 `capacity=5`，40 个不同学生账号 | `CountDownLatch` 同步释放 40 线程同时报名 | 恰好 5 次成功、35 次失败；`joined_count == 5` 且报名表有效行数 `== 5` | P0 | `RegistrationConcurrencyTest` |
| TC-REG-06 | 报名 | 破坏性验证（变异测试思路） | 破坏性验证 | 临时移除 SQL 中 `AND joined_count < capacity` 条件 | 重跑 TC-REG-05 | 测试必须**失败**并检出超卖，证明并发测试本身有效而非伪绿 | P0 | `RegistrationConcurrencyTest` |
| TC-REG-07 | 报名 | 并发报名与取消防死锁 | 并发竞态 | 同一活动同时存在大量报名与取消请求 | 多线程混合执行报名与取消（均遵循先锁 `activity` 再锁 `activity_registration`） | 无 InnoDB 死锁报错，结束后 `joined_count` 与有效报名数一致 | P1 | `RegistrationConcurrencyTest` |
| TC-REG-08 | 取消报名 | 已签到后禁止取消报名 | 业务不变量 | 学生已报名且已完成签到 | 学生调用取消报名接口 | 拒绝取消，保留报名与签到记录及志愿时长 | P0 | `RegistrationServiceImplTest` |
| TC-REG-09 | 异步通知 | 外层事务回滚不发站内信 | 事务一致性 | 在必定回滚的外层事务中触发报名 | 调用报名后触发异常回滚 | `AFTER_COMMIT` 回调不触发，站内信新增记录数为 `0` | P0 | `NotificationFlowIntegrationTest` |

### 2.2 签到与志愿时长（30 分钟时间窗口边界值 / 路径分支）

签到时间窗规则：`[startTime - 30min, endTime]`（双闭区间），未开始返回 `40911`，已结束返回 `40912`；负责人代签（`method=ADMIN`）不受时间窗限制。

| 用例编号 | 模块 | 测试点 | 设计方法 | 前置条件 | 操作步骤 | 预期结果 | 优先级 | 自动化映射 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| TC-ATT-01 | 本人签到 | 开始前 31 分钟（窗口左边界 -1min） | 边界值 | 学生已报名，`now = startTime - 31min` | 调用本人签到接口 | 拒绝签到，返回业务码 `40911`（签到未开始），无落库记录 | P0 | `AttendanceServiceImplTest` |
| TC-ATT-02 | 本人签到 | 开始前 30 分钟整（窗口左边界） | 边界值 | 学生已报名，`now = startTime - 30min` | 调用本人签到接口 | HTTP 200 签到成功，`method=MANUAL`，记录签到时间 | P0 | `AttendanceServiceImplTest` |
| TC-ATT-03 | 本人签到 | 活动结束时刻整（窗口右边界） | 边界值 | 学生已报名，`now = endTime` | 调用本人签到接口 | HTTP 200 签到成功，`method=MANUAL` | P0 | `AttendanceServiceImplTest` |
| TC-ATT-04 | 本人签到 | 活动结束后 1 分钟（窗口右边界 +1min） | 边界值 | 学生已报名，`now = endTime + 1min` | 调用本人签到接口 | 拒绝签到，返回业务码 `40912`（签到已结束，请联系负责人补录） | P0 | `AttendanceServiceImplTest` |
| TC-ATT-05 | 本人签到 | 未报名学生尝试签到 | 判定表 | 窗口内，学生无有效报名（或已取消报名） | 调用本人签到接口 | 拒绝签到，返回未报名错误，不写入签到表 | P0 | `AttendanceApiIntegrationTest` |
| TC-ATT-06 | 本人签到 | 重复签到幂等/唯一键防重 | 异常/并发 | 学生已完成本人签到（时长 0） | 再次发起本人签到或并发双请求 | 捕获唯一键冲突，不重复落库，不覆盖原有记录 | P0 | `AttendanceApiIntegrationTest` |
| TC-ATT-07 | 负责人代签 | 活动结束后负责人补录代签 | 路径分支 | 活动已结束，目标学生有有效报名 | 本社团负责人调用代签接口并填写志愿时长 | HTTP 200 成功，`method=ADMIN`，不校验时间窗，累计志愿时长正确增加 | P0 | `AttendanceServiceImplTest` |
| TC-ATT-08 | 负责人代签 | 代签拒绝时不覆盖原志愿时长 | 边界/防覆盖 | 学生已自签（时长 0） | 负责人重复代签并传入新时长 | 拒绝重复签到，断言原自签记录时长仍为 `0` | P1 | `AttendanceApiIntegrationTest` |
| TC-ATT-09 | 负责人代签 | 他社团负责人横向越权代签 | 越权测试 | 负责人属于社团 B，活动属于社团 A | 调用活动 A 的代签接口 | HTTP 403，拒绝越权操作 | P0 | `AttendanceApiIntegrationTest` |

### 2.3 活动状态机与展示阶段推导（状态迁移法）

| 用例编号 | 模块 | 测试点 | 设计方法 | 前置条件 | 操作步骤 | 预期结果 | 优先级 | 自动化映射 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| TC-ACT-01 | 活动管理 | 合法生命周期：草稿 → 发布 → 下架 | 状态迁移 | 社团负责人新建草稿（`status=0`） | 依次执行编辑、发布（`status=1`）、下架（`status=2`） | 每步状态变更正确，发布/下架后触发活动缓存失效 | P0 | `ActivityAdminApiIntegrationTest` |
| TC-ACT-02 | 活动管理 | 非法迁移：已发布/已下架活动禁止删除 | 状态迁移 | 活动状态为 `1`（已发布）或 `2`（已下架） | 调用删除接口 | 拒绝删除（保护关联报名历史），返回状态冲突 | P0 | `ActivityAdminServiceTest` |
| TC-ACT-03 | 展示阶段 | 草稿活动即使截止时间在未来也显示草稿 | 优先级判定 | `status=0`（草稿），`regEndTime > now` | 推导展示阶段 `resolvePhase` | 返回 `DRAFT`，不可误判为 `OPEN`（回归 BUG-002） | P0 | `ActivityPhaseTest` |
| TC-ACT-04 | 展示阶段 | 已下架活动即使时间在未来也显示已下架 | 优先级判定 | `status=2`（下架），`endTime > now` | 推导展示阶段 `resolvePhase` | 返回 `CANCELLED`，不可误判为 `ENDED`（回归 BUG-002） | P0 | `ActivityPhaseTest` |

### 2.4 认证安全、三层权限与缓存容灾（安全 / 专项测试）

| 用例编号 | 模块 | 测试点 | 设计方法 | 前置条件 | 操作步骤 | 预期结果 | 优先级 | 自动化映射 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| TC-SEC-01 | 权限 | 匿名访问活动内部报名名单 | 安全测试 | 未携带 `Authorization` 头 | `GET /api/activities/{id}/registrations` | 返回 **HTTP 401（`40100`）**，不可被通配符误放行后报 403（回归 BUG-001） | P0 | `RegistrationPermissionApiIntegrationTest` |
| TC-SEC-02 | 权限 | 横向越权：社团 2 负责人看社团 1 名单 | 越权矩阵 | 持有社团 2 负责人有效 Token | `GET /api/activities/{club1ActId}/registrations` | 返回 **HTTP 403（`40300`）**，拒绝跨社团数据访问 | P0 | `RegistrationPermissionApiIntegrationTest` |
| TC-SEC-03 | 认证 | 篡改 JWT 签名中间字符 / 过期 / 禁用账号 | 安全测试 | 构造篡改签名、过期 Token 与禁用账号 | 请求需鉴权接口 | 篡改/过期返回 HTTP 401（`40103`/`40102`），禁用返回 HTTP 403（`40301`） | P0 | `AuthApiIntegrationTest` |
| TC-SEC-04 | 日志安全 | 登录请求日志禁止打印明文密码 | 安全测试 | 挂载 Logback Appender 捕获日志 | 发送含 `{"password":"123456"}` 的登录请求 | 日志输出中不包含 `123456`，但包含对应 `traceId` | P0 | `AccessLogFilterTest` |
| TC-CAC-01 | 缓存 | 30 线程并发撞冷 Key 防击穿 | 并发专项 | 清空目标活动缓存，启动内嵌 Redis | 30 线程同时查询同一活动详情 | 互斥锁生效，断言回源数据库次数 `== 1` | P0 | `CacheStampedeTest` |
| TC-CAC-02 | 缓存 | 批量 Key 写入 TTL 随机抖动防雪崩 | 缓存专项 | 内嵌 Redis 运行 | 写入 30 个活动缓存 Key 并读取剩余 TTL | 断言 30 个 Key 的 TTL 不全相同，失效时间已打散 | P1 | `ActivityCacheTest` |
| TC-CAC-03 | 缓存 | Redis 宕机降级直查数据库 | 故障注入 | 压测过程中手动终止 Redis 进程 | 32 并发连续发送 1000 次详情请求 | 请求失败数 `== 0`，故障瞬间 P99 钉在约 1.1s 后进入 10s 降级静默期 | P0 | `backend/PERFORMANCE.md` |
