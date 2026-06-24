-- RealRPG Business System - Database Schema
-- Run this SQL file to set up all required tables

-- ============================================
-- BUSINESSES
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_businesses` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL UNIQUE,
    `name` VARCHAR(100) NOT NULL,
    `label` VARCHAR(100) NOT NULL,
    `category` VARCHAR(50) NOT NULL DEFAULT 'other',
    `owner_identifier` VARCHAR(60) NOT NULL,
    `owner_name` VARCHAR(100) NOT NULL,
    `description` TEXT DEFAULT NULL,
    `logo_url` VARCHAR(500) DEFAULT NULL,
    `balance` BIGINT NOT NULL DEFAULT 0,
    `is_open` TINYINT(1) NOT NULL DEFAULT 1,
    `settings` JSON DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_owner` (`owner_identifier`),
    INDEX `idx_category` (`category`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- RANKS
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_ranks` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `name` VARCHAR(50) NOT NULL,
    `grade` INT NOT NULL DEFAULT 1,
    `salary` INT NOT NULL DEFAULT 0,
    `permissions` JSON NOT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- EMPLOYEES
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_employees` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `identifier` VARCHAR(60) NOT NULL,
    `name` VARCHAR(100) NOT NULL,
    `rank_id` INT NOT NULL,
    `salary_override` INT DEFAULT NULL,
    `hired_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `last_clock_in` TIMESTAMP DEFAULT NULL,
    `total_hours` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `is_clocked_in` TINYINT(1) NOT NULL DEFAULT 0,
    `notes` TEXT DEFAULT NULL,
    INDEX `idx_business` (`business_id`),
    INDEX `idx_identifier` (`identifier`),
    UNIQUE KEY `unique_employee` (`business_id`, `identifier`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE,
    FOREIGN KEY (`rank_id`) REFERENCES `realrpg_ranks`(`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- FINANCES / TRANSACTIONS
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_transactions` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `type` ENUM('income', 'expense', 'payroll', 'deposit', 'withdrawal', 'tax') NOT NULL,
    `amount` BIGINT NOT NULL,
    `description` VARCHAR(255) DEFAULT NULL,
    `performed_by` VARCHAR(100) DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    INDEX `idx_type` (`type`),
    INDEX `idx_date` (`created_at`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- PAYROLL RECORDS
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_payroll` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `employee_identifier` VARCHAR(60) NOT NULL,
    `employee_name` VARCHAR(100) NOT NULL,
    `amount` INT NOT NULL,
    `hours_worked` DECIMAL(10,2) DEFAULT 0.00,
    `pay_period_start` TIMESTAMP DEFAULT NULL,
    `pay_period_end` TIMESTAMP DEFAULT NULL,
    `paid_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    INDEX `idx_employee` (`employee_identifier`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- BULLETINS
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_bulletins` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `title` VARCHAR(100) NOT NULL,
    `content` TEXT NOT NULL,
    `author_name` VARCHAR(100) NOT NULL,
    `pinned` TINYINT(1) NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- LOGS
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_logs` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `action` VARCHAR(100) NOT NULL,
    `details` TEXT DEFAULT NULL,
    `performed_by` VARCHAR(100) DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    INDEX `idx_action` (`action`),
    INDEX `idx_date` (`created_at`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- WORKER HOURS (Clock In/Out Records)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_worker_hours` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `employee_identifier` VARCHAR(60) NOT NULL,
    `clock_in` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `clock_out` TIMESTAMP DEFAULT NULL,
    `hours` DECIMAL(10,2) DEFAULT NULL,
    INDEX `idx_business` (`business_id`),
    INDEX `idx_employee` (`employee_identifier`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
