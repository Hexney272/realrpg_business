import React, { useState } from 'react'
import { fetchNui } from '../utils/fetchNui'
import { Settings as SettingsIcon, Save, Trash2, AlertCircle } from 'lucide-react'

function Settings({ business, onUpdated }) {
  const [form, setForm] = useState({
    label: business?.label || '',
    description: business?.description || '',
    logo_url: business?.logo_url || '',
    is_open: business?.is_open ? true : false,
  })
  const [message, setMessage] = useState(null)
  const [showDelete, setShowDelete] = useState(false)

  const handleSave = async () => {
    const result = await fetchNui('updateBusiness', {
      businessId: business.business_id,
      updates: form,
    })
    setMessage(result)
    if (result.success && onUpdated) onUpdated()
  }

  const handleDelete = async () => {
    const result = await fetchNui('deleteBusiness', {
      businessId: business.business_id,
    })
    setMessage(result)
    if (result.success && onUpdated) onUpdated()
  }

  if (!business) return null

  return (
    <div className="space-y-6 animate-fade-in">
      <div>
        <h1 className="text-2xl font-bold text-white flex items-center gap-2">
          <SettingsIcon size={24} className="text-primary-400" />
          Business Settings
        </h1>
        <p className="text-gray-400 text-sm mt-1">Update business information</p>
      </div>

      {message && (
        <div className={`p-3 rounded-lg text-sm ${message.success ? 'bg-green-500/10 text-green-400' : 'bg-red-500/10 text-red-400'}`}>
          {message.message}
        </div>
      )}

      <div className="bg-dark-800 rounded-xl p-6 border border-white/5 space-y-5">
        <div>
          <label className="text-sm text-gray-400 mb-1 block">Business Name</label>
          <input
            value={form.label}
            onChange={(e) => setForm(p => ({ ...p, label: e.target.value }))}
            className="w-full bg-dark-700 text-white rounded-lg px-4 py-2.5 border border-white/10 focus:outline-none focus:border-primary-500 text-sm"
          />
        </div>

        <div>
          <label className="text-sm text-gray-400 mb-1 block">Description</label>
          <textarea
            value={form.description}
            onChange={(e) => setForm(p => ({ ...p, description: e.target.value }))}
            rows={3}
            className="w-full bg-dark-700 text-white rounded-lg px-4 py-2.5 border border-white/10 focus:outline-none focus:border-primary-500 text-sm resize-none"
          />
        </div>

        <div>
          <label className="text-sm text-gray-400 mb-1 block">Logo URL</label>
          <input
            value={form.logo_url}
            onChange={(e) => setForm(p => ({ ...p, logo_url: e.target.value }))}
            placeholder="https://..."
            className="w-full bg-dark-700 text-white rounded-lg px-4 py-2.5 border border-white/10 focus:outline-none focus:border-primary-500 text-sm"
          />
        </div>

        <div className="flex items-center gap-3">
          <label className="text-sm text-gray-400">Business Status:</label>
          <button
            onClick={() => setForm(p => ({ ...p, is_open: !p.is_open }))}
            className={`px-4 py-1.5 rounded-lg text-sm font-medium transition-colors ${
              form.is_open
                ? 'bg-green-600/20 text-green-400 border border-green-500/30'
                : 'bg-red-600/20 text-red-400 border border-red-500/30'
            }`}
          >
            {form.is_open ? 'Open' : 'Closed'}
          </button>
        </div>

        <button
          onClick={handleSave}
          className="bg-primary-600 hover:bg-primary-500 text-white px-6 py-2.5 rounded-lg text-sm font-medium flex items-center gap-2"
        >
          <Save size={16} />
          Save Changes
        </button>
      </div>

      {/* Danger Zone */}
      <div className="bg-dark-800 rounded-xl p-6 border border-red-500/20">
        <h3 className="text-red-400 font-semibold flex items-center gap-2 mb-2">
          <AlertCircle size={16} />
          Danger Zone
        </h3>
        <p className="text-gray-400 text-sm mb-4">Deleting a business is permanent and cannot be undone.</p>
        {!showDelete ? (
          <button
            onClick={() => setShowDelete(true)}
            className="bg-red-600/20 hover:bg-red-600/30 text-red-400 border border-red-500/30 px-4 py-2 rounded-lg text-sm font-medium flex items-center gap-2"
          >
            <Trash2 size={16} />
            Delete Business
          </button>
        ) : (
          <div className="flex items-center gap-3">
            <button
              onClick={handleDelete}
              className="bg-red-600 hover:bg-red-500 text-white px-4 py-2 rounded-lg text-sm font-medium"
            >
              Confirm Delete
            </button>
            <button
              onClick={() => setShowDelete(false)}
              className="text-gray-400 hover:text-white text-sm"
            >
              Cancel
            </button>
          </div>
        )}
      </div>
    </div>
  )
}

export default Settings
