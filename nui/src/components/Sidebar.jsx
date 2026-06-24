import React from 'react'
import {
  LayoutDashboard, Users, Shield, DollarSign, FileText,
  Settings, Plus, X, Building2, ChevronDown, Package, FlaskConical, ShoppingBag, MapPin, Truck, ClipboardList
} from 'lucide-react'

const navItems = [
  { id: 'dashboard', label: 'Dashboard', icon: LayoutDashboard },
  { id: 'employees', label: 'Employees', icon: Users },
  { id: 'ranks', label: 'Ranks', icon: Shield },
  { id: 'hiring', label: 'Hiring', icon: ClipboardList },
  { id: 'items', label: 'Items', icon: Package },
  { id: 'recipes', label: 'Recipes', icon: FlaskConical },
  { id: 'menu', label: 'Menu & Sales', icon: ShoppingBag },
  { id: 'orders', label: 'Orders', icon: Truck },
  { id: 'placeables', label: 'Features', icon: MapPin },
  { id: 'finances', label: 'Finances', icon: DollarSign },
  { id: 'logs', label: 'Logs', icon: FileText },
  { id: 'settings', label: 'Settings', icon: Settings },
]

function Sidebar({ currentPage, setCurrentPage, businesses, activeBusiness, setActiveBusiness, isAdmin, playerName, onClose }) {
  const allBusinesses = [...(businesses?.owned || []), ...(businesses?.employed || [])]

  return (
    <aside className="w-[260px] bg-dark-800 border-r border-white/5 flex flex-col">
      {/* Header */}
      <div className="p-4 border-b border-white/5 flex items-center justify-between">
        <div className="flex items-center gap-2">
          <Building2 size={22} className="text-primary-500" />
          <span className="font-bold text-white text-lg">RealRPG</span>
        </div>
        <button
          onClick={onClose}
          className="text-gray-400 hover:text-white transition-colors p-1 rounded hover:bg-white/5"
        >
          <X size={18} />
        </button>
      </div>

      {/* Business Selector */}
      <div className="p-3 border-b border-white/5">
        <label className="text-xs text-gray-500 uppercase tracking-wider mb-1 block">Active Business</label>
        {allBusinesses.length > 0 ? (
          <select
            className="w-full bg-dark-700 text-white text-sm rounded-lg px-3 py-2 border border-white/10 focus:outline-none focus:border-primary-500"
            value={activeBusiness?.business_id || ''}
            onChange={(e) => {
              const biz = allBusinesses.find(b => b.business_id === e.target.value)
              setActiveBusiness(biz)
            }}
          >
            {allBusinesses.map(biz => (
              <option key={biz.business_id} value={biz.business_id}>
                {biz.label}
              </option>
            ))}
          </select>
        ) : (
          <p className="text-gray-500 text-sm">No businesses</p>
        )}
      </div>

      {/* Navigation */}
      <nav className="flex-1 p-3 space-y-1 overflow-y-auto">
        {navItems.map(item => {
          const Icon = item.icon
          const isActive = currentPage === item.id
          return (
            <button
              key={item.id}
              onClick={() => setCurrentPage(item.id)}
              disabled={!activeBusiness && item.id !== 'dashboard'}
              className={`w-full flex items-center gap-3 px-3 py-2.5 rounded-lg text-sm font-medium transition-all ${
                isActive
                  ? 'bg-primary-600/20 text-primary-400 border border-primary-500/30'
                  : 'text-gray-400 hover:text-white hover:bg-white/5'
              } ${!activeBusiness && item.id !== 'dashboard' ? 'opacity-40 cursor-not-allowed' : ''}`}
            >
              <Icon size={18} />
              {item.label}
            </button>
          )
        })}

        {/* Admin: Create Business */}
        {isAdmin && (
          <button
            onClick={() => setCurrentPage('creator')}
            className={`w-full flex items-center gap-3 px-3 py-2.5 rounded-lg text-sm font-medium transition-all mt-4 ${
              currentPage === 'creator'
                ? 'bg-green-600/20 text-green-400 border border-green-500/30'
                : 'text-green-400 hover:text-green-300 hover:bg-green-500/10 border border-green-500/20'
            }`}
          >
            <Plus size={18} />
            Create Business
          </button>
        )}
      </nav>

      {/* Footer */}
      <div className="p-3 border-t border-white/5">
        <div className="flex items-center gap-2 px-3 py-2">
          <div className="w-8 h-8 bg-primary-600 rounded-full flex items-center justify-center">
            <span className="text-white text-xs font-bold">
              {(playerName || 'U')[0].toUpperCase()}
            </span>
          </div>
          <div>
            <p className="text-white text-sm font-medium truncate max-w-[150px]">{playerName || 'User'}</p>
            <p className="text-gray-500 text-xs">{isAdmin ? 'Admin' : 'Player'}</p>
          </div>
        </div>
      </div>
    </aside>
  )
}

export default Sidebar
