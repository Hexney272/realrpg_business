import React, { useState, useEffect } from 'react'
import { fetchNui } from '../utils/fetchNui'
import { Shield, Plus, Trash2, Save, Edit2 } from 'lucide-react'

const ALL_PERMISSIONS = [
  { key: 'manage_employees', label: 'Manage Employees' },
  { key: 'manage_ranks', label: 'Manage Ranks' },
  { key: 'manage_finances', label: 'Manage Finances' },
  { key: 'manage_settings', label: 'Manage Settings' },
  { key: 'manage_items', label: 'Manage Items' },
  { key: 'manage_crafting', label: 'Manage Crafting' },
  { key: 'manage_sales', label: 'Manage Sales' },
  { key: 'manage_orders', label: 'Manage Orders' },
  { key: 'manage_features', label: 'Manage Features' },
  { key: 'view_analytics', label: 'View Analytics' },
  { key: 'view_logs', label: 'View Logs' },
  { key: 'post_bulletins', label: 'Post Bulletins' },
  { key: 'access_boss_menu', label: 'Access Boss Menu' },
]

function Ranks({ business }) {
  const [ranks, setRanks] = useState([])
  const [showCreate, setShowCreate] = useState(false)
  const [editingRank, setEditingRank] = useState(null)
  const [newRank, setNewRank] = useState({ name: '', grade: 1, salary: 500, permissions: {} })

  useEffect(() => {
    if (!business) return
    loadRanks()
  }, [business])

  const loadRanks = async () => {
    const result = await fetchNui('getRanks', { businessId: business.business_id })
    setRanks(result || [])
  }

  const handleCreate = async () => {
    const result = await fetchNui('createRank', {
      businessId: business.business_id,
      rank: newRank,
    })
    if (result.success) {
      setShowCreate(false)
      setNewRank({ name: '', grade: 1, salary: 500, permissions: {} })
      loadRanks()
    }
  }

  const handleUpdate = async (rankId, data) => {
    const result = await fetchNui('updateRank', {
      businessId: business.business_id,
      rankId,
      rank: data,
    })
    if (result.success) {
      setEditingRank(null)
      loadRanks()
    }
  }

  const handleDelete = async (rankId) => {
    const result = await fetchNui('deleteRank', {
      businessId: business.business_id,
      rankId,
    })
    if (result.success) loadRanks()
  }

  if (!business) return null

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white flex items-center gap-2">
            <Shield size={24} className="text-primary-400" />
            Ranks
          </h1>
          <p className="text-gray-400 text-sm mt-1">Manage job ranks and permissions</p>
        </div>
        <button
          onClick={() => setShowCreate(!showCreate)}
          className="bg-primary-600 hover:bg-primary-500 text-white px-4 py-2 rounded-lg text-sm font-medium flex items-center gap-2"
        >
          <Plus size={16} />
          New Rank
        </button>
      </div>

      {/* Create form */}
      {showCreate && (
        <RankForm
          rank={newRank}
          setRank={setNewRank}
          onSave={handleCreate}
          onCancel={() => setShowCreate(false)}
          title="Create New Rank"
        />
      )}

      {/* Rank List */}
      <div className="space-y-3">
        {ranks.map(rank => (
          <div key={rank.id} className="bg-dark-800 rounded-xl p-4 border border-white/5">
            {editingRank === rank.id ? (
              <RankForm
                rank={rank}
                setRank={(updated) => {
                  setRanks(prev => prev.map(r => r.id === rank.id ? { ...r, ...updated } : r))
                }}
                onSave={(data) => handleUpdate(rank.id, data || rank)}
                onCancel={() => setEditingRank(null)}
                title={`Editing: ${rank.name}`}
                isEdit
              />
            ) : (
              <div className="flex items-center justify-between">
                <div>
                  <div className="flex items-center gap-3">
                    <span className="text-white font-medium">{rank.name}</span>
                    <span className="text-xs bg-primary-600/20 text-primary-400 px-2 py-0.5 rounded">
                      Grade {rank.grade}
                    </span>
                    <span className="text-xs text-gray-400">
                      ${rank.salary}/pay
                    </span>
                  </div>
                  <div className="flex gap-1 mt-2 flex-wrap">
                    {Object.entries(rank.permissions || {}).filter(([, v]) => v).map(([key]) => (
                      <span key={key} className="text-[10px] bg-white/5 text-gray-400 px-1.5 py-0.5 rounded">
                        {key.replace(/_/g, ' ')}
                      </span>
                    ))}
                  </div>
                </div>
                <div className="flex items-center gap-2">
                  <button onClick={() => setEditingRank(rank.id)} className="text-gray-400 hover:text-white p-1.5 rounded hover:bg-white/5">
                    <Edit2 size={14} />
                  </button>
                  {rank.grade < 4 && (
                    <button onClick={() => handleDelete(rank.id)} className="text-red-400 hover:text-red-300 p-1.5 rounded hover:bg-red-500/10">
                      <Trash2 size={14} />
                    </button>
                  )}
                </div>
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  )
}

function RankForm({ rank, setRank, onSave, onCancel, title, isEdit }) {
  const [localRank, setLocalRank] = useState({ ...rank })

  const togglePermission = (key) => {
    setLocalRank(prev => ({
      ...prev,
      permissions: { ...prev.permissions, [key]: !prev.permissions?.[key] }
    }))
  }

  return (
    <div className="bg-dark-700 rounded-xl p-4 border border-white/10 space-y-4">
      <h3 className="text-white font-semibold text-sm">{title}</h3>
      <div className="grid grid-cols-3 gap-3">
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Name</label>
          <input
            value={localRank.name}
            onChange={(e) => setLocalRank(p => ({ ...p, name: e.target.value }))}
            className="w-full bg-dark-900 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Grade</label>
          <input
            type="number"
            value={localRank.grade}
            onChange={(e) => setLocalRank(p => ({ ...p, grade: parseInt(e.target.value) || 1 }))}
            min={1}
            max={3}
            className="w-full bg-dark-900 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Salary</label>
          <input
            type="number"
            value={localRank.salary}
            onChange={(e) => setLocalRank(p => ({ ...p, salary: parseInt(e.target.value) || 0 }))}
            min={0}
            className="w-full bg-dark-900 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
      </div>

      <div>
        <label className="text-xs text-gray-400 mb-2 block">Permissions</label>
        <div className="grid grid-cols-3 gap-2">
          {ALL_PERMISSIONS.map(perm => (
            <label key={perm.key} className="flex items-center gap-2 text-xs text-gray-300 cursor-pointer">
              <input
                type="checkbox"
                checked={localRank.permissions?.[perm.key] || false}
                onChange={() => togglePermission(perm.key)}
                className="rounded"
              />
              {perm.label}
            </label>
          ))}
        </div>
      </div>

      <div className="flex justify-end gap-2">
        <button onClick={onCancel} className="px-3 py-1.5 text-sm text-gray-400 hover:text-white">Cancel</button>
        <button
          onClick={() => onSave(localRank)}
          className="bg-primary-600 hover:bg-primary-500 text-white px-4 py-1.5 rounded-lg text-sm flex items-center gap-1"
        >
          <Save size={14} />
          Save
        </button>
      </div>
    </div>
  )
}

export default Ranks
