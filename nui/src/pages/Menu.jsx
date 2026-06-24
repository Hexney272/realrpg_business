import React, { useState, useEffect } from 'react'
import { fetchNui } from '../utils/fetchNui'
import {
  ShoppingBag, Plus, Trash2, Edit2, Save, X, Tag, Percent,
  TrendingUp, BarChart3, DollarSign, Eye, EyeOff
} from 'lucide-react'

function Menu({ business }) {
  const [menuItems, setMenuItems] = useState([])
  const [businessItems, setBusinessItems] = useState([])
  const [salesData, setSalesData] = useState(null)
  const [showCreate, setShowCreate] = useState(false)
  const [editingItem, setEditingItem] = useState(null)
  const [activeTab, setActiveTab] = useState('menu')
  const [loading, setLoading] = useState(false)

  useEffect(() => {
    if (!business) return
    loadData()
  }, [business])

  const loadData = async () => {
    setLoading(true)
    const [menu, items, sales] = await Promise.all([
      fetchNui('getMenuItems', { businessId: business.business_id }),
      fetchNui('getItems', { businessId: business.business_id }),
      fetchNui('getSalesAnalytics', { businessId: business.business_id }),
    ])
    setMenuItems(menu || [])
    setBusinessItems(items || [])
    setSalesData(sales)
    setLoading(false)
  }

  const handleRemove = async (menuItemId) => {
    const result = await fetchNui('removeMenuItem', { businessId: business.business_id, menuItemId })
    if (result.success) loadData()
  }

  const handleToggleAvailable = async (menuItem) => {
    await fetchNui('updateMenuItem', {
      businessId: business.business_id,
      menuItemId: menuItem.id,
      data: { is_available: !menuItem.is_available }
    })
    loadData()
  }

  if (!business) return null

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white flex items-center gap-2">
            <ShoppingBag size={24} className="text-emerald-400" />
            Menu & Sales
          </h1>
          <p className="text-gray-400 text-sm mt-1">{menuItems.length} items on menu</p>
        </div>
        <button
          onClick={() => { setShowCreate(true); setEditingItem(null) }}
          className="bg-emerald-600 hover:bg-emerald-500 text-white px-4 py-2 rounded-lg text-sm font-medium flex items-center gap-2"
        >
          <Plus size={16} />
          Add to Menu
        </button>
      </div>

      {/* Tabs */}
      <div className="flex gap-1 bg-dark-800 rounded-lg p-1 w-fit">
        <button
          onClick={() => setActiveTab('menu')}
          className={`px-4 py-2 rounded-md text-sm font-medium ${
            activeTab === 'menu' ? 'bg-emerald-600 text-white' : 'text-gray-400 hover:text-white'
          }`}
        >
          Menu Items
        </button>
        <button
          onClick={() => setActiveTab('sales')}
          className={`px-4 py-2 rounded-md text-sm font-medium ${
            activeTab === 'sales' ? 'bg-emerald-600 text-white' : 'text-gray-400 hover:text-white'
          }`}
        >
          Sales Analytics
        </button>
      </div>

      {activeTab === 'menu' && (
        <>
          {/* Create/Edit Form */}
          {(showCreate || editingItem) && (
            <MenuItemForm
              business={business}
              menuItem={editingItem}
              businessItems={businessItems}
              onSaved={() => { setShowCreate(false); setEditingItem(null); loadData() }}
              onCancel={() => { setShowCreate(false); setEditingItem(null) }}
            />
          )}

          {/* Menu Item List */}
          <div className="space-y-2">
            {menuItems.map((item) => (
              <MenuItemCard
                key={item.id}
                item={item}
                onEdit={() => { setEditingItem(item); setShowCreate(false) }}
                onRemove={() => handleRemove(item.id)}
                onToggle={() => handleToggleAvailable(item)}
              />
            ))}
            {menuItems.length === 0 && !showCreate && (
              <div className="text-center py-12 text-gray-500">
                <ShoppingBag size={48} className="mx-auto mb-3 opacity-50" />
                <p>No items on the menu yet. Add your first item!</p>
              </div>
            )}
          </div>
        </>
      )}

      {activeTab === 'sales' && <SalesAnalytics data={salesData} />}
    </div>
  )
}

function MenuItemCard({ item, onEdit, onRemove, onToggle }) {
  const finalPrice = item.discount_percent > 0
    ? Math.floor(item.price * (1 - item.discount_percent / 100))
    : item.price

  return (
    <div className={`bg-dark-800 rounded-xl p-4 border ${item.is_available ? 'border-white/5' : 'border-red-500/20 opacity-60'}`}>
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-4">
          <div className="w-10 h-10 bg-emerald-600/20 rounded-lg flex items-center justify-center">
            <Tag size={18} className="text-emerald-400" />
          </div>
          <div>
            <div className="flex items-center gap-2">
              <span className="text-white font-medium">{item.label}</span>
              <span className="text-[10px] bg-white/5 text-gray-400 px-1.5 py-0.5 rounded">{item.item_name}</span>
              {item.discount_percent > 0 && (
                <span className="text-[10px] bg-yellow-500/20 text-yellow-400 px-1.5 py-0.5 rounded flex items-center gap-0.5">
                  <Percent size={8} /> {item.discount_percent}% off
                </span>
              )}
              {!item.is_available && (
                <span className="text-[10px] bg-red-500/20 text-red-400 px-1.5 py-0.5 rounded">Unavailable</span>
              )}
            </div>
            <div className="flex items-center gap-3 text-xs text-gray-400 mt-1">
              <span className="flex items-center gap-1">
                <DollarSign size={11} />
                {item.discount_percent > 0 ? (
                  <><span className="line-through text-gray-600">${item.price}</span> <span className="text-emerald-400">${finalPrice}</span></>
                ) : (
                  <span className="text-emerald-400">${item.price}</span>
                )}
              </span>
              <span>Category: {item.category || 'general'}</span>
              <span>Stock: {item.stock === -1 ? 'Unlimited' : item.stock}</span>
            </div>
          </div>
        </div>

        <div className="flex items-center gap-2">
          <button
            onClick={onToggle}
            className={`p-1.5 rounded hover:bg-white/5 ${item.is_available ? 'text-green-400' : 'text-red-400'}`}
            title={item.is_available ? 'Make Unavailable' : 'Make Available'}
          >
            {item.is_available ? <Eye size={14} /> : <EyeOff size={14} />}
          </button>
          <button onClick={onEdit} className="text-gray-400 hover:text-white p-1.5 rounded hover:bg-white/5">
            <Edit2 size={14} />
          </button>
          <button onClick={onRemove} className="text-red-400 hover:text-red-300 p-1.5 rounded hover:bg-red-500/10">
            <Trash2 size={14} />
          </button>
        </div>
      </div>
    </div>
  )
}

function MenuItemForm({ business, menuItem, businessItems, onSaved, onCancel }) {
  const [form, setForm] = useState({
    item_name: menuItem?.item_name || '',
    label: menuItem?.label || '',
    price: menuItem?.price || 0,
    category: menuItem?.category || 'general',
    description: menuItem?.description || '',
    image_url: menuItem?.image_url || '',
    stock: menuItem?.stock ?? -1,
    discount_percent: menuItem?.discount_percent || 0,
    sort_order: menuItem?.sort_order || 0,
  })
  const [saving, setSaving] = useState(false)
  const [message, setMessage] = useState(null)

  const handleItemSelect = (itemName) => {
    const selected = businessItems.find(i => i.item_name === itemName)
    setForm(prev => ({
      ...prev,
      item_name: itemName,
      label: selected?.label || prev.label,
      description: selected?.description || prev.description,
      image_url: selected?.image_url || prev.image_url,
    }))
  }

  const handleSubmit = async () => {
    setSaving(true)
    setMessage(null)

    let result
    if (menuItem) {
      result = await fetchNui('updateMenuItem', {
        businessId: business.business_id,
        menuItemId: menuItem.id,
        data: form
      })
    } else {
      result = await fetchNui('addMenuItem', {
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

  return (
    <div className="bg-dark-800 rounded-xl p-6 border border-emerald-500/20 space-y-5">
      <div className="flex items-center justify-between">
        <h3 className="text-white font-semibold">{menuItem ? 'Edit Menu Item' : 'Add to Menu'}</h3>
        <button onClick={onCancel} className="text-gray-400 hover:text-white"><X size={18} /></button>
      </div>

      {message && <div className="p-3 rounded-lg bg-red-500/10 text-red-400 text-sm">{message}</div>}

      <div className="grid grid-cols-3 gap-3">
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Item *</label>
          {!menuItem ? (
            <select
              value={form.item_name}
              onChange={(e) => handleItemSelect(e.target.value)}
              className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
            >
              <option value="">Select item...</option>
              {businessItems.map(item => (
                <option key={item.id} value={item.item_name}>{item.label} ({item.item_name})</option>
              ))}
            </select>
          ) : (
            <input value={form.item_name} disabled className="w-full bg-dark-900 text-gray-400 rounded px-3 py-2 border border-white/10 text-sm" />
          )}
        </div>
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Display Label</label>
          <input
            value={form.label}
            onChange={(e) => setForm(p => ({ ...p, label: e.target.value }))}
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Price ($) *</label>
          <input
            type="number"
            value={form.price}
            onChange={(e) => setForm(p => ({ ...p, price: parseInt(e.target.value) || 0 }))}
            min={0}
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
      </div>

      <div className="grid grid-cols-4 gap-3">
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Category</label>
          <input
            value={form.category}
            onChange={(e) => setForm(p => ({ ...p, category: e.target.value }))}
            placeholder="general"
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Stock (-1=unlimited)</label>
          <input
            type="number"
            value={form.stock}
            onChange={(e) => setForm(p => ({ ...p, stock: parseInt(e.target.value) }))}
            min={-1}
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Discount %</label>
          <input
            type="number"
            value={form.discount_percent}
            onChange={(e) => setForm(p => ({ ...p, discount_percent: Math.max(0, Math.min(100, parseInt(e.target.value) || 0)) }))}
            min={0}
            max={100}
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Sort Order</label>
          <input
            type="number"
            value={form.sort_order}
            onChange={(e) => setForm(p => ({ ...p, sort_order: parseInt(e.target.value) || 0 }))}
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
      </div>

      <div>
        <label className="text-xs text-gray-400 mb-1 block">Description</label>
        <input
          value={form.description}
          onChange={(e) => setForm(p => ({ ...p, description: e.target.value }))}
          placeholder="Item description for customers..."
          className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
        />
      </div>

      {form.discount_percent > 0 && (
        <div className="bg-yellow-500/10 border border-yellow-500/20 rounded-lg p-3 text-sm text-yellow-400">
          Final price: <strong>${Math.floor(form.price * (1 - form.discount_percent / 100))}</strong> (was ${form.price})
        </div>
      )}

      <div className="flex justify-end gap-2 pt-2">
        <button onClick={onCancel} className="px-4 py-2 text-sm text-gray-400 hover:text-white">Cancel</button>
        <button
          onClick={handleSubmit}
          disabled={saving || !form.item_name || !form.price}
          className="bg-emerald-600 hover:bg-emerald-500 disabled:bg-gray-600 text-white px-5 py-2 rounded-lg text-sm font-medium flex items-center gap-2"
        >
          <Save size={14} />
          {saving ? 'Saving...' : (menuItem ? 'Update' : 'Add to Menu')}
        </button>
      </div>
    </div>
  )
}

function SalesAnalytics({ data }) {
  if (!data) {
    return <div className="text-center py-8 text-gray-500">Loading sales data...</div>
  }

  return (
    <div className="space-y-5">
      {/* Summary Cards */}
      <div className="grid grid-cols-2 gap-4">
        <div className="bg-dark-800 rounded-xl p-5 border border-white/5">
          <p className="text-gray-400 text-xs">Today</p>
          <p className="text-white text-2xl font-bold mt-1">${(data.today?.revenue || 0).toLocaleString()}</p>
          <p className="text-gray-500 text-xs mt-1">{data.today?.count || 0} sales</p>
        </div>
        <div className="bg-dark-800 rounded-xl p-5 border border-white/5">
          <p className="text-gray-400 text-xs">This Week</p>
          <p className="text-white text-2xl font-bold mt-1">${(data.week?.revenue || 0).toLocaleString()}</p>
          <p className="text-gray-500 text-xs mt-1">{data.week?.count || 0} sales</p>
        </div>
      </div>

      {/* Top Items */}
      <div className="bg-dark-800 rounded-xl p-5 border border-white/5">
        <h3 className="text-white font-semibold mb-3 flex items-center gap-2">
          <BarChart3 size={16} className="text-emerald-400" />
          Top Selling Items
        </h3>
        <div className="space-y-2">
          {(data.top_items || []).map((item, i) => (
            <div key={i} className="flex items-center justify-between py-1.5">
              <div className="flex items-center gap-2">
                <span className="text-gray-500 text-xs w-5">#{i + 1}</span>
                <span className="text-white text-sm">{item.label || item.item_name}</span>
              </div>
              <div className="flex items-center gap-4 text-xs">
                <span className="text-gray-400">{item.total_qty} sold</span>
                <span className="text-emerald-400">${(item.total_revenue || 0).toLocaleString()}</span>
              </div>
            </div>
          ))}
          {(!data.top_items || data.top_items.length === 0) && (
            <p className="text-gray-500 text-sm text-center py-3">No sales data yet</p>
          )}
        </div>
      </div>

      {/* Top Employees */}
      <div className="bg-dark-800 rounded-xl p-5 border border-white/5">
        <h3 className="text-white font-semibold mb-3 flex items-center gap-2">
          <TrendingUp size={16} className="text-emerald-400" />
          Top Employees by Sales
        </h3>
        <div className="space-y-2">
          {(data.top_employees || []).map((emp, i) => (
            <div key={i} className="flex items-center justify-between py-1.5">
              <div className="flex items-center gap-2">
                <span className="text-gray-500 text-xs w-5">#{i + 1}</span>
                <span className="text-white text-sm">{emp.employee_name}</span>
              </div>
              <div className="flex items-center gap-4 text-xs">
                <span className="text-gray-400">{emp.sale_count} sales</span>
                <span className="text-emerald-400">${(emp.total_revenue || 0).toLocaleString()}</span>
              </div>
            </div>
          ))}
          {(!data.top_employees || data.top_employees.length === 0) && (
            <p className="text-gray-500 text-sm text-center py-3">No sales data yet</p>
          )}
        </div>
      </div>
    </div>
  )
}

export default Menu
