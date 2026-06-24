import React, { useState, useEffect } from 'react'
import { fetchNui } from '../utils/fetchNui'
import {
  DollarSign, ArrowUpCircle, ArrowDownCircle, CreditCard, TrendingUp
} from 'lucide-react'

function Finances({ business }) {
  const [summary, setSummary] = useState(null)
  const [transactions, setTransactions] = useState([])
  const [depositAmount, setDepositAmount] = useState('')
  const [withdrawAmount, setWithdrawAmount] = useState('')
  const [loading, setLoading] = useState(false)
  const [message, setMessage] = useState(null)

  useEffect(() => {
    if (!business) return
    loadData()
  }, [business])

  const loadData = async () => {
    setLoading(true)
    const [sum, txns] = await Promise.all([
      fetchNui('getFinanceSummary', { businessId: business.business_id }),
      fetchNui('getTransactions', { businessId: business.business_id, limit: 30 }),
    ])
    setSummary(sum)
    setTransactions(txns || [])
    setLoading(false)
  }

  const handleDeposit = async () => {
    if (!depositAmount || parseInt(depositAmount) <= 0) return
    const result = await fetchNui('deposit', {
      businessId: business.business_id,
      amount: parseInt(depositAmount),
    })
    setMessage(result)
    setDepositAmount('')
    loadData()
  }

  const handleWithdraw = async () => {
    if (!withdrawAmount || parseInt(withdrawAmount) <= 0) return
    const result = await fetchNui('withdraw', {
      businessId: business.business_id,
      amount: parseInt(withdrawAmount),
    })
    setMessage(result)
    setWithdrawAmount('')
    loadData()
  }

  const handlePayroll = async () => {
    const result = await fetchNui('runPayroll', {
      businessId: business.business_id,
    })
    setMessage(result)
    loadData()
  }

  const formatMoney = (amount) => `$${(amount || 0).toLocaleString()}`

  const getTypeColor = (type) => {
    switch (type) {
      case 'income': case 'deposit': return 'text-green-400'
      case 'expense': case 'payroll': case 'withdrawal': case 'tax': return 'text-red-400'
      default: return 'text-gray-400'
    }
  }

  const getTypeIcon = (type) => {
    switch (type) {
      case 'income': case 'deposit': return ArrowUpCircle
      case 'expense': case 'payroll': case 'withdrawal': case 'tax': return ArrowDownCircle
      default: return DollarSign
    }
  }

  if (!business) return null

  return (
    <div className="space-y-6 animate-fade-in">
      <div>
        <h1 className="text-2xl font-bold text-white flex items-center gap-2">
          <DollarSign size={24} className="text-green-400" />
          Finances
        </h1>
        <p className="text-gray-400 text-sm mt-1">Manage business finances and payroll</p>
      </div>

      {/* Message */}
      {message && (
        <div className={`p-3 rounded-lg text-sm ${message.success ? 'bg-green-500/10 text-green-400' : 'bg-red-500/10 text-red-400'}`}>
          {message.message}
        </div>
      )}

      {/* Balance Card */}
      <div className="bg-gradient-to-r from-primary-900/50 to-purple-900/50 rounded-xl p-6 border border-primary-500/20">
        <p className="text-gray-300 text-sm">Current Balance</p>
        <p className="text-white text-3xl font-bold mt-1">{formatMoney(summary?.balance)}</p>
        <div className="flex gap-6 mt-3">
          <span className="text-green-400 text-sm">+{formatMoney(summary?.today_income)} today</span>
          <span className="text-blue-400 text-sm">+{formatMoney(summary?.week_income)} this week</span>
        </div>
      </div>

      {/* Actions */}
      <div className="grid grid-cols-3 gap-4">
        <div className="bg-dark-800 rounded-xl p-4 border border-white/5">
          <h3 className="text-white font-medium text-sm mb-3">Deposit</h3>
          <div className="flex gap-2">
            <input
              type="number"
              value={depositAmount}
              onChange={(e) => setDepositAmount(e.target.value)}
              placeholder="Amount"
              min={0}
              className="flex-1 bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
            />
            <button
              onClick={handleDeposit}
              className="bg-green-600 hover:bg-green-500 text-white px-3 py-2 rounded text-sm"
            >
              <ArrowUpCircle size={16} />
            </button>
          </div>
        </div>

        <div className="bg-dark-800 rounded-xl p-4 border border-white/5">
          <h3 className="text-white font-medium text-sm mb-3">Withdraw</h3>
          <div className="flex gap-2">
            <input
              type="number"
              value={withdrawAmount}
              onChange={(e) => setWithdrawAmount(e.target.value)}
              placeholder="Amount"
              min={0}
              className="flex-1 bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
            />
            <button
              onClick={handleWithdraw}
              className="bg-red-600 hover:bg-red-500 text-white px-3 py-2 rounded text-sm"
            >
              <ArrowDownCircle size={16} />
            </button>
          </div>
        </div>

        <div className="bg-dark-800 rounded-xl p-4 border border-white/5">
          <h3 className="text-white font-medium text-sm mb-3">Payroll</h3>
          <button
            onClick={handlePayroll}
            className="w-full bg-purple-600 hover:bg-purple-500 text-white py-2 rounded text-sm font-medium flex items-center justify-center gap-2"
          >
            <CreditCard size={16} />
            Run Payroll
          </button>
        </div>
      </div>

      {/* Transaction History */}
      <div className="bg-dark-800 rounded-xl p-5 border border-white/5">
        <h3 className="text-white font-semibold mb-4 flex items-center gap-2">
          <TrendingUp size={16} className="text-primary-400" />
          Transaction History
        </h3>
        <div className="space-y-2 max-h-[250px] overflow-y-auto">
          {transactions.map((tx, i) => {
            const Icon = getTypeIcon(tx.type)
            return (
              <div key={i} className="flex items-center justify-between py-2 border-b border-white/5 last:border-0">
                <div className="flex items-center gap-3">
                  <Icon size={16} className={getTypeColor(tx.type)} />
                  <div>
                    <p className="text-white text-sm">{tx.description || tx.type}</p>
                    <p className="text-gray-500 text-xs">{tx.performed_by} • {tx.created_at}</p>
                  </div>
                </div>
                <span className={`font-medium text-sm ${getTypeColor(tx.type)}`}>
                  {tx.type === 'income' || tx.type === 'deposit' ? '+' : '-'}{formatMoney(tx.amount)}
                </span>
              </div>
            )
          })}
          {transactions.length === 0 && (
            <p className="text-gray-500 text-center py-4 text-sm">No transactions yet</p>
          )}
        </div>
      </div>
    </div>
  )
}

export default Finances
