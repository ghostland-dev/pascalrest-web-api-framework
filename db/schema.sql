-- PascalREST example schema (MySQL 8).
CREATE TABLE IF NOT EXISTS users (
  id            INT UNSIGNED NOT NULL AUTO_INCREMENT,
  last_name     VARCHAR(80)  NOT NULL,
  first_name    VARCHAR(80)  NOT NULL,
  email         VARCHAR(160) NOT NULL,
  phone         VARCHAR(20)  NOT NULL DEFAULT '',
  password_salt CHAR(32)     NOT NULL,
  password_hash CHAR(64)     NOT NULL,
  role          VARCHAR(20)  NOT NULL DEFAULT 'user',
  profile_url   VARCHAR(255) NOT NULL DEFAULT '',
  created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Sample data. Both passwords are "change-me".
INSERT INTO users (last_name, first_name, email, phone, password_salt, password_hash, role, profile_url) VALUES
  ('Lovelace', 'Ada',  'ada@example.com',  '+33100000001', '00000000000000000000000000000001', SHA2(CONCAT('00000000000000000000000000000001', 'change-me'), 256), 'admin', 'https://example.com/ada'),
  ('Wirth',    'Niklaus', 'niklaus@example.com', '+41100000002', '00000000000000000000000000000002', SHA2(CONCAT('00000000000000000000000000000002', 'change-me'), 256), 'user', 'https://example.com/niklaus');
