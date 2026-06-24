import React, { useState, useEffect, useCallback } from 'react'
import { fetchNui } from './utils/fetchNui'
import Sidebar from './components/Sidebar'
import Dashboard from './pages/Dashboard'
import BusinessCreator from './pages/BusinessCreator'
import Employees from './pages/Employees'
import Ranks from './pages/Ranks'
import Finances from './pages/Finances'
import Logs from './pages/Logs'
import Settings from './pages/Settings'
import Items from './pages/Items'
import Recipes from './pages/Recipes'
import Menu from './pages/Menu'
import Placeables from './pages/Placeables'
import Orders from './pages/Orders'
import Hiring from './pages/Hiring'

function App() {
  const [visible, setVisible] = useState(false)
  const [currentPage, setCurrentPage] = useState('dashboard')
  const [appData, setAppData] = useState({
    isAdmin: false,
    businesses: { owned: [], employed: [] },
    categories: [],
    playerName: '',
  })
  const [activeBusiness, setActiveBusiness] = useState(null)

  // Listen for NUI messages
  useEffect(() => {
    const handleMessage = (event) => {
      const { action, data, page } = event.data

      if (action === 'open') {
        setVisible(true)
        setAppData(data)
        // Auto-select first business if available
        const allBiz = [...(data.businesses?.owned || []), ...(data.businesses?.employed || [])]
        if (allBiz.length > 0 && !activeBusiness) {
          setActiveBusiness(allBiz[0])
        }
      } else if (action === 'close') {
        setVisible(false)
      } else if (action === 'navigate') {
        setCurrentPage(page)
      }
    }

    window.addEventListener('message', handleMessage)
    return () => window.removeEventListener('message', handleMessage)
  }, [activeBusiness])

  // Handle ESC key
  useEffect(() => {
    const handleKeyDown = (e) => {
      if (e.key === 'Escape' && visible) {
        handleClose()
      }
    }
    window.addEventListener('keydown', handleKeyDown)
    return () => window.removeEventListener('keydown', handleKeyDown)
  }, [visible])

  const handleClose = useCallback(() => {
    setVisible(false)
    fetchNui('close')
  }, [])

  const refreshBusinesses = useCallback(async () => {
    const businesses = await fetchNui('getMyBusinesses')
    setAppData(prev => ({ ...prev, businesses }))
  }, [])

  if (!visible) return null

  const renderPage = () => {
    switch (currentPage) {
      case 'dashboard':
        return <Dashboard business={activeBusiness} />
      case 'creator':
        return (
          <BusinessCreator
            categories={appData.categories}
            onCreated={refreshBusinesses}
          />
        )
      case 'employees':
        return <Employees business={activeBusiness} />
      case 'ranks':
        return <Ranks business={activeBusiness} />
      case 'finances':
        return <Finances business={activeBusiness} />
      case 'items':
        return <Items business={activeBusiness} />
      case 'recipes':
        return <Recipes business={activeBusiness} />
      case 'menu':
        return <Menu business={activeBusiness} />
      case 'placeables':
        return <Placeables business={activeBusiness} />
      case 'orders':
        return <Orders business={activeBusiness} />
      case 'hiring':
        return <Hiring business={activeBusiness} />
      case 'logs':
        return <Logs business={activeBusiness} />
      case 'settings':
        return (
          <Settings
            business={activeBusiness}
            onUpdated={refreshBusinesses}
          />
        )
      default:
        return <Dashboard business={activeBusiness} />
    }
  }

  return (
    <div className="fixed inset-0 flex items-center justify-center bg-black/60 animate-fade-in">
      <div className="w-[1100px] h-[680px] bg-dark-900 rounded-2xl shadow-2xl border border-white/5 flex overflow-hidden animate-slide-up">
        <Sidebar
          currentPage={currentPage}
          setCurrentPage={setCurrentPage}
          businesses={appData.businesses}
          activeBusiness={activeBusiness}
          setActiveBusiness={setActiveBusiness}
          isAdmin={appData.isAdmin}
          playerName={appData.playerName}
          onClose={handleClose}
        />
        <main className="flex-1 p-6 overflow-y-auto">
          {renderPage()}
        </main>
      </div>
    </div>
  )
}

export default App
