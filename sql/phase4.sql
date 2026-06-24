-- RealRPG Business System - Phase 4: Orders & Deliveries
-- Run this SQL file after phase3.sql

-- ============================================
-- DELIVERY MISSIONS (NPC-driven delivery jobs)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_delivery_routes` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `label` VARCHAR(100) NOT NULL,
    `description` TEXT DEFAULT NULL,
    `reward_min` INT NOT NULL DEFAULT 100,
    `reward_max` INT NOT NULL DEFAULT 500,
    `xp_reward` INT NOT NULL DEFAULT 10,
    `required_rank` INT NOT NULL DEFAULT 1,
    `vehicle_model` VARCHAR(50) DEFAULT NULL,
    `cooldown_minutes` INT NOT NULL DEFAULT 5,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- DELIVERY WAYPOINTS (stops along a route)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_delivery_waypoints` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `route_id` INT NOT NULL,
    `order_index` INT NOT NULL DEFAULT 1,
    `label` VARCHAR(100) NOT NULL DEFAULT 'Delivery Point',
    `coords` JSON NOT NULL,
    `drop_animation` VARCHAR(50) DEFAULT 'WORLD_HUMAN_STAND_MOBILE',
    `wait_time` INT NOT NULL DEFAULT 3,
    INDEX `idx_route` (`route_id`),
    FOREIGN KEY (`route_id`) REFERENCES `realrpg_delivery_routes`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- DELIVERY HISTORY (completed deliveries)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_delivery_history` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `route_id` INT NOT NULL,
    `employee_identifier` VARCHAR(60) NOT NULL,
    `employee_name` VARCHAR(100) NOT NULL,
    `reward` INT NOT NULL DEFAULT 0,
    `completed_stops` INT NOT NULL DEFAULT 0,
    `total_stops` INT NOT NULL DEFAULT 0,
    `completed_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    INDEX `idx_employee` (`employee_identifier`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- BUSINESS ORDERS (orders placed by business for supplies/items)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_orders` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `order_type` ENUM('supply', 'ingredient', 'package', 'custom') NOT NULL DEFAULT 'supply',
    `status` ENUM('pending', 'processing', 'ready', 'in_transit', 'delivered', 'cancelled') NOT NULL DEFAULT 'pending',
    `items` JSON NOT NULL,
    `total_cost` INT NOT NULL DEFAULT 0,
    `notes` TEXT DEFAULT NULL,
    `ordered_by` VARCHAR(100) NOT NULL,
    `ordered_by_identifier` VARCHAR(60) NOT NULL,
    `pickup_point_id` INT DEFAULT NULL,
    `delivery_time` INT NOT NULL DEFAULT 5,
    `delivered_at` TIMESTAMP DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    INDEX `idx_status` (`status`),
    INDEX `idx_type` (`order_type`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- PACKAGE PICKUP POINTS (where orders can be collected)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_pickup_points` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `label` VARCHAR(100) NOT NULL DEFAULT 'Package Pickup',
    `coords` JSON NOT NULL,
    `job_locked` TINYINT(1) NOT NULL DEFAULT 1,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    `placed_by` VARCHAR(100) DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================
-- ORDER ITEMS CATALOG (what can be ordered from supplier)
-- ============================================
CREATE TABLE IF NOT EXISTS `realrpg_order_catalog` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `business_id` VARCHAR(16) NOT NULL,
    `item_name` VARCHAR(50) NOT NULL,
    `label` VARCHAR(100) NOT NULL,
    `cost_per_unit` INT NOT NULL DEFAULT 10,
    `min_order` INT NOT NULL DEFAULT 1,
    `max_order` INT NOT NULL DEFAULT 100,
    `category` VARCHAR(50) DEFAULT 'general',
    `delivery_time` INT NOT NULL DEFAULT 5,
    `is_active` TINYINT(1) NOT NULL DEFAULT 1,
    INDEX `idx_business` (`business_id`),
    FOREIGN KEY (`business_id`) REFERENCES `realrpg_businesses`(`business_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
