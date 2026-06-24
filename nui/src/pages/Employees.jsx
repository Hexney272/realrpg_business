import React, { useState, useEffect } from 'react'
import { fetchNui } from '../utils/fetchNui'
import { Users, UserPlus, UserMinus, Shield, Clock, Search } from 'lucide-react'

function Employees({ business }) {
  const [employees, setEmployees] = useState([])
  const [ranks, setRanks] = useState([])
  const [onlinePlayers, setOnlinePlayers] = useState([])
  const [showHireModal, setShowHireModal] = useState(false)
  const [search, setSearch] = useState('')
  const [loading, setLoading] = useState(false)

  useEffect(() => {
    if (!business) return
    loadData()
  }, [business])

  const loadData = async () => {
    setLoading(true)
    const [emps, rnks] = await Promise.all([
      fetchNui('getEmployees', { businessId: business.business_id }),
      fetchNui('getRanks', { businessId: business.business_id }),
    ])
    setEmployees(emps || [])
    setRanks(rnks || [])
    setLoading(false)
  }

  const handleHire = async (player, rankId) => {
    const result = await fetchNui('hireEmployee', {
      businessId: business.business_id,
      employee: {
        identifier: player.identifier,
        name: player.name,
        rank_id: rankId,
      }
    })
    if (result.success) {
      setShowHireModal(false)
      loadData()
    }
  }

  const handleFire = async (identifier) => {
    const result = await fetchNui('fireEmployee', {
      businessId: business.business_id,
      identifier,
    })
    if (result.success) loadData()
  }

  const handlePromote = async (identifier, newRankId) => {
    const result = await fetchNui('promoteEmployee', {
      businessId: business.business_id,
      identifier,
      rankId: newRankId,
    })
    if (result.success) loadData()
  }

  const openHireModal = async () => {
    const players = await fetchNui('getOnlinePlayers')
    setOnlinePlayers(players || [])
    setShowHireModal(true)
  }

  const filtered = employees.filter(e =>
    e.name.toLowerCase().includes(search.toLowerCase()) ||
    e.rank_name.toLowerCase().includes(search.toLowerCase())
  )

  if (!business) return null

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white flex items-center gap-2">
            <Users size={24} className="text-primary-400" />
            Employees
          </h1>
          <p className="text-gray-400 text-sm mt-1">{employees.length} total employees</p>
        </div>
        <button
          onClick={openHireModal}
          className="bg-primary-600 hover:bg-primary-500 text-white px-4 py-2 rounded-lg text-sm font-medium flex items-center gap-2 transition-colors"
        >
          <UserPlus size={16} />
          Hire Employee
        </button>
      </div>

      {/* Search */}
      <div className="relative">
        <Search size={16} className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-500" />
        <input
          type="text"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Search employees..."
          className="w-full bg-dark-800 text-white rounded-lg pl-10 pr-4 py-2.5 border border-white/10 focus:outline-none focus:border-primary-500 text-sm"
        />
      </div>

      {/* Employee List */}
      <div className="space-y-2">
        {filtered.map((emp, i) => (
          <div key={i} className="bg-dark-800 rounded-xl p-4 border border-white/5 flex items-center justify-between">
            <div className="flex items-center gap-3">
              <div className={`w-3 h-3 rounded-full ${emp.is_clocked_in ? 'bg-green-400' : 'bg-gray-500'}`} />
              <div>
                <p className="text-white font-medium">{emp.name}</p>
                <div className="flex items-center gap-3 text-xs text-gray-400">
                  <span className="flex items-center gap-1">
                    <Shield size={12} />
                    {emp.rank_name}
                  </span>
                  <span className="flex items-center gap-1">
                    <Clock size={12} />
                    {(emp.total_hours || 0).toFixed(1)}h
                  </span>
                </div>
              </div>
            </div>

            <div className="flex items-center gap-2">
              <select
                value={emp.rank_id}
                onChange={(e) => handlePromote(emp.identifier, parseInt(e.target.value))}
                className="bg-dark-700 text-white text-xs rounded px-2 py-1 border border-white/10"
              >
                {ranks.map(r => (
                  <option key={r.id} value={r.id}>{r.name}</option>
                ))}
              </select>
              <button
                onClick={() => handleFire(emp.identifier)}
                className="text-red-400 hover:text-red-300 p-1.5 rounded hover:bg-red-500/10 transition-colors"
                title="Fire Employee"
              >
                <UserMinus size={16} />
              </button>
            </div>
          </div>
        ))}

        {filtered.length === 0 && (
          <div className="text-center py-8 text-gray-500">
            {search ? 'No employees match your search' : 'No employees yet'}
          </div>
        )}
      </div>

      {/* Hire Modal */}
      {showHireModal && (
        <HireModal
          players={onlinePlayers}
          ranks={ranks}
          onHire={handleHire}
          onClose={() => setShowHireModal(false)}
        />
      )}
    </div>
  )
}

function HireModal({ players, ranks, onHire, onClose }) {
  const [selectedRank, setSelectedRank] = useState(ranks.length > 0 ? ranks[ranks.length - 1].id : null)
  const [search, setSearch] = useState('')

  const filtered = players.filter(p =>
    p.name.toLowerCase().includes(search.toLowerCase())
  )

  return (
    <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50" onClick={onClose}>
      <div className="bg-dark-800 rounded-xl p-6 w-[450px] max-h-[500px] border border-white/10" onClick={e => e.stopPropagation()}>
        <h2 className="text-white font-bold text-lg mb-4">Hire Employee</h2>

        <div className="mb-3">
          <label className="text-xs text-gray-400 mb-1 block">Rank</label>
          <select
            value={selectedRank || ''}
            onChange={(e) => setSelectedRank(parseInt(e.target.value))}
            className="w-full bg-dark-700 text-white rounded-lg px-3 py-2 border border-white/10 text-sm"
          >
            {ranks.filter(r => r.grade < 4).map(r => (
              <option key={r.id} value={r.id}>{r.name}</option>
            ))}
          </select>
        </div>

        <input
          type="text"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Search online players..."
          className="w-full bg-dark-700 text-white rounded-lg px-3 py-2 border border-white/10 text-sm mb-3"
        />

        <div className="space-y-1 max-h-[250px] overflow-y-auto">
          {filtered.map((player, i) => (
            <div key={i} className="flex items-center justify-between p-2 rounded-lg hover:bg-white/5">
              <div>
                <p className="text-white text-sm">{player.name}</p>
                <p className="text-gray-500 text-xs">Job: {player.job}</p>
              </div>
              <button
                onClick={() => onHire(player, selectedRank)}
                className="bg-green-600 hover:bg-green-500 text-white px-3 py-1 rounded text-xs font-medium"
              >
                Hire
              </button>
            </div>
          ))}
          {filtered.length === 0 && (
            <p className="text-gray-500 text-center py-4 text-sm">No online players found</p>
          )}
        </div>

        <button
          onClick={onClose}
          className="w-full mt-4 bg-dark-700 hover:bg-dark-900 text-gray-400 py-2 rounded-lg text-sm"
        >
          Cancel
        </button>
      </div>
    </div>
  )
}

export default Employees
