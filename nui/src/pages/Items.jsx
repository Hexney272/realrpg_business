import React, { useState, useEffect } from 'react'
import { fetchNui } from '../utils/fetchNui'
import { Package, Plus, Trash2, Edit2, Save, X, Utensils, Coffee, Box, Gift } from 'lucide-react'

const ITEM_TYPES = [
  { id: 'item', label: 'Item', icon: Box },
  { id: 'food', label: 'Food', icon: Utensils },
  { id: 'drink', label: 'Drink', icon: Coffee },
  { id: 'mystery_box', label: 'Mystery Box', icon: Gift },
]

const EFFECT_OPTIONS = [
  { key: 'heal', label: 'Heal HP' },
  { key: 'armor', label: 'Add Armor' },
  { key: 'hunger', label: 'Restore Hunger' },
  { key: 'thirst', label: 'Restore Thirst' },
  { key: 'stress', label: 'Reduce Stress' },
  { key: 'stamina', label: 'Restore Stamina' },
]

function Items({ business }) {
  const [items, setItems] = useState([])
  const [showCreate, setShowCreate] = useState(false)
  const [editingItem, setEditingItem] = useState(null)
  const [loading, setLoading] = useState(false)

  useEffect(() => {
    if (!business) return
    loadItems()
  }, [business])

  const loadItems = async () => {
    setLoading(true)
    const result = await fetchNui('getItems', { businessId: business.business_id })
    setItems(result || [])
    setLoading(false)
  }

  const handleDelete = async (itemId) => {
    const result = await fetchNui('deleteItem', { businessId: business.business_id, itemId })
    if (result.success) {
      loadItems()
    }
  }

  if (!business) return null

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white flex items-center gap-2">
            <Package size={24} className="text-orange-400" />
            Items
          </h1>
          <p className="text-gray-400 text-sm mt-1">{items.length} custom items</p>
        </div>
        <button
          onClick={() => { setShowCreate(true); setEditingItem(null) }}
          className="bg-orange-600 hover:bg-orange-500 text-white px-4 py-2 rounded-lg text-sm font-medium flex items-center gap-2"
        >
          <Plus size={16} />
          Create Item
        </button>
      </div>

      {/* Create/Edit Form */}
      {(showCreate || editingItem) && (
        <ItemForm
          business={business}
          item={editingItem}
          onSaved={() => { setShowCreate(false); setEditingItem(null); loadItems() }}
          onCancel={() => { setShowCreate(false); setEditingItem(null) }}
        />
      )}

      {/* Item List */}
      <div className="grid grid-cols-1 gap-3">
        {items.map((item) => (
          <ItemCard
            key={item.id}
            item={item}
            onEdit={() => { setEditingItem(item); setShowCreate(false) }}
            onDelete={() => handleDelete(item.id)}
          />
        ))}
        {items.length === 0 && !showCreate && (
          <div className="text-center py-12 text-gray-500">
            <Package size={48} className="mx-auto mb-3 opacity-50" />
            <p>No custom items yet. Create your first item!</p>
          </div>
        )}
      </div>
    </div>
  )
}

function ItemCard({ item, onEdit, onDelete }) {
  const TypeIcon = ITEM_TYPES.find(t => t.id === item.type)?.icon || Box

  return (
    <div className="bg-dark-800 rounded-xl p-4 border border-white/5 flex items-center justify-between">
      <div className="flex items-center gap-4">
        <div className="w-10 h-10 bg-orange-600/20 rounded-lg flex items-center justify-center">
          <TypeIcon size={20} className="text-orange-400" />
        </div>
        <div>
          <div className="flex items-center gap-2">
            <span className="text-white font-medium">{item.label}</span>
            <span className="text-[10px] bg-white/5 text-gray-400 px-1.5 py-0.5 rounded">{item.item_name}</span>
            <span className={`text-[10px] px-1.5 py-0.5 rounded ${
              item.type === 'food' ? 'bg-green-500/20 text-green-400' :
              item.type === 'drink' ? 'bg-blue-500/20 text-blue-400' :
              item.type === 'mystery_box' ? 'bg-purple-500/20 text-purple-400' :
              'bg-gray-500/20 text-gray-400'
            }`}>{item.type}</span>
          </div>
          <div className="flex items-center gap-3 text-xs text-gray-500 mt-1">
            <span>Weight: {item.weight}g</span>
            <span>Stack: {item.stackable ? item.max_stack : 'No'}</span>
            {item.description && <span className="truncate max-w-[200px]">{item.description}</span>}
          </div>
        </div>
      </div>
      <div className="flex items-center gap-2">
        <button onClick={onEdit} className="text-gray-400 hover:text-white p-1.5 rounded hover:bg-white/5">
          <Edit2 size={14} />
        </button>
        <button onClick={onDelete} className="text-red-400 hover:text-red-300 p-1.5 rounded hover:bg-red-500/10">
          <Trash2 size={14} />
        </button>
      </div>
    </div>
  )
}

function ItemForm({ business, item, onSaved, onCancel }) {
  const [form, setForm] = useState({
    item_name: item?.item_name || '',
    label: item?.label || '',
    type: item?.type || 'item',
    description: item?.description || '',
    image_url: item?.image_url || '',
    weight: item?.weight || 100,
    stackable: item?.stackable !== undefined ? item.stackable : true,
    max_stack: item?.max_stack || 50,
    effects: item?.effects || {},
    animation: item?.animation || { dict: '', clip: '', duration: 3000 },
  })
  const [saving, setSaving] = useState(false)
  const [message, setMessage] = useState(null)

  const handleSubmit = async () => {
    setSaving(true)
    setMessage(null)

    let result
    if (item) {
      result = await fetchNui('updateItem', {
        businessId: business.business_id,
        itemId: item.id,
        data: form
      })
    } else {
      result = await fetchNui('createItem', {
        businessId: business.business_id,
        ...form
      })
    }

    if (result.success) {
      onSaved()
    } else {
      setMessage(result.message)
    }
    setSaving(false)
  }

  const handleLabelChange = (value) => {
    setForm(prev => ({
      ...prev,
      label: value,
      item_name: item ? prev.item_name : value.toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '')
    }))
  }

  const toggleEffect = (key) => {
    setForm(prev => {
      const effects = { ...prev.effects }
      if (effects[key] !== undefined) {
        delete effects[key]
      } else {
        effects[key] = 25
      }
      return { ...prev, effects }
    })
  }

  const setEffectValue = (key, value) => {
    setForm(prev => ({
      ...prev,
      effects: { ...prev.effects, [key]: parseInt(value) || 0 }
    }))
  }

  return (
    <div className="bg-dark-800 rounded-xl p-6 border border-orange-500/20 space-y-5">
      <div className="flex items-center justify-between">
        <h3 className="text-white font-semibold">{item ? 'Edit Item' : 'Create New Item'}</h3>
        <button onClick={onCancel} className="text-gray-400 hover:text-white">
          <X size={18} />
        </button>
      </div>

      {message && (
        <div className="p-3 rounded-lg bg-red-500/10 text-red-400 text-sm">{message}</div>
      )}

      {/* Basic Info */}
      <div className="grid grid-cols-3 gap-3">
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Label *</label>
          <input
            value={form.label}
            onChange={(e) => handleLabelChange(e.target.value)}
            placeholder="Burger"
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
          {!item && <p className="text-gray-600 text-[10px] mt-0.5">ID: {form.item_name || '...'}</p>}
        </div>
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Type *</label>
          <select
            value={form.type}
            onChange={(e) => setForm(p => ({ ...p, type: e.target.value }))}
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          >
            {ITEM_TYPES.map(t => <option key={t.id} value={t.id}>{t.label}</option>)}
          </select>
        </div>
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Weight (grams)</label>
          <input
            type="number"
            value={form.weight}
            onChange={(e) => setForm(p => ({ ...p, weight: parseInt(e.target.value) || 0 }))}
            min={0}
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
      </div>

      <div className="grid grid-cols-2 gap-3">
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Description</label>
          <input
            value={form.description}
            onChange={(e) => setForm(p => ({ ...p, description: e.target.value }))}
            placeholder="A delicious burger..."
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Image URL</label>
          <input
            value={form.image_url}
            onChange={(e) => setForm(p => ({ ...p, image_url: e.target.value }))}
            placeholder="https://..."
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
      </div>

      {/* Stack Settings */}
      <div className="flex items-center gap-4">
        <label className="flex items-center gap-2 text-sm text-gray-300 cursor-pointer">
          <input
            type="checkbox"
            checked={form.stackable}
            onChange={(e) => setForm(p => ({ ...p, stackable: e.target.checked }))}
            className="rounded"
          />
          Stackable
        </label>
        {form.stackable && (
          <div className="flex items-center gap-2">
            <label className="text-xs text-gray-400">Max Stack:</label>
            <input
              type="number"
              value={form.max_stack}
              onChange={(e) => setForm(p => ({ ...p, max_stack: parseInt(e.target.value) || 1 }))}
              min={1}
              max={999}
              className="w-20 bg-dark-700 text-white rounded px-2 py-1 border border-white/10 text-sm"
            />
          </div>
        )}
      </div>

      {/* Effects (for food/drink) */}
      {(form.type === 'food' || form.type === 'drink') && (
        <div>
          <label className="text-xs text-gray-400 mb-2 block">Effects</label>
          <div className="grid grid-cols-3 gap-2">
            {EFFECT_OPTIONS.map(effect => (
              <div key={effect.key} className="flex items-center gap-2">
                <label className="flex items-center gap-1.5 text-xs text-gray-300 cursor-pointer">
                  <input
                    type="checkbox"
                    checked={form.effects[effect.key] !== undefined}
                    onChange={() => toggleEffect(effect.key)}
                    className="rounded"
                  />
                  {effect.label}
                </label>
                {form.effects[effect.key] !== undefined && (
                  <input
                    type="number"
                    value={form.effects[effect.key]}
                    onChange={(e) => setEffectValue(effect.key, e.target.value)}
                    min={1}
                    max={100}
                    className="w-14 bg-dark-900 text-white rounded px-1.5 py-0.5 border border-white/10 text-[11px]"
                  />
                )}
              </div>
            ))}
          </div>
        </div>
      )}

      {/* Animation */}
      <div>
        <label className="text-xs text-gray-400 mb-2 block">Use Animation (optional)</label>
        <div className="grid grid-cols-3 gap-2">
          <input
            value={form.animation.dict}
            onChange={(e) => setForm(p => ({ ...p, animation: { ...p.animation, dict: e.target.value } }))}
            placeholder="Anim Dict"
            className="bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
          <input
            value={form.animation.clip}
            onChange={(e) => setForm(p => ({ ...p, animation: { ...p.animation, clip: e.target.value } }))}
            placeholder="Anim Clip"
            className="bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
          <input
            type="number"
            value={form.animation.duration}
            onChange={(e) => setForm(p => ({ ...p, animation: { ...p.animation, duration: parseInt(e.target.value) || 3000 } }))}
            placeholder="Duration (ms)"
            className="bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
      </div>

      {/* Actions */}
      <div className="flex justify-end gap-2 pt-2">
        <button onClick={onCancel} className="px-4 py-2 text-sm text-gray-400 hover:text-white">
          Cancel
        </button>
        <button
          onClick={handleSubmit}
          disabled={saving || !form.label}
          className="bg-orange-600 hover:bg-orange-500 disabled:bg-gray-600 text-white px-5 py-2 rounded-lg text-sm font-medium flex items-center gap-2"
        >
          <Save size={14} />
          {saving ? 'Saving...' : (item ? 'Update Item' : 'Create Item')}
        </button>
      </div>
    </div>
  )
}

export default Items
