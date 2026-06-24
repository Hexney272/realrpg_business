-- RealRPG Business System - Phase 5: Hiring System
-- Run this SQL file after phase4.sql

-- ============================================
-- APPLICATION QUESTIONS (configured per business)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_application_questions` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `question` VARCHAR(500) NOT NULL,
    `type` ENUM('text', 'textarea', 'select', 'number') NOT NULL DEFAULT 'text',
    `options` JSON DEFAULT NULL,
    `required` TINYINT(1) NOT NULL DEFAULT 1,
    `sort_order` INT NOT NULL DEFAULT 0,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- JOB APPLICATIONS (submitted by players)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_applications` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `applicant_identifier` VARCHAR(60) NOT NULL,
    `applicant_name` VARCHAR(100) NOT NULL,
    `status` ENUM('pending', 'reviewing', 'accepted', 'rejected', 'withdrawn') NOT NULL DEFAULT 'pending',
    `answers` JSON NOT NULL,
    `reviewer_identifier` VARCHAR(60) DEFAULT NULL,
    `reviewer_name` VARCHAR(100) DEFAULT NULL,
    `review_notes` TEXT DEFAULT NULL,
    `rank_id` INT DEFAULT NULL,
    `submitted_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `reviewed_at` TIMESTAMP DEFAULT NULL,
    INDEX `idx_business` (`business_id`),
    INDEX `idx_applicant` (`applicant_identifier`),
    INDEX `idx_status` (`status`),
    UNIQUE KEY `unique_pending_app` (`business_id`, `applicant_identifier`, `status`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- APPLICANT EMAILS / MESSAGES
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_application_emails` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `application_id` INT NOT NULL,
    `sender_type` ENUM('business', 'applicant') NOT NULL,
    `sender_name` VARCHAR(100) NOT NULL,
    `subject` VARCHAR(200) NOT NULL,
    `body` TEXT NOT NULL,
    `is_read` TINYINT(1) NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_application` (`application_id`),
    FOREIGN KEY (`application_id`) REFERENCES `realrpg_applications`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- HIRING SETTINGS (per business)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_hiring_settings` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL UNIQUE,
    `is_hiring` TINYINT(1) NOT NULL DEFAULT 0,
    `hiring_message` TEXT DEFAULT NULL,
    `auto_reject_message` TEXT DEFAULT NULL,
    `auto_accept_message` TEXT DEFAULT NULL,
    `default_rank_id` INT DEFAULT NULL,
    `max_pending_applications` INT NOT NULL DEFAULT 20,
    `require_questions` TINYINT(1) NOT NULL DEFAULT 1,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
