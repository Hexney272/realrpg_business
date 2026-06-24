import React, { useState } from 'react'
import { fetchNui } from '../utils/fetchNui'
import { Plus, Building2, Check, AlertCircle } from 'lucide-react'

function BusinessCreator({ categories, onCreated }) {
  const [form, setForm] = useState({
    name: '',
    label: '',
    category: 'restaurant',
    description: '',
    logo_url: '',
    owner_identifier: '',
    owner_name: '',
    starting_balance: 0,
  })
  const [loading, setLoading] = useState(false)
  const [result, setResult] = useState(null)

  const handleSubmit = async (e) => {
    e.preventDefault()
    setLoading(true)
    setResult(null)

    try {
      const response = await fetchNui('createBusiness', form)
      setResult(response)
      if (response.success) {
        setForm({
          name: '', label: '', category: 'restaurant',
          description: '', logo_url: '', owner_identifier: '',
          owner_name: '', starting_balance: 0,
        })
        if (onCreated) onCreated()
      }
    } catch (e) {
      setResult({ success: false, message: 'An error occurred' })
    }
    setLoading(false)
  }

  const handleChange = (field, value) => {
    setForm(prev => ({ ...prev, [field]: value }))
    // Auto-generate name from label
    if (field === 'label') {
      setForm(prev => ({
        ...prev,
        label: value,
        name: value.toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '')
      }))
    }
  }

  return (
    <div className="space-y-6 animate-fade-in">
      <div>
        <h1 className="text-2xl font-bold text-white flex items-center gap-2">
          <Plus size={24} className="text-green-400" />
          Create Business
        </h1>
        <p className="text-gray-400 text-sm mt-1">Admin only - Create a new business in the system</p>
      </div>

      {result && (
        <div className={`p-4 rounded-lg border flex items-center gap-3 ${
          result.success
            ? 'bg-green-500/10 border-green-500/30 text-green-400'
            : 'bg-red-500/10 border-red-500/30 text-red-400'
        }`}>
          {result.success ? <Check size={20} /> : <AlertCircle size={20} />}
          <span>{result.message}</span>
        </div>
      )}

      <form onSubmit={handleSubmit} className="bg-dark-800 rounded-xl p-6 border border-white/5 space-y-5">
        <div className="grid grid-cols-2 gap-4">
          <div>
            <label className="text-sm text-gray-400 mb-1 block">Business Name *</label>
            <input
              type="text"
              value={form.label}
              onChange={(e) => handleChange('label', e.target.value)}
              placeholder="e.g. Burger Palace"
              required
              className="w-full bg-dark-700 text-white rounded-lg px-4 py-2.5 border border-white/10 focus:outline-none focus:border-primary-500 text-sm"
            />
            <p className="text-gray-600 text-xs mt-1">ID: {form.name || '...'}</p>
          </div>

          <div>
            <label className="text-sm text-gray-400 mb-1 block">Category *</label>
            <select
              value={form.category}
              onChange={(e) => handleChange('category', e.target.value)}
              className="w-full bg-dark-700 text-white rounded-lg px-4 py-2.5 border border-white/10 focus:outline-none focus:border-primary-500 text-sm"
            >
              {(categories || []).map(cat => (
                <option key={cat.id} value={cat.id}>{cat.label}</option>
              ))}
            </select>
          </div>
        </div>

        <div>
          <label className="text-sm text-gray-400 mb-1 block">Description</label>
          <textarea
            value={form.description}
            onChange={(e) => handleChange('description', e.target.value)}
            placeholder="Business description..."
            rows={3}
            className="w-full bg-dark-700 text-white rounded-lg px-4 py-2.5 border border-white/10 focus:outline-none focus:border-primary-500 text-sm resize-none"
          />
        </div>

        <div className="grid grid-cols-2 gap-4">
          <div>
            <label className="text-sm text-gray-400 mb-1 block">Owner Identifier</label>
            <input
              type="text"
              value={form.owner_identifier}
              onChange={(e) => handleChange('owner_identifier', e.target.value)}
              placeholder="Leave empty for yourself"
              className="w-full bg-dark-700 text-white rounded-lg px-4 py-2.5 border border-white/10 focus:outline-none focus:border-primary-500 text-sm"
            />
          </div>
          <div>
            <label className="text-sm text-gray-400 mb-1 block">Owner Name</label>
            <input
              type="text"
              value={form.owner_name}
              onChange={(e) => handleChange('owner_name', e.target.value)}
              placeholder="Leave empty for yourself"
              className="w-full bg-dark-700 text-white rounded-lg px-4 py-2.5 border border-white/10 focus:outline-none focus:border-primary-500 text-sm"
            />
          </div>
        </div>

        <div className="grid grid-cols-2 gap-4">
          <div>
            <label className="text-sm text-gray-400 mb-1 block">Starting Balance</label>
            <input
              type="number"
              value={form.starting_balance}
              onChange={(e) => handleChange('starting_balance', parseInt(e.target.value) || 0)}
              min={0}
              className="w-full bg-dark-700 text-white rounded-lg px-4 py-2.5 border border-white/10 focus:outline-none focus:border-primary-500 text-sm"
            />
          </div>
          <div>
            <label className="text-sm text-gray-400 mb-1 block">Logo URL</label>
            <input
              type="text"
              value={form.logo_url}
              onChange={(e) => handleChange('logo_url', e.target.value)}
              placeholder="https://..."
              className="w-full bg-dark-700 text-white rounded-lg px-4 py-2.5 border border-white/10 focus:outline-none focus:border-primary-500 text-sm"
            />
          </div>
        </div>

        <button
          type="submit"
          disabled={loading || !form.label}
          className="w-full bg-green-600 hover:bg-green-500 disabled:bg-gray-600 disabled:cursor-not-allowed text-white font-medium py-3 rounded-lg transition-colors flex items-center justify-center gap-2"
        >
          {loading ? (
            <span>Creating...</span>
          ) : (
            <>
              <Building2 size={18} />
              <span>Create Business</span>
            </>
          )}
        </button>
      </form>
    </div>
  )
}

export default BusinessCreator
