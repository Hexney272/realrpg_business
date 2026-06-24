-- RealRPG Business System - Phase 6: Media & Displays
-- Run this SQL file after phase5.sql

-- ============================================
-- DUI SCREENS (Dynamic URL Integration)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_dui_screens` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `label` VARCHAR(100) NOT NULL DEFAULT 'Screen',
    `type` ENUM('tv', 'poster', 'menu_board', 'advertisement', 'dui') NOT NULL DEFAULT 'tv',
    `url` VARCHAR(1000) DEFAULT NULL,
    `image_url` VARCHAR(1000) DEFAULT NULL,
    `coords` JSON NOT NULL,
    `rotation` JSON DEFAULT NULL,
    `scale` JSON DEFAULT NULL,
    `model` VARCHAR(100) DEFAULT NULL,
    `render_target` VARCHAR(100) DEFAULT NULL,
    `width` INT NOT NULL DEFAULT 1920,
    `height` INT NOT NULL DEFAULT 1080,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `job_locked` TINYINT(1) NOT NULL DEFAULT 0,
    `placed_by` VARCHAR(100) DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    INDEX `idx_type` (`type`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- MEDIA LIBRARY (uploaded images/videos for businesses)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_media_library` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `label` VARCHAR(100) NOT NULL,
    `type` ENUM('image', 'video', 'url') NOT NULL DEFAULT 'image',
    `url` VARCHAR(1000) NOT NULL,
    `thumbnail_url` VARCHAR(1000) DEFAULT NULL,
    `uploaded_by` VARCHAR(100) DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
