const isEnvBrowser = () => !window.invokeNative

/**
 * Send a message to the client-side Lua NUI handler
 * @param {string} eventName - The NUI callback name
 * @param {object} data - The data to send
 * @returns {Promise<any>}
 */
export async function fetchNui(eventName, data = {}) {
  if (isEnvBrowser()) {
    // Mock responses for development
    return mockData(eventName, data)
  }

  const options = {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(data),
  }

  const resourceName = window.GetParentResourceName
    ? window.GetParentResourceName()
    : 'realrpg-business'

  const resp = await fetch(`https://${resourceName}/${eventName}`, options)
  return await resp.json()
}

// Mock data for browser development
function mockData(eventName) {
  const mocks = {
    getMyBusinesses: {
      owned: [
        {
          business_id: 'test1234',
          name: 'burger_palace',
          label: 'Burger Palace',
          category: 'restaurant',
          balance: 15000,
          is_open: 1,
          owner_name: 'John Doe',
          created_at: '2024-01-15',
        },
      ],
      employed: [],
    },
    getEmployees: [
      { identifier: 'char1:abc123', name: 'Jane Smith', rank_name: 'Manager', rank_grade: 3, is_clocked_in: 1, total_hours: 24.5 },
      { identifier: 'char1:def456', name: 'Bob Wilson', rank_name: 'Employee', rank_grade: 2, is_clocked_in: 0, total_hours: 12.0 },
    ],
    getRanks: [
      { id: 1, name: 'Owner', grade: 4, salary: 0, permissions: { manage_employees: true, manage_ranks: true, manage_finances: true } },
      { id: 2, name: 'Manager', grade: 3, salary: 750, permissions: { manage_employees: true, manage_finances: true } },
      { id: 3, name: 'Employee', grade: 2, salary: 500, permissions: { manage_sales: true } },
      { id: 4, name: 'Trainee', grade: 1, salary: 250, permissions: {} },
    ],
    getFinanceSummary: { balance: 15000, total_income: 45000, total_expenses: 30000, today_income: 2500, week_income: 12000 },
    getTransactions: [
      { id: 1, type: 'income', amount: 500, description: 'Sale', performed_by: 'Jane', created_at: '2024-01-15 14:30' },
      { id: 2, type: 'payroll', amount: 1250, description: 'Payroll run', performed_by: 'John', created_at: '2024-01-15 12:00' },
    ],
    getOnlinePlayers: [
      { source: 1, identifier: 'char1:abc123', name: 'Jane Smith', job: 'unemployed' },
      { source: 2, identifier: 'char1:def456', name: 'Bob Wilson', job: 'unemployed' },
    ],
    getLogs: [
      { id: 1, action: 'employee_hired', details: 'John hired Jane as Manager', performed_by: 'John', created_at: '2024-01-15 10:00' },
    ],
    isAdmin: true,
  }

  return Promise.resolve(mocks[eventName] || {})
}
