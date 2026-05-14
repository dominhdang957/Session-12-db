-- ================================================================
--   MẠNG XÃ HỘI MINI - SCRIPT HOÀN CHỈNH (v2)
--   Đã cập nhật đúng tên theo yêu cầu + phần Nâng cao is_deleted
-- ================================================================

CREATE DATABASE IF NOT EXISTS social_network;
USE social_network;


-- ================================================================
-- PHẦN 1: TẠO CÁC BẢNG (TABLES)
-- ================================================================

-- Bảng users: lưu tài khoản người dùng
CREATE TABLE users (
    user_id    INT          PRIMARY KEY AUTO_INCREMENT,
    username   VARCHAR(50)  NOT NULL UNIQUE,
    password   VARCHAR(255) NOT NULL,
    email      VARCHAR(100) NOT NULL UNIQUE,
    created_at DATETIME     DEFAULT CURRENT_TIMESTAMP
);

-- Bảng posts: lưu bài viết
-- [NÂNG CAO] Thêm cột is_deleted để hỗ trợ "xóa mềm"
--   TRUE  = bài đã bị xóa (ẩn khỏi thống kê)
--   FALSE = bài bình thường (hiện trong thống kê)
CREATE TABLE posts (
    post_id    INT      PRIMARY KEY AUTO_INCREMENT,
    user_id    INT      NOT NULL,
    content    TEXT     NOT NULL,
    is_deleted BOOLEAN  NOT NULL DEFAULT FALSE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- Bảng comments: lưu bình luận
CREATE TABLE comments (
    comment_id INT      PRIMARY KEY AUTO_INCREMENT,
    post_id    INT      NOT NULL,
    user_id    INT      NOT NULL,
    content    TEXT     NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (post_id) REFERENCES posts(post_id)   ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(user_id)   ON DELETE CASCADE
);

-- Bảng friends: lưu quan hệ bạn bè
CREATE TABLE friends (
    user_id   INT         NOT NULL,
    friend_id INT         NOT NULL,
    status    VARCHAR(20) NOT NULL,
    PRIMARY KEY (user_id, friend_id),
    CHECK (user_id != friend_id),                        -- Chặn tự kết bạn
    CHECK (status IN ('pending', 'accepted')),
    FOREIGN KEY (user_id)   REFERENCES users(user_id)   ON DELETE CASCADE,
    FOREIGN KEY (friend_id) REFERENCES users(user_id)   ON DELETE CASCADE
);

-- Bảng likes: lưu lượt thích (composite PK ngăn like nhiều lần)
CREATE TABLE likes (
    user_id INT NOT NULL,
    post_id INT NOT NULL,
    PRIMARY KEY (user_id, post_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id)     ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES posts(post_id)     ON DELETE CASCADE
);


-- ================================================================
-- PHẦN 2: CHỈ MỤC (INDEX)
-- Yêu cầu: tên phải là idx_posts_created_at
-- ================================================================

CREATE INDEX idx_posts_created_at ON posts(created_at);


-- ================================================================
-- PHẦN 3: KHUNG NHÌN (VIEWS)
-- ================================================================

-- Chức năng 1: Hồ sơ người dùng an toàn
-- Tên bắt buộc: view_user_info
-- KHÔNG có cột password
CREATE VIEW view_user_info AS
SELECT
    user_id,
    username,
    email,
    created_at
FROM users;

-- Chức năng 2: Thống kê tương tác bài viết
-- Tên bắt buộc: view_post_statistics
-- [NÂNG CAO] Lọc WHERE is_deleted = FALSE → chỉ đếm bài chưa bị xóa mềm
-- LEFT JOIN → bài chưa có like/comment vẫn xuất hiện với giá trị 0
CREATE VIEW view_post_statistics AS
SELECT
    p.post_id,
    p.content                     AS noi_dung,
    u.username                    AS ten_nguoi_dang,
    COUNT(DISTINCT l.user_id)     AS tong_like,
    COUNT(DISTINCT c.comment_id)  AS tong_comment
FROM posts p
JOIN  users    u ON p.user_id = u.user_id
LEFT JOIN likes    l ON p.post_id = l.post_id
LEFT JOIN comments c ON p.post_id = c.post_id
WHERE p.is_deleted = FALSE          -- [NÂNG CAO] Chỉ thống kê bài chưa xóa
GROUP BY p.post_id, p.content, u.username;


-- ================================================================
-- PHẦN 4: STORED PROCEDURES
-- ================================================================

DELIMITER $$

-- Chức năng 3: Đăng ký tài khoản
-- Tên bắt buộc: sp_add_user
-- Kiểm tra email trùng → báo lỗi "Email đã được sử dụng"
CREATE PROCEDURE sp_add_user(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email    VARCHAR(100)
)
BEGIN
    IF EXISTS (SELECT 1 FROM users WHERE email = p_email) THEN
        -- Dừng lại và trả thông báo lỗi cho ứng dụng
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Email đã được sử dụng';
    ELSE
        INSERT INTO users (username, password, email)
        VALUES (p_username, p_password, p_email);
    END IF;
END$$

-- Chức năng 4: Đăng bài viết & trả về ID bài vừa tạo
-- Tên bắt buộc: sp_create_post
-- Tham số OUT bắt buộc: p_new_post_id
CREATE PROCEDURE sp_create_post(
    IN  p_user_id     INT,
    IN  p_content     TEXT,
    OUT p_new_post_id INT          -- Trả về post_id để ứng dụng điều hướng ngay
)
BEGIN
    INSERT INTO posts (user_id, content)
    VALUES (p_user_id, p_content);

    SET p_new_post_id = LAST_INSERT_ID();
END$$

-- Chức năng 5: Danh sách bạn bè có phân trang
-- Tên bắt buộc: sp_get_friends
-- Chỉ lấy status = 'accepted', dùng LIMIT/OFFSET cho cuộn trang vô hạn
CREATE PROCEDURE sp_get_friends(
    IN p_user_id INT,
    IN p_limit   INT,
    IN p_offset  INT
)
BEGIN
    SELECT
        u.username,
        u.email
    FROM friends f
    JOIN users u ON u.user_id = f.friend_id
    WHERE f.user_id = p_user_id
      AND f.status  = 'accepted'
    LIMIT p_limit OFFSET p_offset;
END$$

DELIMITER ;


-- ================================================================
-- PHẦN 5: DỮ LIỆU MẪU (MOCK DATA)
-- Tối thiểu: 3 người dùng, 3 bài viết, kèm tương tác
-- ================================================================

-- 3 người dùng (+ thêm 2 để dữ liệu bạn bè phong phú hơn)
INSERT INTO users (username, password, email) VALUES
('an_nguyen',  'hashed_pw_1', 'an@example.com'),
('binh_tran',  'hashed_pw_2', 'binh@example.com'),
('chi_le',     'hashed_pw_3', 'chi@example.com'),
('dung_pham',  'hashed_pw_4', 'dung@example.com'),
('em_hoang',   'hashed_pw_5', 'em@example.com');

-- 4 bài viết:
--   post 4 → chưa có tương tác (test LEFT JOIN)
--   post 5 → is_deleted = TRUE (test xóa mềm, sẽ bị ẩn khỏi view_post_statistics)
INSERT INTO posts (user_id, content, is_deleted) VALUES
(1, 'Hôm nay thời tiết đẹp quá!',            FALSE),
(2, 'Vừa học xong môn CSDL, khó nhưng hay!', FALSE),
(3, 'Chia sẻ công thức nấu phở ngon.',        FALSE),
(1, 'Bài viết chưa có ai tương tác.',         FALSE),
(2, 'Bài này đã bị xóa mềm (is_deleted).',   TRUE);   -- Sẽ không hiện trong view

-- Bình luận
INSERT INTO comments (post_id, user_id, content) VALUES
(1, 2, 'Đồng ý, tuyệt vời!'),
(1, 3, 'Đúng rồi, ra ngoài đi thôi.'),
(2, 1, 'Cố lên bạn ơi!'),
(3, 4, 'Cho mình xin công thức với!');

-- Quan hệ bạn bè
INSERT INTO friends (user_id, friend_id, status) VALUES
(1, 2, 'accepted'),
(2, 1, 'accepted'),   -- Kết bạn 2 chiều
(1, 3, 'accepted'),
(3, 1, 'accepted'),
(2, 4, 'pending'),    -- Đang chờ xác nhận
(5, 1, 'pending');

-- Lượt thích
INSERT INTO likes (user_id, post_id) VALUES
(2, 1),
(3, 1),
(4, 1),
(1, 2),
(3, 2),
(1, 3);


-- ================================================================
-- PHẦN 6: KIỂM TRA KẾT QUẢ
-- ================================================================

-- [CF1] Hồ sơ người dùng an toàn: không thấy cột password
SELECT * FROM view_user_info;

-- [CF2] Thống kê tương tác: bài is_deleted=TRUE sẽ không xuất hiện
SELECT * FROM view_post_statistics;

-- [CF3] Đăng ký tài khoản mới hợp lệ
CALL sp_add_user('frank_vo', 'hashed_pw_6', 'frank@example.com');

-- [CF3] Thử email đã tồn tại → sẽ báo lỗi "Email đã được sử dụng"
-- CALL sp_add_user('test', 'hashed_pw_7', 'an@example.com');

-- [CF4] Đăng bài và nhận post_id trả về
CALL sp_create_post(1, 'Bài viết mới!', @new_id);
SELECT @new_id AS post_id_vua_tao;

-- [CF5] Danh sách bạn bè của user 1, lấy 2 người đầu tiên (trang 1)
CALL sp_get_friends(1, 2, 0);

-- [CF5] Trang tiếp theo (bỏ qua 2 người đầu)
-- CALL sp_get_friends(1, 2, 2);