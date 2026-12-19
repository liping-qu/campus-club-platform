-- =============================================================
-- 校园社团管理平台 - 初始化数据
--
-- 重要：activity.joined_count 与 activity_registration 中 status=1 的记录数
-- 严格相等。种子数据不编造「48 人已报名」但只有 3 条记录这种假数据，
-- 因此成员数、报名数都比原前端 mock 小 —— 它们是可核对的真实行数。
--
-- 所有演示账号密码统一为 123456（BCrypt 哈希见 password_hash）。
-- =============================================================

SET NAMES utf8mb4;

-- -------------------------------------------------------------
-- 用户：1 平台管理员 + 4 社团负责人 + 3 学生
-- -------------------------------------------------------------
INSERT INTO sys_user (id, username, password_hash, nickname, student_no, college, grade, phone, email, role, status)
VALUES (1, 'admin', '$2a$10$Ef85syL4SInZAlefEG3p7.E52EQNC1wSzD/k6MkNIaKTi9lbdaEmK', '平台管理员', NULL, '校团委', NULL, '027-88880000', 'admin@campus.edu', 'PLATFORM_ADMIN', 1),
       (2, 'linqingya', '$2a$10$Ef85syL4SInZAlefEG3p7.E52EQNC1wSzD/k6MkNIaKTi9lbdaEmK', '林清雅', '2023010101', '公共管理学院', '大三', '13800000002', 'volunteer@campus.edu', 'CLUB_ADMIN', 1),
       (3, 'zhouyiran', '$2a$10$Ef85syL4SInZAlefEG3p7.E52EQNC1wSzD/k6MkNIaKTi9lbdaEmK', '周亦然', '2023020102', '艺术设计学院', '大二', '13800000003', 'photo@campus.edu', 'CLUB_ADMIN', 1),
       (4, 'chenziang', '$2a$10$Ef85syL4SInZAlefEG3p7.E52EQNC1wSzD/k6MkNIaKTi9lbdaEmK', '陈子昂', '2023030103', '体育学院', '大四', '13800000004', 'dance@campus.edu', 'CLUB_ADMIN', 1),
       (5, 'xuan', '$2a$10$Ef85syL4SInZAlefEG3p7.E52EQNC1wSzD/k6MkNIaKTi9lbdaEmK', '许安', '2023040104', '计算机学院', '大三', '13800000005', 'startup@campus.edu', 'CLUB_ADMIN', 1),
       (6, 'student1', '$2a$10$Ef85syL4SInZAlefEG3p7.E52EQNC1wSzD/k6MkNIaKTi9lbdaEmK', '张同学', '2024010201', '信息学院', '大一', '13900000001', 'student1@campus.edu', 'STUDENT', 1),
       (7, 'student2', '$2a$10$Ef85syL4SInZAlefEG3p7.E52EQNC1wSzD/k6MkNIaKTi9lbdaEmK', '李同学', '2024010202', '外国语学院', '大二', '13900000002', 'student2@campus.edu', 'STUDENT', 1),
       (8, 'student3', '$2a$10$Ef85syL4SInZAlefEG3p7.E52EQNC1wSzD/k6MkNIaKTi9lbdaEmK', '王同学', '2024010203', '数学学院', '大一', '13900000003', 'student3@campus.edu', 'STUDENT', 1);

-- -------------------------------------------------------------
-- 社团（member_count 与下方 club_membership 的有效成员数一致）
-- -------------------------------------------------------------
INSERT INTO club (id, name, category, description, owner_user_id, contact, color, member_count, status)
VALUES (1, '青年志愿者协会', '公益志愿', '用行动服务校园与社区，让每一次志愿都更有意义。', 2, 'volunteer@campus.edu', '#e8f1ff', 3, 1),
       (2, '摄影协会', '兴趣艺术', '记录校园四季，分享拍摄技巧，发现身边的美。', 3, 'photo@campus.edu', '#fff2df', 2, 1),
       (3, '街舞社', '文体活动', '热爱舞蹈，释放活力，欢迎每一位新成员。', 4, 'dance@campus.edu', '#f3eaff', 1, 1),
       (4, '创业实践社', '创新创业', '连接想法与实践，和志同道合的伙伴一起成长。', 5, 'startup@campus.edu', '#e5f8ef', 1, 1);

-- -------------------------------------------------------------
-- 社团成员关系
-- -------------------------------------------------------------
INSERT INTO club_membership (club_id, user_id, member_role, status, applied_at, reviewed_at, reviewed_by)
VALUES (1, 2, 'PRESIDENT', 1, '2026-09-01 10:00:00', '2026-09-01 10:00:00', 2),
       (1, 6, 'MEMBER', 1, '2026-09-05 09:20:00', '2026-09-06 10:00:00', 2),
       (1, 7, 'MEMBER', 1, '2026-09-07 14:10:00', '2026-09-08 09:00:00', 2),
       (2, 3, 'PRESIDENT', 1, '2026-09-01 10:05:00', '2026-09-01 10:05:00', 3),
       (2, 6, 'MEMBER', 1, '2026-09-10 16:30:00', '2026-09-11 08:30:00', 3),
       (3, 4, 'PRESIDENT', 1, '2026-09-01 10:10:00', '2026-09-01 10:10:00', 4),
       (4, 5, 'PRESIDENT', 1, '2026-09-01 10:15:00', '2026-09-01 10:15:00', 5),
       (4, 8, 'MEMBER', 0, '2026-10-28 20:00:00', NULL, NULL);

-- -------------------------------------------------------------
-- 活动（覆盖：已结束 / 报名中×2 / 已满员 / 报名已截止即将开始）
-- 使用相对 NOW() 的时间偏移，保证种子数据在任意日期初始化均不失效
-- -------------------------------------------------------------
INSERT INTO activity (id, club_id, title, description, location, category, start_time, end_time, signup_deadline,
                      capacity, joined_count, status, cover_color, rules, created_by)
VALUES (1, 1, '校园环保志愿行动',
        '一起清理校园绿地、分类可回收物，用两小时让校园更清爽。活动结束后统一录入志愿时长。',
        '大学生活动中心', '公益志愿',
        DATE_SUB(NOW(), INTERVAL 17 DAY), DATE_SUB(NOW(), INTERVAL 17 DAY) + INTERVAL 150 MINUTE, DATE_SUB(NOW(), INTERVAL 18 DAY),
        60, 3, 1, '#c8d9ff',
        '请提前 10 分钟到集合点签到\n自备饮水和防晒用品\n服从现场志愿者组长安排', 2),

       (2, 2, '秋日校园摄影采风',
        '带上相机或手机，和摄影协会一起捕捉校园里的秋日光影。优秀作品将参加社团年度展览。',
        '南校区林荫道', '兴趣艺术',
        DATE_ADD(NOW(), INTERVAL 17 DAY), DATE_ADD(NOW(), INTERVAL 17 DAY) + INTERVAL 3 HOUR, DATE_ADD(NOW(), INTERVAL 16 DAY),
        30, 2, 1, '#ffd9b8',
        '自备拍摄设备\n集合后统一出发，不要单独行动\n优秀作品可参加社团展览', 3),

       (3, 3, '街舞社公开体验课',
        '零基础也能参加的街舞公开课，跟着社团老师一起释放活力。课程提供基础教学与自由练习。',
        '体育馆二楼舞蹈室', '文体活动',
        DATE_ADD(NOW(), INTERVAL 22 DAY), DATE_ADD(NOW(), INTERVAL 22 DAY) + INTERVAL 90 MINUTE, DATE_ADD(NOW(), INTERVAL 21 DAY),
        80, 0, 1, '#d9ccff',
        '穿着舒适运动服\n提前热身，量力而行\n课程结束后统一合影', 4),

       (4, 1, '社区敬老院探访（限额）',
        '前往合作敬老院开展陪伴服务。因场地限制，本次仅开放 2 个名额，用于验证满员与并发报名行为。',
        '校外 · 康乐敬老院', '公益志愿',
        DATE_ADD(NOW(), INTERVAL 10 DAY), DATE_ADD(NOW(), INTERVAL 10 DAY) + INTERVAL 2 HOUR, DATE_ADD(NOW(), INTERVAL 9 DAY),
        2, 2, 1, '#bfe3d0',
        '统一乘车前往，勿迟到\n全程佩戴口罩\n尊重老人隐私，未经允许不拍照', 2),

       (5, 4, '创业沙龙：从想法到最小可行产品',
        '邀请校友创业者分享如何把一个想法拆成可验证的最小版本，现场可带项目参与讨论。',
        '创新创业中心 301', '创新创业',
        DATE_ADD(NOW(), INTERVAL 2 DAY), DATE_ADD(NOW(), INTERVAL 2 DAY) + INTERVAL 2 HOUR, DATE_SUB(NOW(), INTERVAL 1 DAY),
        50, 1, 1, '#c9e8f5',
        '提前准备一个想讨论的项目问题\n现场手机静音\n活动结束后填写反馈问卷', 5);

-- -------------------------------------------------------------
-- 报名记录（与 joined_count 严格对应）
-- 活动1：3 人；活动2：2 人；活动4：2 人（已满）；活动5：1 人
-- -------------------------------------------------------------
INSERT INTO activity_registration (activity_id, user_id, status, registered_at)
VALUES (1, 6, 1, '2026-10-05 09:12:00'),
       (1, 7, 1, '2026-10-05 10:30:00'),
       (1, 8, 1, '2026-10-06 15:45:00'),
       (2, 6, 1, '2026-10-26 20:10:00'),
       (2, 7, 1, '2026-10-27 08:40:00'),
       (4, 6, 1, '2026-10-28 09:00:00'),
       (4, 7, 1, '2026-10-28 09:01:00'),
       (5, 7, 1, '2026-10-25 11:20:00');

-- -------------------------------------------------------------
-- 签到记录（活动1 已结束，到场的 2 人已签到）
-- -------------------------------------------------------------
INSERT INTO activity_attendance (activity_id, user_id, checked_in_at, volunteer_hours, method)
VALUES (1, 6, '2026-10-12 08:52:00', 1.5, 'QR_CODE'),
       (1, 7, '2026-10-12 08:55:00', 1.5, 'QR_CODE');

-- -------------------------------------------------------------
-- 收藏
-- -------------------------------------------------------------
INSERT INTO activity_favorite (user_id, activity_id, created_at)
VALUES (6, 2, '2026-10-26 20:00:00'),
       (6, 3, '2026-10-27 19:30:00'),
       (7, 3, '2026-10-28 12:00:00');

-- -------------------------------------------------------------
-- 站内通知
-- -------------------------------------------------------------
INSERT INTO notification (user_id, title, content, type, is_read, read_at, created_at)
VALUES (6, '报名成功', '你已成功报名「秋日校园摄影采风」，请于 11 月 15 日 14:00 前到达南校区林荫道。', 'REGISTRATION', 0, NULL, '2026-10-26 20:10:05'),
       (6, '签到成功', '你已完成「校园环保志愿行动」签到，本次计入志愿时长 1.5 小时。', 'ATTENDANCE', 1, '2026-10-12 09:00:00', '2026-10-12 08:52:10'),
       (7, '报名成功', '你已成功报名「社区敬老院探访（限额）」，请留意集合通知。', 'REGISTRATION', 0, NULL, '2026-10-28 09:01:05'),
       (8, '入社申请已提交', '你提交的「创业实践社」入社申请正在审核中。', 'CLUB', 0, NULL, '2026-10-28 20:00:10'),
       (6, '校园公告', '校园社团通已上线，欢迎发现更多志同道合的伙伴。', 'SYSTEM', 1, '2026-10-08 10:00:00', '2026-10-08 09:00:00');
