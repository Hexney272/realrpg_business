import React, { useState, useEffect } from 'react'
import { fetchNui } from '../utils/fetchNui'
import { Truck, Plus, X, Package, Clock, Check, Ban, ShoppingCart, MapPin, History } from 'lucide-react'

function Orders({ business }) {
  const [tab, setTab] = useState('orders')
  const [orders, setOrders] = useState([])
  const [catalog, setCatalog] = useState([])
  const [routes, setRoutes] = useState([])
  const [history, setHistory] = useState([])
  const [showOrder, setShowOrder] = useState(false)
  const [cart, setCart] = useState([])
  const [statusFilter, setStatusFilter] = useState('all')
  const [loading, setLoading] = useState(false)

  useEffect(() => {
    if (!business) return
    loadData()
  }, [business, tab])

  const loadData = async () => {
    setLoading(true)
    if (tab === 'orders') {
      const [o, c] = await Promise.all([
        fetchNui('getOrders', { businessId: business.business_id, status: statusFilter }),
        fetchNui('getOrderCatalog', { businessId: business.business_id }),
      ])
      setOrders(o || [])
      setCatalog(c || [])
    } else if (tab === 'deliveries') {
      const [r, h] = await Promise.all([
        fetchNui('getDeliveryRoutes', { businessId: business.business_id }),
        fetchNui('getDeliveryHistory', { businessId: business.business_id }),
      ])
      setRoutes(r || [])
      setHistory(h || [])
    }
    setLoading(false)
  }

  const handlePlaceOrder = async () => {
    if (cart.length === 0) return
    const result = await fetchNui('placeOrder', {
      businessId: business.business_id,
      order: { items: cart, order_type: 'supply' }
    })
    if (result.success) {
      setCart([])
      setShowOrder(false)
      loadData()
    }
  }

  const handleCancel = async (orderId) => {
    const result = await fetchNui('cancelOrder', { businessId: business.business_id, orderId })
    if (result.success) loadData()
  }

  const handleStartDelivery = async (routeId) => {
    await fetchNui('startDelivery', { businessId: business.business_id, routeId })
  }

  const addToCart = (catalogItem) => {
    const existing = cart.find(c => c.catalog_id === catalogItem.id)
    if (existing) {
      setCart(cart.map(c => c.catalog_id === catalogItem.id
        ? { ...c, quantity: Math.min(c.quantity + 10, catalogItem.max_order) }
        : c
      ))
    } else {
      setCart([...cart, { catalog_id: catalogItem.id, item_name: catalogItem.item_name, quantity: catalogItem.min_order }])
    }
  }

  const cartTotal = cart.reduce((sum, item) => {
    const catItem = catalog.find(c => c.id === item.catalog_id)
    return sum + (catItem ? catItem.cost_per_unit * item.quantity : 0)
  }, 0)

  const getStatusBadge = (status) => {
    const styles = {
      pending: 'bg-yellow-500/20 text-yellow-400',
      processing: 'bg-blue-500/20 text-blue-400',
      delivered: 'bg-green-500/20 text-green-400',
      cancelled: 'bg-red-500/20 text-red-400',
    }
    return styles[status] || 'bg-gray-500/20 text-gray-400'
  }

  if (!business) return null

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white flex items-center gap-2">
            <Truck size={24} className="text-amber-400" />
            Orders & Deliveries
          </h1>
          <p className="text-gray-400 text-sm mt-1">Manage orders and delivery missions</p>
        </div>
        {tab === 'orders' && (
          <button onClick={() => setShowOrder(!showOrder)} className="bg-amber-600 hover:bg-amber-500 text-white px-4 py-2 rounded-lg text-sm font-medium flex items-center gap-2">
            <ShoppingCart size={16} />
            New Order
          </button>
        )}
      </div>

      {/* Tabs */}
      <div className="flex gap-1 bg-dark-800 rounded-lg p-1 w-fit">
        {[
          { id: 'orders', label: 'Orders', icon: Package },
          { id: 'deliveries', label: 'Delivery Missions', icon: MapPin },
        ].map(t => (
          <button key={t.id} onClick={() => setTab(t.id)} className={`px-4 py-2 rounded-md text-sm font-medium flex items-center gap-2 ${tab === t.id ? 'bg-amber-600 text-white' : 'text-gray-400 hover:text-white'}`}>
            <t.icon size={14} />
            {t.label}
          </button>
        ))}
      </div>

      {tab === 'orders' && (
        <>
          {/* New Order Form */}
          {showOrder && (
            <div className="bg-dark-800 rounded-xl p-5 border border-amber-500/20 space-y-4">
              <div className="flex items-center justify-between">
                <h3 className="text-white font-semibold">Place Order from Catalog</h3>
                <button onClick={() => setShowOrder(false)} className="text-gray-400 hover:text-white"><X size={18} /></button>
              </div>

              <div className="grid grid-cols-2 gap-2 max-h-[200px] overflow-y-auto">
                {catalog.map(item => (
                  <button key={item.id} onClick={() => addToCart(item)} className="bg-dark-700 hover:bg-dark-900 border border-white/5 hover:border-amber-500/30 rounded-lg p-3 text-left transition-all">
                    <p className="text-white text-sm font-medium">{item.label}</p>
                    <p className="text-gray-400 text-xs">${item.cost_per_unit}/unit | Min: {item.min_order} | Delivery: {item.delivery_time}min</p>
                  </button>
                ))}
                {catalog.length === 0 && <p className="text-gray-500 text-sm col-span-2">No items in catalog. Add items via settings.</p>}
              </div>

              {cart.length > 0 && (
                <div className="bg-dark-900 rounded-lg p-3 space-y-2">
                  <h4 className="text-white text-sm font-medium">Cart ({cart.length} items)</h4>
                  {cart.map((item, i) => {
                    const catItem = catalog.find(c => c.id === item.catalog_id)
                    return (
                      <div key={i} className="flex items-center justify-between text-sm">
                        <span className="text-gray-300">{catItem?.label || item.item_name}</span>
                        <div className="flex items-center gap-2">
                          <input type="number" value={item.quantity} min={catItem?.min_order || 1} max={catItem?.max_order || 100}
                            onChange={(e) => setCart(cart.map((c, ci) => ci === i ? { ...c, quantity: parseInt(e.target.value) || 1 } : c))}
                            className="w-16 bg-dark-700 text-white rounded px-2 py-1 border border-white/10 text-xs" />
                          <span className="text-amber-400 text-xs w-16 text-right">${(catItem?.cost_per_unit || 0) * item.quantity}</span>
                          <button onClick={() => setCart(cart.filter((_, ci) => ci !== i))} className="text-red-400 hover:text-red-300"><X size={12} /></button>
                        </div>
                      </div>
                    )
                  })}
                  <div className="flex justify-between pt-2 border-t border-white/10">
                    <span className="text-white font-medium">Total:</span>
                    <span className="text-amber-400 font-bold">${cartTotal.toLocaleString()}</span>
                  </div>
                  <button onClick={handlePlaceOrder} className="w-full bg-amber-600 hover:bg-amber-500 text-white py-2 rounded-lg text-sm font-medium mt-2">
                    Place Order (${cartTotal})
                  </button>
                </div>
              )}
            </div>
          )}

          {/* Orders List */}
          <div className="space-y-2">
            {orders.map(order => (
              <div key={order.id} className="bg-dark-800 rounded-xl p-4 border border-white/5">
                <div className="flex items-center justify-between">
                  <div>
                    <div className="flex items-center gap-2">
                      <span className="text-white font-medium">Order #{order.id}</span>
                      <span className={`text-[10px] px-1.5 py-0.5 rounded ${getStatusBadge(order.status)}`}>{order.status}</span>
                    </div>
                    <p className="text-gray-400 text-xs mt-1">{(order.items || []).length} items | ${order.total_cost} | by {order.ordered_by}</p>
                  </div>
                  {order.status === 'pending' && (
                    <button onClick={() => handleCancel(order.id)} className="text-red-400 hover:text-red-300 p-1.5 rounded hover:bg-red-500/10" title="Cancel"><Ban size={14} /></button>
                  )}
                </div>
              </div>
            ))}
            {orders.length === 0 && <p className="text-center py-8 text-gray-500 text-sm">No orders</p>}
          </div>
        </>
      )}

      {tab === 'deliveries' && (
        <div className="space-y-4">
          <h3 className="text-white font-semibold">Available Routes</h3>
          <div className="space-y-2">
            {routes.map(route => (
              <div key={route.id} className="bg-dark-800 rounded-xl p-4 border border-white/5 flex items-center justify-between">
                <div>
                  <p className="text-white font-medium">{route.label}</p>
                  <p className="text-gray-400 text-xs mt-1">
                    {(route.waypoints || []).length} stops | Reward: ${route.reward_min}-${route.reward_max} | Rank {route.required_rank}+
                  </p>
                </div>
                <button onClick={() => handleStartDelivery(route.id)} className="bg-green-600 hover:bg-green-500 text-white px-3 py-1.5 rounded-lg text-xs font-medium flex items-center gap-1">
                  <Truck size={13} /> Start
                </button>
              </div>
            ))}
            {routes.length === 0 && <p className="text-center py-6 text-gray-500 text-sm">No delivery routes configured</p>}
          </div>

          {history.length > 0 && (
            <>
              <h3 className="text-white font-semibold flex items-center gap-2 mt-6"><History size={16} className="text-amber-400" /> Recent Deliveries</h3>
              <div className="space-y-1">
                {history.slice(0, 10).map((h, i) => (
                  <div key={i} className="flex items-center justify-between py-2 text-sm border-b border-white/5">
                    <div>
                      <span className="text-white">{h.route_label}</span>
                      <span className="text-gray-500 text-xs ml-2">by {h.employee_name}</span>
                    </div>
                    <div className="flex items-center gap-3 text-xs">
                      <span className="text-gray-400">{h.completed_stops}/{h.total_stops} stops</span>
                      <span className="text-green-400">${h.reward}</span>
                    </div>
                  </div>
                ))}
              </div>
            </>
          )}
        </div>
      )}
    </div>
  )
}

export default Orders
