import React, { useState, useEffect } from 'react'
import { fetchNui } from '../utils/fetchNui'
import {
  DollarSign, Users, TrendingUp, Clock, Building2, Activity
} from 'lucide-react'

function StatCard({ icon: Icon, label, value, color }) {
  return (
    <div className="bg-dark-800 rounded-xl p-4 border border-white/5">
      <div className="flex items-center gap-3">
        <div className={`p-2 rounded-lg ${color}`}>
          <Icon size={20} className="text-white" />
        </div>
        <div>
          <p className="text-gray-400 text-xs">{label}</p>
          <p className="text-white font-bold text-lg">{value}</p>
        </div>
      </div>
    </div>
  )
}

function Dashboard({ business }) {
  const [summary, setSummary] = useState(null)
  const [employees, setEmployees] = useState([])
  const [loading, setLoading] = useState(false)

  useEffect(() => {
    if (!business) return
    loadData()
  }, [business])

  const loadData = async () => {
    setLoading(true)
    try {
      const [financeSummary, emps] = await Promise.all([
        fetchNui('getFinanceSummary', { businessId: business.business_id }),
        fetchNui('getEmployees', { businessId: business.business_id }),
      ])
      setSummary(financeSummary)
      setEmployees(emps || [])
    } catch (e) {
      console.error(e)
    }
    setLoading(false)
  }

  if (!business) {
    return (
      <div className="h-full flex items-center justify-center">
        <div className="text-center">
          <Building2 size={64} className="text-gray-600 mx-auto mb-4" />
          <h2 className="text-white text-xl font-bold mb-2">Welcome to RealRPG Business</h2>
          <p className="text-gray-400">Select a business from the sidebar or create a new one.</p>
        </div>
      </div>
    )
  }

  const formatMoney = (amount) => `$${(amount || 0).toLocaleString()}`
  const clockedIn = employees.filter(e => e.is_clocked_in === 1).length

  return (
    <div className="space-y-6 animate-fade-in">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">{business.label}</h1>
          <p className="text-gray-400 text-sm capitalize">{business.category} • Owner: {business.owner_name}</p>
        </div>
        <div className={`px-3 py-1 rounded-full text-xs font-medium ${
          business.is_open ? 'bg-green-500/20 text-green-400' : 'bg-red-500/20 text-red-400'
        }`}>
          {business.is_open ? 'Open' : 'Closed'}
        </div>
      </div>

      {/* Stats Grid */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard icon={DollarSign} label="Balance" value={formatMoney(summary?.balance)} color="bg-green-600" />
        <StatCard icon={TrendingUp} label="Today's Income" value={formatMoney(summary?.today_income)} color="bg-blue-600" />
        <StatCard icon={Users} label="Employees" value={employees.length} color="bg-purple-600" />
        <StatCard icon={Clock} label="Clocked In" value={clockedIn} color="bg-orange-600" />
      </div>

      {/* Quick Info */}
      <div className="grid grid-cols-2 gap-4">
        <div className="bg-dark-800 rounded-xl p-5 border border-white/5">
          <h3 className="text-white font-semibold mb-3 flex items-center gap-2">
            <Activity size={16} className="text-primary-400" />
            Financial Overview
          </h3>
          <div className="space-y-2">
            <div className="flex justify-between text-sm">
              <span className="text-gray-400">Weekly Income</span>
              <span className="text-green-400">{formatMoney(summary?.week_income)}</span>
            </div>
            <div className="flex justify-between text-sm">
              <span className="text-gray-400">Total Income</span>
              <span className="text-green-400">{formatMoney(summary?.total_income)}</span>
            </div>
            <div className="flex justify-between text-sm">
              <span className="text-gray-400">Total Expenses</span>
              <span className="text-red-400">{formatMoney(summary?.total_expenses)}</span>
            </div>
          </div>
        </div>

        <div className="bg-dark-800 rounded-xl p-5 border border-white/5">
          <h3 className="text-white font-semibold mb-3 flex items-center gap-2">
            <Users size={16} className="text-primary-400" />
            Staff Overview
          </h3>
          <div className="space-y-2">
            {employees.slice(0, 5).map((emp, i) => (
              <div key={i} className="flex items-center justify-between text-sm">
                <div className="flex items-center gap-2">
                  <div className={`w-2 h-2 rounded-full ${emp.is_clocked_in ? 'bg-green-400' : 'bg-gray-500'}`} />
                  <span className="text-gray-300">{emp.name}</span>
                </div>
                <span className="text-gray-500 text-xs">{emp.rank_name}</span>
              </div>
            ))}
            {employees.length === 0 && (
              <p className="text-gray-500 text-sm">No employees yet</p>
            )}
          </div>
        </div>
      </div>
    </div>
  )
}

export default Dashboard
