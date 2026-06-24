Config = {}

-- General Settings
Config.Debug = false
Config.TabletCommand = 'business'
Config.AdminGroups = { 'admin', 'superadmin', 'god' }
Config.Currency = '$'

-- Business Settings
Config.MaxBusinessesPerPlayer = 3
Config.BusinessCreationCost = 0 -- 0 = free (admin only anyway)
Config.MaxEmployeesPerBusiness = 50
Config.MaxRanksPerBusiness = 10

-- Default Ranks (created when a new business is made)
Config.DefaultRanks = {
    {
        name = 'Owner',
        grade = 4,
        permissions = {
            manage_employees = true,
            manage_ranks = true,
            manage_finances = true,
            manage_settings = true,
            manage_items = true,
            manage_crafting = true,
            manage_sales = true,
            manage_orders = true,
            manage_features = true,
            view_analytics = true,
            view_logs = true,
            post_bulletins = true,
            access_boss_menu = true,
        }
    },
    {
        name = 'Manager',
        grade = 3,
        permissions = {
            manage_employees = true,
            manage_ranks = false,
            manage_finances = true,
            manage_settings = false,
            manage_items = true,
            manage_crafting = true,
            manage_sales = true,
            manage_orders = true,
            manage_features = false,
            view_analytics = true,
            view_logs = true,
            post_bulletins = true,
            access_boss_menu = true,
        }
    },
    {
        name = 'Employee',
        grade = 2,
        permissions = {
            manage_employees = false,
            manage_ranks = false,
            manage_finances = false,
            manage_settings = false,
            manage_items = false,
            manage_crafting = false,
            manage_sales = true,
            manage_orders = false,
            manage_features = false,
            view_analytics = false,
            view_logs = false,
            post_bulletins = false,
            access_boss_menu = false,
        }
    },
    {
        name = 'Trainee',
        grade = 1,
        permissions = {
            manage_employees = false,
            manage_ranks = false,
            manage_finances = false,
            manage_settings = false,
            manage_items = false,
            manage_crafting = false,
            manage_sales = false,
            manage_orders = false,
            manage_features = false,
            view_analytics = false,
            view_logs = false,
            post_bulletins = false,
            access_boss_menu = false,
        }
    },
}

-- Finance Settings
Config.PayrollInterval = 60 -- minutes between automatic payroll
Config.DefaultSalary = 500
Config.TaxRate = 0.10 -- 10% tax on business income

-- Categories
Config.BusinessCategories = {
    { id = 'restaurant', label = 'Restaurant', icon = 'utensils' },
    { id = 'shop', label = 'Shop', icon = 'store' },
    { id = 'garage', label = 'Garage / Mechanic', icon = 'wrench' },
    { id = 'nightclub', label = 'Nightclub / Bar', icon = 'cocktail' },
    { id = 'services', label = 'Services', icon = 'briefcase' },
    { id = 'manufacturing', label = 'Manufacturing', icon = 'industry' },
    { id = 'other', label = 'Other', icon = 'building' },
}

-- Payroll Types
Config.PayrollTypes = {
    { id = 'hourly', label = 'Hourly' },
    { id = 'salary', label = 'Fixed Salary' },
    { id = 'commission', label = 'Commission Based' },
}

-- Sales Settings
Config.DefaultEmployeeSaleCut = 10  -- 10% of sale goes to employee
Config.DefaultBusinessSaleCut = 90  -- 90% of sale goes to business

-- Crafting Settings
Config.MaxRecipesPerBusiness = 50
Config.MaxIngredientsPerRecipe = 8
Config.CraftingAnimDict = 'mini@repair'
Config.CraftingAnimClip = 'fixing_a_player'

-- Supply Settings
Config.MaxSupplyStationsPerBusiness = 10
Config.MaxStockItemsPerStation = 20
