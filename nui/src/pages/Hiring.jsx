import React, { useState, useEffect } from 'react'
import { fetchNui } from '../utils/fetchNui'
import { ClipboardList, Plus, Trash2, Check, X, Eye, Mail, UserCheck, UserX, ToggleLeft, ToggleRight } from 'lucide-react'

function Hiring({ business }) {
  const [tab, setTab] = useState('applications')
  const [apps, setApps] = useState([])
  const [questions, setQuestions] = useState([])
  const [settings, setSettings] = useState(null)
  const [ranks, setRanks] = useState([])
  const [statusFilter, setStatusFilter] = useState('pending')
  const [selectedApp, setSelectedApp] = useState(null)

  useEffect(() => { if (business) loadData() }, [business, tab, statusFilter])

  const loadData = async () => {
    const [s, q, r] = await Promise.all([
      fetchNui('getHiringSettings', { businessId: business.business_id }),
      fetchNui('getApplicationQuestions', { businessId: business.business_id }),
      fetchNui('getRanks', { businessId: business.business_id }),
    ])
    setSettings(s)
    setQuestions(q || [])
    setRanks(r || [])
    if (tab === 'applications') {
      const a = await fetchNui('getApplications', { businessId: business.business_id, status: statusFilter })
      setApps(a || [])
    }
  }

  const toggleHiring = async () => {
    await fetchNui('updateHiringSettings', { businessId: business.business_id, settings: { is_hiring: !settings?.is_hiring } })
    loadData()
  }

  const addQuestion = async () => {
    const q = prompt('Enter question text:')
    if (!q) return
    await fetchNui('addApplicationQuestion', { businessId: business.business_id, question: { question: q, type: 'text', required: true } })
    loadData()
  }

  const deleteQuestion = async (id) => {
    await fetchNui('deleteApplicationQuestion', { businessId: business.business_id, questionId: id })
    loadData()
  }

  const reviewApp = async (appId, decision, rankId) => {
    await fetchNui('reviewApplication', { businessId: business.business_id, applicationId: appId, decision, notes: '', rankId })
    setSelectedApp(null)
    loadData()
  }

  if (!business) return null

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white flex items-center gap-2">
            <ClipboardList size={24} className="text-indigo-400" />
            Hiring
          </h1>
          <p className="text-gray-400 text-sm mt-1">Manage applications and hiring</p>
        </div>
        <button onClick={toggleHiring} className={`flex items-center gap-2 px-4 py-2 rounded-lg text-sm font-medium border ${settings?.is_hiring ? 'bg-green-600/20 text-green-400 border-green-500/30' : 'bg-red-600/20 text-red-400 border-red-500/30'}`}>
          {settings?.is_hiring ? <ToggleRight size={16} /> : <ToggleLeft size={16} />}
          {settings?.is_hiring ? 'Hiring: ON' : 'Hiring: OFF'}
        </button>
      </div>

      {/* Tabs */}
      <div className="flex gap-1 bg-dark-800 rounded-lg p-1 w-fit">
        {['applications', 'questions'].map(t => (
          <button key={t} onClick={() => setTab(t)} className={`px-4 py-2 rounded-md text-sm font-medium capitalize ${tab === t ? 'bg-indigo-600 text-white' : 'text-gray-400 hover:text-white'}`}>
            {t}
          </button>
        ))}
      </div>

      {tab === 'applications' && (
        <>
          <div className="flex gap-2">
            {['pending', 'accepted', 'rejected', 'all'].map(s => (
              <button key={s} onClick={() => setStatusFilter(s)} className={`px-3 py-1.5 rounded-lg text-xs font-medium capitalize ${statusFilter === s ? 'bg-indigo-600 text-white' : 'bg-dark-800 text-gray-400'}`}>{s}</button>
            ))}
          </div>

          {selectedApp ? (
            <ApplicationDetail app={selectedApp} questions={questions} ranks={ranks} onReview={reviewApp} onBack={() => setSelectedApp(null)} />
          ) : (
            <div className="space-y-2">
              {apps.map(app => (
                <div key={app.id} className="bg-dark-800 rounded-xl p-4 border border-white/5 flex items-center justify-between">
                  <div>
                    <div className="flex items-center gap-2">
                      <span className="text-white font-medium">{app.applicant_name}</span>
                      <span className={`text-[10px] px-1.5 py-0.5 rounded ${app.status === 'pending' ? 'bg-yellow-500/20 text-yellow-400' : app.status === 'accepted' ? 'bg-green-500/20 text-green-400' : 'bg-red-500/20 text-red-400'}`}>{app.status}</span>
                    </div>
                    <p className="text-gray-500 text-xs mt-1">Applied: {app.submitted_at}</p>
                  </div>
                  <div className="flex gap-2">
                    <button onClick={() => setSelectedApp(app)} className="text-indigo-400 hover:text-indigo-300 p-1.5 rounded hover:bg-indigo-500/10"><Eye size={14} /></button>
                    {app.status === 'pending' && (
                      <>
                        <button onClick={() => reviewApp(app.id, 'accepted', ranks.find(r => r.grade === 1)?.id)} className="text-green-400 hover:text-green-300 p-1.5 rounded hover:bg-green-500/10"><UserCheck size={14} /></button>
                        <button onClick={() => reviewApp(app.id, 'rejected')} className="text-red-400 hover:text-red-300 p-1.5 rounded hover:bg-red-500/10"><UserX size={14} /></button>
                      </>
                    )}
                  </div>
                </div>
              ))}
              {apps.length === 0 && <p className="text-center py-8 text-gray-500 text-sm">No applications</p>}
            </div>
          )}
        </>
      )}

      {tab === 'questions' && (
        <div className="space-y-4">
          <button onClick={addQuestion} className="bg-indigo-600 hover:bg-indigo-500 text-white px-4 py-2 rounded-lg text-sm font-medium flex items-center gap-2">
            <Plus size={16} /> Add Question
          </button>
          <div className="space-y-2">
            {questions.map((q, i) => (
              <div key={q.id} className="bg-dark-800 rounded-lg p-3 border border-white/5 flex items-center justify-between">
                <div>
                  <p className="text-white text-sm">{q.question}</p>
                  <p className="text-gray-500 text-xs mt-0.5">Type: {q.type} | {q.required ? 'Required' : 'Optional'}</p>
                </div>
                <button onClick={() => deleteQuestion(q.id)} className="text-red-400 hover:text-red-300 p-1.5"><Trash2 size={14} /></button>
              </div>
            ))}
            {questions.length === 0 && <p className="text-gray-500 text-sm">No questions configured. Add some!</p>}
          </div>
        </div>
      )}
    </div>
  )
}

function ApplicationDetail({ app, questions, ranks, onReview, onBack }) {
  const [selectedRank, setSelectedRank] = useState(ranks.find(r => r.grade === 1)?.id)

  return (
    <div className="bg-dark-800 rounded-xl p-6 border border-indigo-500/20 space-y-4">
      <div className="flex items-center justify-between">
        <h3 className="text-white font-semibold">Application: {app.applicant_name}</h3>
        <button onClick={onBack} className="text-gray-400 hover:text-white"><X size={18} /></button>
      </div>

      <div className="grid grid-cols-2 gap-3 text-sm">
        <div><span className="text-gray-400">Status:</span> <span className="text-white ml-2 capitalize">{app.status}</span></div>
        <div><span className="text-gray-400">Applied:</span> <span className="text-white ml-2">{app.submitted_at}</span></div>
      </div>

      {/* Answers */}
      <div className="space-y-3">
        <h4 className="text-gray-400 text-xs uppercase tracking-wider">Answers</h4>
        {questions.map(q => (
          <div key={q.id} className="bg-dark-900 rounded-lg p-3">
            <p className="text-gray-400 text-xs mb-1">{q.question}</p>
            <p className="text-white text-sm">{app.answers?.[String(q.id)] || <em className="text-gray-600">No answer</em>}</p>
          </div>
        ))}
        {questions.length === 0 && Object.entries(app.answers || {}).map(([key, val]) => (
          <div key={key} className="bg-dark-900 rounded-lg p-3">
            <p className="text-gray-400 text-xs mb-1">Q{key}</p>
            <p className="text-white text-sm">{val}</p>
          </div>
        ))}
      </div>

      {/* Actions */}
      {app.status === 'pending' && (
        <div className="flex items-center gap-3 pt-3 border-t border-white/5">
          <select value={selectedRank || ''} onChange={(e) => setSelectedRank(parseInt(e.target.value))} className="bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm">
            {ranks.filter(r => r.grade < 4).map(r => <option key={r.id} value={r.id}>{r.name}</option>)}
          </select>
          <button onClick={() => onReview(app.id, 'accepted', selectedRank)} className="bg-green-600 hover:bg-green-500 text-white px-4 py-2 rounded-lg text-sm font-medium flex items-center gap-1"><Check size={14} /> Accept</button>
          <button onClick={() => onReview(app.id, 'rejected')} className="bg-red-600 hover:bg-red-500 text-white px-4 py-2 rounded-lg text-sm font-medium flex items-center gap-1"><X size={14} /> Reject</button>
        </div>
      )}
    </div>
  )
}

export default Hiring
