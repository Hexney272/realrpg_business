# RealRPG Business System

A complete in-game business creation, management, employee, crafting, sales, and economy system for FiveM.

![Version](https://img.shields.io/badge/version-1.0.0-blue)
![Framework](https://img.shields.io/badge/framework-ESX-green)
![Lua](https://img.shields.io/badge/lua-5.4-purple)

---

## Features

### Business Management
- In-Game Business Creator (admin only)
- Business Tablet (`/business` command)
- Job & Rank Management (custom ranks with granular permissions)
- Employee Management (hire, fire, promote)
- Boss Menu
- Business Finances (balance, deposit, withdraw)
- Payroll System (manual run, scaled by rank)
- Worker Hours (clock in/out tracking)
- Bulletins
- Leaderboards & Analytics
- Activity Logs
- Business Settings

### Hiring System
- Job Applications with custom questions
- Application Reviews (accept/reject with rank selection)
- Applicant Email/Messaging system
- "Now Hiring" toggle for businesses
- Auto-accept/reject messages
- Browse hiring businesses

### Items & Crafting
- Custom Item Creation (food, drink, item, mystery box)
- Item Effects (heal, armor, hunger, thirst, stress, stamina)
- Item Animations
- Recipe System (ingredients, craft time, rank requirement)
- Crafting Stations (ox_target world interaction)
- Supply Stations & Item Stocking
- Mystery Boxes (weighted random rewards)

### Sales & Menus
- Custom Register UI (NUI)
- Register Sales (employee-to-customer)
- Customer Self-Service Ordering
- Discounts (percentage-based)
- Manual Price Override
- Business Sale Cuts / Employee Sale Shares
- Menu Management
- Item Pricing & Stock Management
- Sales Analytics (top items, top employees, daily/weekly)

### Orders & Deliveries
- Business Order Catalog (configurable items, pricing, delivery time)
- Cart-based Order Placement
- Timed Auto-Delivery (deducts from business balance)
- Order Cancellation with Refund
- NPC Delivery Missions (GPS waypoints, vehicle spawn, progress bar)
- Scaled Rewards (based on completion %)
- Package Pickup Points
- Delivery History

### Placeable Features (19 types)
- Registers
- Crafting Stations
- Supply Cabinets
- Personal Lockers
- Boss Menu Targets
- Duty Targets (Clock In/Out)
- Clothing Targets
- Trash Cans
- Business Garages (vehicle spawn/store)
- Seats
- Blips
- Peds/NPCs
- Props
- Animation Targets
- TVs
- Poster Boards
- DUI Boards
- Zones (business, auto clock-out, restricted)
- Multi-Floor Elevators
- Buyable Business Targets

### Garages & Zones
- Vehicle Selection & Management
- Business Zones (poly zones with enter/exit events)
- Auto Clock-Out Zones
- Zone Editing
- Multi-Floor Elevators with fade transition

### Media & Displays
- Watchable TVs (DUI render target)
- Poster Boards (DUI texture on prop)
- Menu Boards
- Advertisement Boards
- DUI Displays (custom URL)
- Media Library (per business)
- NUI Media Viewer

---

## Dependencies

| Resource | Required |
|----------|----------|
| [es_extended](https://github.com/esx-framework/esx_core) | Yes |
| [ox_lib](https://github.com/overextended/ox_lib) | Yes |
| [ox_target](https://github.com/overextended/ox_target) | Yes |
| [ox_inventory](https://github.com/overextended/ox_inventory) | Yes |
| [oxmysql](https://github.com/overextended/oxmysql) | Yes |

---

## Installation

### 1. Download & Place
```
resources/[realrpg]/realrpg_business/
```

### 2. Database Setup
Run the SQL files **in order** on your MySQL/MariaDB database:
```sql
-- Run these in sequence:
sql/install.sql      -- Core tables (businesses, ranks, employees, etc.)
sql/phase2.sql       -- Items, recipes, crafting, menu, sales, supply
sql/phase3.sql       -- Placeables, zones, elevators, garages
sql/phase4.sql       -- Orders, deliveries, pickup points
sql/phase5.sql       -- Hiring system (applications, questions, emails)
sql/phase6.sql       -- Media & displays (DUI screens, media library)
```

### 3. Server Config
Add to your `server.cfg`:
```cfg
ensure ox_lib
ensure oxmysql
ensure ox_target
ensure ox_inventory
ensure es_extended
ensure realrpg_business
```

### 4. Build NUI (optional - dist is included)
If you want to modify the UI:
```bash
cd nui/
npm install
npm run build
```

---

## Configuration

All configuration is in `shared/config.lua`:

```lua
Config.TabletCommand = 'business'     -- Command to open tablet
Config.AdminGroups = { 'admin', 'superadmin', 'god' }
Config.MaxBusinessesPerPlayer = 3
Config.MaxEmployeesPerBusiness = 50
Config.MaxRanksPerBusiness = 10
Config.DefaultSalary = 500
Config.TaxRate = 0.10                 -- 10% tax on income
Config.DefaultEmployeeSaleCut = 10    -- 10% to employee on sales
Config.DefaultBusinessSaleCut = 90    -- 90% to business on sales
Config.PayrollInterval = 60           -- minutes
```

---

## Commands

| Command | Description | Permission |
|---------|-------------|------------|
| `/business` | Open the business tablet | Everyone |
| `/createbusiness` | Open business creator UI | Admin only |
| `/canceldelivery` | Cancel current delivery mission | Everyone |

---

## Usage

### For Admins
1. Use `/createbusiness` to create a new business
2. Set the owner, category, and starting balance
3. The owner automatically gets the "Owner" rank with full permissions

### For Business Owners
1. Open `/business` to access the tablet
2. Manage employees, ranks, finances, items, recipes, menu, and more
3. Place features in the world (crafting stations, registers, etc.)
4. Configure hiring settings and review applications
5. Set up delivery routes for employees

### For Employees
1. Open `/business` to see your business dashboard
2. Clock in/out at duty targets
3. Process sales at registers
4. Craft items at crafting stations
5. Run delivery missions for rewards
6. Take/restock supplies

### For Customers
1. Interact with register targets to browse the menu
2. Self-service ordering with cash or bank payment
3. Apply for jobs at businesses that are hiring

---

## Project Structure

```
realrpg_business/
├── fxmanifest.lua              -- Resource manifest
├── .gitignore
├── shared/
│   ├── config.lua              -- All configuration
│   └── utils.lua               -- Utility functions
├── bridge/
│   ├── client.lua              -- ESX client bridge
│   └── server.lua              -- ESX server bridge
├── client/
│   ├── main.lua                -- Tablet command & NUI control
│   ├── nui.lua                 -- All NUI callbacks (70+)
│   ├── tablet.lua              -- Admin creator event
│   ├── crafting.lua            -- Crafting station interaction
│   ├── register.lua            -- Register & sales flow
│   ├── supply.lua              -- Supply cabinet interaction
│   ├── placeables.lua          -- Prop/Ped/Blip/Target spawning
│   ├── zones.lua               -- Poly zone management
│   ├── garages.lua             -- Vehicle spawn/store
│   ├── elevators.lua           -- Multi-floor elevator
│   ├── placement.lua           -- Raycast placement tool
│   ├── deliveries.lua          -- NPC delivery missions
│   ├── pickups.lua             -- Package pickup points
│   └── media.lua               -- DUI screen rendering
├── server/
│   ├── main.lua                -- Initialization
│   ├── business.lua            -- Business CRUD
│   ├── employees.lua           -- Employee management
│   ├── ranks.lua               -- Rank management
│   ├── finances.lua            -- Financial operations
│   ├── items.lua               -- Custom item creation
│   ├── crafting.lua            -- Recipe & crafting logic
│   ├── sales.lua               -- Sales processing & analytics
│   ├── supply.lua              -- Supply station management
│   ├── placeables.lua          -- Placeable CRUD (19 types)
│   ├── zones.lua               -- Zone management
│   ├── garages.lua             -- Garage & vehicle management
│   ├── elevators.lua           -- Elevator system
│   ├── orders.lua              -- Business order system
│   ├── deliveries.lua          -- Delivery route management
│   ├── hiring.lua              -- Hiring & application system
│   ├── media.lua               -- DUI screen management
│   └── callbacks.lua           -- All ox_lib callbacks (116)
├── sql/
│   ├── install.sql             -- Core tables
│   ├── phase2.sql              -- Items & sales tables
│   ├── phase3.sql              -- Placeables & zones tables
│   ├── phase4.sql              -- Orders & deliveries tables
│   ├── phase5.sql              -- Hiring tables
│   └── phase6.sql              -- Media tables
└── nui/
    ├── package.json
    ├── vite.config.js
    ├── tailwind.config.js
    ├── src/
    │   ├── App.jsx             -- Main app with routing
    │   ├── main.jsx            -- Entry point
    │   ├── index.css           -- Tailwind + custom styles
    │   ├── components/
    │   │   └── Sidebar.jsx     -- Navigation sidebar
    │   ├── pages/
    │   │   ├── Dashboard.jsx
    │   │   ├── BusinessCreator.jsx
    │   │   ├── Employees.jsx
    │   │   ├── Ranks.jsx
    │   │   ├── Hiring.jsx
    │   │   ├── Items.jsx
    │   │   ├── Recipes.jsx
    │   │   ├── Menu.jsx
    │   │   ├── Orders.jsx
    │   │   ├── Placeables.jsx
    │   │   ├── Finances.jsx
    │   │   ├── Logs.jsx
    │   │   └── Settings.jsx
    │   └── utils/
    │       └── fetchNui.js     -- NUI communication helper
    └── dist/                   -- Built production files
```

---

## Tech Stack

| Component | Technology |
|-----------|-----------|
| Framework | ESX (es_extended) |
| UI Library | ox_lib (context menus, notifications, progress bars) |
| Target System | ox_target (world interactions) |
| Inventory | ox_inventory (items, stashes) |
| Database | MySQL/MariaDB via oxmysql |
| Frontend | React 18 + Tailwind CSS 3 |
| Build Tool | Vite 4 |
| Icons | Lucide React |

---

## Database Schema

**30+ tables** organized across 6 SQL files:

- `realrpg_businesses` - Core business data
- `realrpg_ranks` - Custom ranks with JSON permissions
- `realrpg_employees` - Employee records with clock tracking
- `realrpg_transactions` - Financial transaction log
- `realrpg_payroll` - Payroll history
- `realrpg_bulletins` - Business announcements
- `realrpg_logs` - Activity audit trail
- `realrpg_worker_hours` - Clock in/out records
- `realrpg_items` - Custom business items
- `realrpg_recipes` - Crafting recipes
- `realrpg_recipe_ingredients` - Recipe ingredients
- `realrpg_crafting_stations` - World crafting points
- `realrpg_menu_items` - Sales menu
- `realrpg_registers` - Cash registers
- `realrpg_sales` - Sale records
- `realrpg_supply_stations` - Supply cabinets
- `realrpg_supply_stock` - Stock levels
- `realrpg_mystery_box_items` - Mystery box rewards
- `realrpg_placeables` - Universal placed features
- `realrpg_zones` - Business poly zones
- `realrpg_elevators` - Elevator systems
- `realrpg_elevator_floors` - Elevator floor data
- `realrpg_garages` - Business garages
- `realrpg_garage_vehicles` - Garage vehicle inventory
- `realrpg_delivery_routes` - Delivery mission routes
- `realrpg_delivery_waypoints` - Route waypoints
- `realrpg_delivery_history` - Delivery completion records
- `realrpg_orders` - Business supply orders
- `realrpg_pickup_points` - Package collection points
- `realrpg_order_catalog` - Orderable items catalog
- `realrpg_application_questions` - Hiring questions
- `realrpg_applications` - Job applications
- `realrpg_application_emails` - Application messaging
- `realrpg_hiring_settings` - Per-business hiring config
- `realrpg_dui_screens` - DUI display screens
- `realrpg_media_library` - Uploaded media assets

---

## Permissions System

Each rank has granular permissions:

| Permission | Description |
|------------|-------------|
| `manage_employees` | Hire, fire, promote |
| `manage_ranks` | Create, edit, delete ranks |
| `manage_finances` | Deposit, withdraw, payroll |
| `manage_settings` | Business settings |
| `manage_items` | Create/edit items |
| `manage_crafting` | Manage recipes |
| `manage_sales` | Process sales, manage menu |
| `manage_orders` | Place/cancel orders |
| `manage_features` | Place/edit world features |
| `view_analytics` | View sales analytics |
| `view_logs` | View activity logs |
| `post_bulletins` | Post announcements |
| `access_boss_menu` | Access boss menu |

---

## License

All rights reserved. This resource is proprietary software.

---

## Author

RealRPG Development Team
