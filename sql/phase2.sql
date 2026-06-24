-- RealRPG Business System - Phase 2: Items, Crafting & Sales
-- Run this SQL file after install.sql

-- ============================================
-- CUSTOM ITEMS (business-created items)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_items` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `item_name` VARCHAR(50) NOT NULL,
    `label` VARCHAR(100) NOT NULL,
    `type` ENUM('food', 'drink', 'item', 'mystery_box') NOT NULL DEFAULT 'item',
    `description` TEXT DEFAULT NULL,
    `image_url` VARCHAR(500) DEFAULT NULL,
    `weight` INT NOT NULL DEFAULT 100,
    `stackable` TINYINT(1) NOT NULL DEFAULT 1,
    `max_stack` INT NOT NULL DEFAULT 50,
    `effects` JSON DEFAULT NULL,
    `animation` JSON DEFAULT NULL,
    `metadata` JSON DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    UNIQUE KEY `unique_item` (`item_name`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- RECIPES (crafting recipes)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_recipes` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `name` VARCHAR(100) NOT NULL,
    `result_item` VARCHAR(50) NOT NULL,
    `result_count` INT NOT NULL DEFAULT 1,
    `craft_time` INT NOT NULL DEFAULT 5,
    `required_rank` INT NOT NULL DEFAULT 1,
    `category` VARCHAR(50) DEFAULT 'general',
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- RECIPE INGREDIENTS
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_recipe_ingredients` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `recipe_id` INT NOT NULL,
    `item_name` VARCHAR(50) NOT NULL,
    `count` INT NOT NULL DEFAULT 1,
    FOREIGN KEY (`recipe_id`) REFERENCES `realrpg_recipes`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- CRAFTING STATIONS (placed in world)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_crafting_stations` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `label` VARCHAR(100) NOT NULL DEFAULT 'Crafting Station',
    `coords` JSON NOT NULL,
    `categories` JSON DEFAULT NULL,
    `job_locked` TINYINT(1) NOT NULL DEFAULT 1,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- BUSINESS MENU (items for sale)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_menu_items` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `item_name` VARCHAR(50) NOT NULL,
    `label` VARCHAR(100) NOT NULL,
    `price` INT NOT NULL DEFAULT 0,
    `category` VARCHAR(50) DEFAULT 'general',
    `description` TEXT DEFAULT NULL,
    `image_url` VARCHAR(500) DEFAULT NULL,
    `is_available` TINYINT(1) NOT NULL DEFAULT 1,
    `stock` INT NOT NULL DEFAULT -1,
    `discount_percent` INT NOT NULL DEFAULT 0,
    `sort_order` INT NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- REGISTERS (placed in world)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_registers` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `label` VARCHAR(100) NOT NULL DEFAULT 'Register',
    `coords` JSON NOT NULL,
    `job_locked` TINYINT(1) NOT NULL DEFAULT 1,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- SALES RECORDS
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_sales` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `register_id` INT DEFAULT NULL,
    `employee_identifier` VARCHAR(60) NOT NULL,
    `employee_name` VARCHAR(100) NOT NULL,
    `customer_identifier` VARCHAR(60) DEFAULT NULL,
    `customer_name` VARCHAR(100) DEFAULT NULL,
    `items` JSON NOT NULL,
    `subtotal` INT NOT NULL DEFAULT 0,
    `discount` INT NOT NULL DEFAULT 0,
    `total` INT NOT NULL DEFAULT 0,
    `employee_cut` INT NOT NULL DEFAULT 0,
    `business_cut` INT NOT NULL DEFAULT 0,
    `payment_method` ENUM('cash', 'bank') NOT NULL DEFAULT 'cash',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    INDEX `idx_employee` (`employee_identifier`),
    INDEX `idx_date` (`created_at`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- SUPPLY STATIONS (for restocking ingredients)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_supply_stations` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `label` VARCHAR(100) NOT NULL DEFAULT 'Supply Cabinet',
    `coords` JSON NOT NULL,
    `job_locked` TINYINT(1) NOT NULL DEFAULT 1,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- SUPPLY STOCK (what's in each supply station)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_supply_stock` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `supply_station_id` INT NOT NULL,
    `business_id` VARCHAR(16) NOT NULL,
    `item_name` VARCHAR(50) NOT NULL,
    `quantity` INT NOT NULL DEFAULT 0,
    `max_quantity` INT NOT NULL DEFAULT 100,
    `cost_per_unit` INT NOT NULL DEFAULT 10,
    UNIQUE KEY `unique_stock` (`supply_station_id`, `item_name`),
    FOREIGN KEY (`supply_station_id`) REFERENCES `realrpg_supply_stations`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- MYSTERY BOX CONTENTS
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_mystery_box_items` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `item_id` INT NOT NULL,
    `reward_item` VARCHAR(50) NOT NULL,
    `reward_count` INT NOT NULL DEFAULT 1,
    `chance` DECIMAL(5,2) NOT NULL DEFAULT 10.00,
    FOREIGN KEY (`item_id`) REFERENCES `realrpg_items`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
