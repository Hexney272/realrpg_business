import React, { useState, useEffect } from 'react'
import { fetchNui } from '../utils/fetchNui'
import {
  MapPin, Plus, Trash2, Edit2, Eye, EyeOff, Navigation,
  Search, Filter, Sofa, Tv, Image, Car, ArrowUpDown
} from 'lucide-react'

const PLACEABLE_TYPES = [
  { id: 'prop', label: 'Prop', icon: '🧱' },
  { id: 'ped', label: 'Ped/NPC', icon: '🧑' },
  { id: 'blip', label: 'Map Blip', icon: '📍' },
  { id: 'seat', label: 'Seat', icon: '🪑' },
  { id: 'tv', label: 'TV', icon: '📺' },
  { id: 'poster', label: 'Poster Board', icon: '🖼️' },
  { id: 'dui_board', label: 'DUI Board', icon: '🖥️' },
  { id: 'animation_target', label: 'Animation', icon: '🏃' },
  { id: 'boss_menu', label: 'Boss Menu', icon: '💼' },
  { id: 'duty', label: 'Duty Point', icon: '⏰' },
  { id: 'clothing', label: 'Clothing', icon: '👔' },
  { id: 'locker', label: 'Locker', icon: '🔒' },
  { id: 'trash', label: 'Trash Can', icon: '🗑️' },
  { id: 'buyable_target', label: 'Buyable Business', icon: '🏪' },
]

function Placeables({ business }) {
  const [placeables, setPlaceables] = useState([])
  const [search, setSearch] = useState('')
  const [typeFilter, setTypeFilter] = useState('all')
  const [showCreate, setShowCreate] = useState(false)
  const [loading, setLoading] = useState(false)

  useEffect(() => {
    if (!business) return
    loadPlaceables()
  }, [business])

  const loadPlaceables = async () => {
    setLoading(true)
    const result = await fetchNui('getPlaceables', {
      businessId: business.business_id,
      type: typeFilter !== 'all' ? typeFilter : undefined
    })
    setPlaceables(result || [])
    setLoading(false)
  }

  useEffect(() => { loadPlaceables() }, [typeFilter])

  const handleDelete = async (placeableId) => {
    const result = await fetchNui('deletePlaceable', {
      businessId: business.business_id,
      placeableId
    })
    if (result.success) loadPlaceables()
  }

  const handleToggle = async (placeableId) => {
    const result = await fetchNui('togglePlaceable', {
      businessId: business.business_id,
      placeableId
    })
    if (result.success) loadPlaceables()
  }

  const handleTeleport = async (coords) => {
    await fetchNui('teleportToPlaceable', { coords })
  }

  const handleStartPlacement = async (type) => {
    await fetchNui('startPlacement', { type, businessId: business.business_id })
    setShowCreate(false)
  }

  const filtered = placeables.filter(p =>
    p.label?.toLowerCase().includes(search.toLowerCase()) ||
    p.type?.toLowerCase().includes(search.toLowerCase())
  )

  // Group by type
  const grouped = {}
  filtered.forEach(p => {
    const t = p.type || 'other'
    if (!grouped[t]) grouped[t] = []
    grouped[t].push(p)
  })

  if (!business) return null

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white flex items-center gap-2">
            <MapPin size={24} className="text-cyan-400" />
            Placed Features
          </h1>
          <p className="text-gray-400 text-sm mt-1">{placeables.length} features placed</p>
        </div>
        <button
          onClick={() => setShowCreate(!showCreate)}
          className="bg-cyan-600 hover:bg-cyan-500 text-white px-4 py-2 rounded-lg text-sm font-medium flex items-center gap-2"
        >
          <Plus size={16} />
          Place New
        </button>
      </div>

      {/* Type Selector for new placement */}
      {showCreate && (
        <div className="bg-dark-800 rounded-xl p-5 border border-cyan-500/20">
          <h3 className="text-white font-semibold mb-3">Select Feature Type</h3>
          <div className="grid grid-cols-4 gap-2">
            {PLACEABLE_TYPES.map(t => (
              <button
                key={t.id}
                onClick={() => handleStartPlacement(t.id)}
                className="bg-dark-700 hover:bg-dark-900 border border-white/5 hover:border-cyan-500/30 rounded-lg p-3 text-center transition-all"
              >
                <span className="text-xl block mb-1">{t.icon}</span>
                <span className="text-white text-xs">{t.label}</span>
              </button>
            ))}
          </div>
        </div>
      )}

      {/* Filters */}
      <div className="flex gap-3">
        <div className="relative flex-1">
          <Search size={16} className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-500" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search features..."
            className="w-full bg-dark-800 text-white rounded-lg pl-10 pr-4 py-2.5 border border-white/10 focus:outline-none focus:border-cyan-500 text-sm"
          />
        </div>
        <select
          value={typeFilter}
          onChange={(e) => setTypeFilter(e.target.value)}
          className="bg-dark-800 text-white rounded-lg px-4 py-2.5 border border-white/10 text-sm"
        >
          <option value="all">All Types</option>
          {PLACEABLE_TYPES.map(t => (
            <option key={t.id} value={t.id}>{t.icon} {t.label}</option>
          ))}
        </select>
      </div>

      {/* Placeable List grouped by type */}
      <div className="space-y-4 max-h-[420px] overflow-y-auto">
        {Object.entries(grouped).map(([type, items]) => {
          const typeInfo = PLACEABLE_TYPES.find(t => t.id === type)
          return (
            <div key={type}>
              <h4 className="text-gray-400 text-xs uppercase tracking-wider mb-2 flex items-center gap-2">
                <span>{typeInfo?.icon || '📦'}</span>
                {typeInfo?.label || type} ({items.length})
              </h4>
              <div className="space-y-1.5">
                {items.map(p => (
                  <div key={p.id} className={`bg-dark-800 rounded-lg p-3 border flex items-center justify-between ${p.is_active ? 'border-white/5' : 'border-red-500/20 opacity-50'}`}>
                    <div className="flex-1 min-w-0">
                      <div className="flex items-center gap-2">
                        <span className="text-white text-sm font-medium truncate">{p.label}</span>
                        {p.job_locked === 1 && (
                          <span className="text-[9px] bg-blue-500/20 text-blue-400 px-1 py-0.5 rounded">Job Lock</span>
                        )}
                        {p.boss_only === 1 && (
                          <span className="text-[9px] bg-purple-500/20 text-purple-400 px-1 py-0.5 rounded">Boss</span>
                        )}
                        {p.model && (
                          <span className="text-[9px] bg-white/5 text-gray-500 px-1 py-0.5 rounded">{p.model}</span>
                        )}
                      </div>
                      <p className="text-gray-500 text-[10px] mt-0.5">
                        ID: {p.id} | ({p.coords?.x?.toFixed(1)}, {p.coords?.y?.toFixed(1)}, {p.coords?.z?.toFixed(1)})
                        {p.placed_by && ` | by ${p.placed_by}`}
                      </p>
                    </div>
                    <div className="flex items-center gap-1 ml-3">
                      <button
                        onClick={() => handleTeleport(p.coords)}
                        className="text-cyan-400 hover:text-cyan-300 p-1.5 rounded hover:bg-cyan-500/10"
                        title="Teleport"
                      >
                        <Navigation size={13} />
                      </button>
                      <button
                        onClick={() => handleToggle(p.id)}
                        className={`p-1.5 rounded hover:bg-white/5 ${p.is_active ? 'text-green-400' : 'text-red-400'}`}
                        title={p.is_active ? 'Disable' : 'Enable'}
                      >
                        {p.is_active ? <Eye size={13} /> : <EyeOff size={13} />}
                      </button>
                      <button
                        onClick={() => handleDelete(p.id)}
                        className="text-red-400 hover:text-red-300 p-1.5 rounded hover:bg-red-500/10"
                        title="Delete"
                      >
                        <Trash2 size={13} />
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          )
        })}

        {Object.keys(grouped).length === 0 && (
          <div className="text-center py-12 text-gray-500">
            <MapPin size={48} className="mx-auto mb-3 opacity-50" />
            <p>No features placed yet. Use "Place New" to add features.</p>
          </div>
        )}
      </div>
    </div>
  )
}

export default Placeables
