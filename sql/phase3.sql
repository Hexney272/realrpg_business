-- RealRPG Business System - Phase 3: Placeable Features
-- Run this SQL file after phase2.sql

-- ============================================
-- PLACEABLES (Universal table for all placed features)
-- Types: prop, ped, blip, target, register, crafting_station,
--        supply_cabinet, locker, boss_menu, duty, clothing,
--        trash, garage, seat, animation_target, tv, poster,
--        dui_board, buyable_target
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_placeables` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `type` VARCHAR(30) NOT NULL,
    `label` VARCHAR(100) NOT NULL DEFAULT 'Placed Feature',
    `coords` JSON NOT NULL,
    `rotation` JSON DEFAULT NULL,
    `model` VARCHAR(100) DEFAULT NULL,
    `data` JSON DEFAULT NULL,
    `job_locked` TINYINT(1) NOT NULL DEFAULT 1,
    `boss_only` TINYINT(1) NOT NULL DEFAULT 0,
    `help_text` VARCHAR(255) DEFAULT NULL,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `placed_by` VARCHAR(100) DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    INDEX `idx_type` (`type`),
    INDEX `idx_active` (`is_active`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- ZONES (Business zones, auto clock-out, restricted areas)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_zones` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `label` VARCHAR(100) NOT NULL DEFAULT 'Zone',
    `type` ENUM('business', 'clock_out', 'restricted', 'custom') NOT NULL DEFAULT 'business',
    `points` JSON NOT NULL,
    `min_z` FLOAT DEFAULT NULL,
    `max_z` FLOAT DEFAULT NULL,
    `thickness` FLOAT NOT NULL DEFAULT 4.0,
    `data` JSON DEFAULT NULL,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `placed_by` VARCHAR(100) DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    INDEX `idx_type` (`type`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- ELEVATORS (Multi-floor elevator system)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_elevators` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `label` VARCHAR(100) NOT NULL DEFAULT 'Elevator',
    `job_locked` TINYINT(1) NOT NULL DEFAULT 0,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `placed_by` VARCHAR(100) DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- ELEVATOR FLOORS
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_elevator_floors` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `elevator_id` INT NOT NULL,
    `floor_number` INT NOT NULL DEFAULT 1,
    `label` VARCHAR(50) NOT NULL DEFAULT 'Floor 1',
    `coords` JSON NOT NULL,
    `heading` FLOAT NOT NULL DEFAULT 0.0,
    INDEX `idx_elevator` (`elevator_id`),
    FOREIGN KEY (`elevator_id`) REFERENCES `realrpg_elevators`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- GARAGES (Business vehicle garages)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_garages` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `label` VARCHAR(100) NOT NULL DEFAULT 'Business Garage',
    `coords` JSON NOT NULL,
    `spawn_coords` JSON NOT NULL,
    `spawn_heading` FLOAT NOT NULL DEFAULT 0.0,
    `job_locked` TINYINT(1) NOT NULL DEFAULT 1,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `placed_by` VARCHAR(100) DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- GARAGE VEHICLES (vehicles assigned to business)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_garage_vehicles` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `garage_id` INT NOT NULL,
    `model` VARCHAR(50) NOT NULL,
    `label` VARCHAR(100) NOT NULL,
    `plate` VARCHAR(10) NOT NULL,
    `properties` JSON DEFAULT NULL,
    `is_out` TINYINT(1) NOT NULL DEFAULT 0,
    `last_used_by` VARCHAR(100) DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    INDEX `idx_garage` (`garage_id`),
    UNIQUE KEY `unique_plate` (`plate`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE,
    FOREIGN KEY (`garage_id`) REFERENCES `realrpg_garages`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
