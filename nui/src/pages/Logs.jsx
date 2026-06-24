import React, { useState, useEffect } from 'react'
import { fetchNui } from '../utils/fetchNui'
import { FileText, Search, Filter } from 'lucide-react'

function Logs({ business }) {
  const [logs, setLogs] = useState([])
  const [search, setSearch] = useState('')
  const [filter, setFilter] = useState('all')
  const [loading, setLoading] = useState(false)

  useEffect(() => {
    if (!business) return
    loadLogs()
  }, [business])

  const loadLogs = async () => {
    setLoading(true)
    const result = await fetchNui('getLogs', { businessId: business.business_id, limit: 100 })
    setLogs(result || [])
    setLoading(false)
  }

  const actions = [...new Set(logs.map(l => l.action))]

  const filtered = logs.filter(log => {
    const matchesSearch = log.details?.toLowerCase().includes(search.toLowerCase()) ||
      log.performed_by?.toLowerCase().includes(search.toLowerCase())
    const matchesFilter = filter === 'all' || log.action === filter
    return matchesSearch && matchesFilter
  })

  const getActionColor = (action) => {
    if (action.includes('hired') || action.includes('created')) return 'bg-green-500/20 text-green-400'
    if (action.includes('fired') || action.includes('deleted')) return 'bg-red-500/20 text-red-400'
    if (action.includes('updated') || action.includes('promoted')) return 'bg-blue-500/20 text-blue-400'
    if (action.includes('payroll')) return 'bg-purple-500/20 text-purple-400'
    return 'bg-gray-500/20 text-gray-400'
  }

  if (!business) return null

  return (
    <div className="space-y-6 animate-fade-in">
      <div>
        <h1 className="text-2xl font-bold text-white flex items-center gap-2">
          <FileText size={24} className="text-primary-400" />
          Activity Logs
        </h1>
        <p className="text-gray-400 text-sm mt-1">{logs.length} log entries</p>
      </div>

      {/* Filters */}
      <div className="flex gap-3">
        <div className="relative flex-1">
          <Search size={16} className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-500" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search logs..."
            className="w-full bg-dark-800 text-white rounded-lg pl-10 pr-4 py-2.5 border border-white/10 focus:outline-none focus:border-primary-500 text-sm"
          />
        </div>
        <select
          value={filter}
          onChange={(e) => setFilter(e.target.value)}
          className="bg-dark-800 text-white rounded-lg px-4 py-2.5 border border-white/10 text-sm"
        >
          <option value="all">All Actions</option>
          {actions.map(a => (
            <option key={a} value={a}>{a.replace(/_/g, ' ')}</option>
          ))}
        </select>
      </div>

      {/* Log entries */}
      <div className="bg-dark-800 rounded-xl border border-white/5 divide-y divide-white/5 max-h-[450px] overflow-y-auto">
        {filtered.map((log, i) => (
          <div key={i} className="p-4 flex items-start gap-3">
            <span className={`text-[10px] px-2 py-0.5 rounded font-medium whitespace-nowrap mt-0.5 ${getActionColor(log.action)}`}>
              {log.action.replace(/_/g, ' ')}
            </span>
            <div className="flex-1 min-w-0">
              <p className="text-white text-sm">{log.details}</p>
              <p className="text-gray-500 text-xs mt-1">by {log.performed_by} • {log.created_at}</p>
            </div>
          </div>
        ))}
        {filtered.length === 0 && (
          <div className="p-8 text-center text-gray-500 text-sm">No logs found</div>
        )}
      </div>
    </div>
  )
}

export default Logs
