CREATE DATABASE miniproject_ss12;
USE miniproject_ss12;

-- 3.1 Bảng Users
CREATE TABLE users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 3.2 Bảng Posts 
CREATE TABLE posts (
    post_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- Tạo Index cho Newsfeed
CREATE INDEX idx_post_created_at ON posts(created_at);

-- 3.3 Bảng Comments 
CREATE TABLE comments (
    comment_id INT AUTO_INCREMENT PRIMARY KEY,
    post_id INT,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- 3.4 Bảng Friends
CREATE TABLE friends (
    user_id INT,
    friend_id INT,
    status VARCHAR(20) CHECK (status IN ('pending', 'accepted')),
    PRIMARY KEY (user_id, friend_id),
    CHECK (user_id != friend_id), -- Chặn tự kết bạn
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (friend_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- 3.5 Bảng Likes
CREATE TABLE likes (
    user_id INT,
    post_id INT,
    PRIMARY KEY (user_id, post_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
);

-- Thêm người dùng mẫu
INSERT INTO users (username, password, email) VALUES 
('nguyenvana', 'hash_pass_1', 'ana@gmail.com'),
('lethib', 'hash_pass_2', 'binhb@gmail.com'),
('tranvanc', 'hash_pass_3', 'cuongc@gmail.com');

-- Thêm bạn bè (nguyenvana kết bạn với lethib)
INSERT INTO friends (user_id, friend_id, status) VALUES 
(1, 2, 'accepted'),
(1, 3, 'pending');

-- Thêm bài viết
INSERT INTO posts (user_id, content) VALUES 
(1, 'Chào buổi sáng mọi người!'),
(2, 'Hôm nay trời đẹp quá.');

-- Thêm tương tác (Like & Comment)
INSERT INTO likes (user_id, post_id) VALUES (2, 1), (3, 1);
INSERT INTO comments (post_id, user_id, content) VALUES 
(1, 2, 'Chào !'),
(1, 3, 'Chúc ngày mới tốt lành.');

-- REQ-01: Hiển thị hồ sơ người dùng an toàn
CREATE VIEW vw_UserInfo AS
SELECT user_id, username, email, created_at
FROM users;

SELECT * FROM vw_UserInfo;

-- REQ-02: Báo cáo tương tác bài viết
CREATE VIEW vw_PostStatistics AS
SELECT 
    p.post_id, 
    p.content, 
    u.username,
    COUNT(DISTINCT l.user_id) AS total_likes,    
    COUNT(DISTINCT c.comment_id) AS total_comments 
FROM posts p
JOIN users u ON p.user_id = u.user_id             
LEFT JOIN likes l ON p.post_id = l.post_id       
LEFT JOIN comments c ON p.post_id = c.post_id
GROUP BY p.post_id; 

SELECT * FROM vw_PostStatistics;

-- REQ-03: sp_AddUser (Đăng ký người dùng mới)
DELIMITER //
CREATE PROCEDURE sp_AddUser(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN
    -- Kiểm tra xem email đã có người dùng chưa
    IF EXISTS (SELECT 1 FROM users WHERE email = p_email) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email đã được sử dụng';
    ELSE
        -- Nếu chưa có thì mới chèn vào bảng
        INSERT INTO users (username, password, email) 
        VALUES (p_username, p_password, p_email);
    END IF;
END //
DELIMITER ; 

-- Đăng ký thành công
CALL sp_AddUser('phamvand', 'pass_123', 'dungd@gmail.com');

-- REQ-04: sp_CreatePost (Đăng bài viết mới)      
DELIMITER //
CREATE PROCEDURE sp_CreatePost(
    IN p_user_id INT,
    IN p_content TEXT,
    OUT p_post_id INT 
)
BEGIN
    INSERT INTO posts (user_id, content) VALUES (p_user_id, p_content);
    SET p_post_id = LAST_INSERT_ID(); -- Lấy mã ID tự động tăng vừa được tạo
END //
DELIMITER ;

CALL sp_CreatePost(3, ' test Stored Procedure', @new_post_id);
SELECT @new_post_id AS NewPostCreated;

SELECT * FROM posts WHERE post_id = @new_post_id;

-- REQ-05: sp_GetFriends (Lấy danh sách bạn bè phân trang)       
DELIMITER //
CREATE PROCEDURE sp_GetFriends(
    IN p_user_id INT,
    IN p_limit INT,   
    IN p_offset INT   
)
BEGIN
    SELECT u.username, u.email
    FROM friends f
    JOIN users u ON f.friend_id = u.user_id
    WHERE f.user_id = p_user_id AND f.status = 'accepted'
    LIMIT p_limit OFFSET p_offset;
END //
DELIMITER ;        

CALL sp_GetFriends(1, 5, 0);