import React, { useState, useEffect } from 'react'
import { fetchNui } from '../utils/fetchNui'
import { FlaskConical, Plus, Trash2, Edit2, Save, X, Clock, Shield, Layers } from 'lucide-react'

function Recipes({ business }) {
  const [recipes, setRecipes] = useState([])
  const [items, setItems] = useState([])
  const [showCreate, setShowCreate] = useState(false)
  const [editingRecipe, setEditingRecipe] = useState(null)
  const [filterCategory, setFilterCategory] = useState('all')
  const [loading, setLoading] = useState(false)

  useEffect(() => {
    if (!business) return
    loadData()
  }, [business])

  const loadData = async () => {
    setLoading(true)
    const [recipeData, itemData] = await Promise.all([
      fetchNui('getRecipes', { businessId: business.business_id }),
      fetchNui('getItems', { businessId: business.business_id }),
    ])
    setRecipes(recipeData || [])
    setItems(itemData || [])
    setLoading(false)
  }

  const handleDelete = async (recipeId) => {
    const result = await fetchNui('deleteRecipe', { businessId: business.business_id, recipeId })
    if (result.success) loadData()
  }

  const categories = [...new Set(recipes.map(r => r.category || 'general'))]

  const filtered = filterCategory === 'all'
    ? recipes
    : recipes.filter(r => (r.category || 'general') === filterCategory)

  if (!business) return null

  return (
    <div className="space-y-6 animate-fade-in">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white flex items-center gap-2">
            <FlaskConical size={24} className="text-purple-400" />
            Recipes & Crafting
          </h1>
          <p className="text-gray-400 text-sm mt-1">{recipes.length} recipes configured</p>
        </div>
        <button
          onClick={() => { setShowCreate(true); setEditingRecipe(null) }}
          className="bg-purple-600 hover:bg-purple-500 text-white px-4 py-2 rounded-lg text-sm font-medium flex items-center gap-2"
        >
          <Plus size={16} />
          New Recipe
        </button>
      </div>

      {/* Category Filter */}
      {categories.length > 1 && (
        <div className="flex gap-2">
          <button
            onClick={() => setFilterCategory('all')}
            className={`px-3 py-1.5 rounded-lg text-xs font-medium ${
              filterCategory === 'all' ? 'bg-purple-600 text-white' : 'bg-dark-800 text-gray-400 hover:text-white'
            }`}
          >
            All
          </button>
          {categories.map(cat => (
            <button
              key={cat}
              onClick={() => setFilterCategory(cat)}
              className={`px-3 py-1.5 rounded-lg text-xs font-medium capitalize ${
                filterCategory === cat ? 'bg-purple-600 text-white' : 'bg-dark-800 text-gray-400 hover:text-white'
              }`}
            >
              {cat}
            </button>
          ))}
        </div>
      )}

      {/* Create/Edit Form */}
      {(showCreate || editingRecipe) && (
        <RecipeForm
          business={business}
          recipe={editingRecipe}
          items={items}
          onSaved={() => { setShowCreate(false); setEditingRecipe(null); loadData() }}
          onCancel={() => { setShowCreate(false); setEditingRecipe(null) }}
        />
      )}

      {/* Recipe List */}
      <div className="space-y-3">
        {filtered.map((recipe) => (
          <RecipeCard
            key={recipe.id}
            recipe={recipe}
            onEdit={() => { setEditingRecipe(recipe); setShowCreate(false) }}
            onDelete={() => handleDelete(recipe.id)}
          />
        ))}
        {filtered.length === 0 && !showCreate && (
          <div className="text-center py-12 text-gray-500">
            <FlaskConical size={48} className="mx-auto mb-3 opacity-50" />
            <p>No recipes yet. Create your first recipe!</p>
          </div>
        )}
      </div>
    </div>
  )
}

function RecipeCard({ recipe, onEdit, onDelete }) {
  return (
    <div className="bg-dark-800 rounded-xl p-4 border border-white/5">
      <div className="flex items-center justify-between">
        <div className="flex-1">
          <div className="flex items-center gap-3">
            <span className="text-white font-medium">{recipe.name}</span>
            <span className="text-[10px] bg-purple-500/20 text-purple-400 px-1.5 py-0.5 rounded capitalize">
              {recipe.category || 'general'}
            </span>
            {recipe.is_active === 0 && (
              <span className="text-[10px] bg-red-500/20 text-red-400 px-1.5 py-0.5 rounded">Disabled</span>
            )}
          </div>

          <div className="flex items-center gap-4 mt-2 text-xs text-gray-400">
            <span className="flex items-center gap-1">
              <Layers size={12} />
              Result: <span className="text-white">{recipe.result_item} x{recipe.result_count}</span>
            </span>
            <span className="flex items-center gap-1">
              <Clock size={12} />
              {recipe.craft_time}s
            </span>
            <span className="flex items-center gap-1">
              <Shield size={12} />
              Rank {recipe.required_rank}+
            </span>
          </div>

          {/* Ingredients */}
          <div className="flex gap-1.5 mt-2 flex-wrap">
            {(recipe.ingredients || []).map((ing, i) => (
              <span key={i} className="text-[10px] bg-dark-700 text-gray-300 px-2 py-0.5 rounded border border-white/5">
                {ing.item_name} x{ing.count}
              </span>
            ))}
          </div>
        </div>

        <div className="flex items-center gap-2 ml-4">
          <button onClick={onEdit} className="text-gray-400 hover:text-white p-1.5 rounded hover:bg-white/5">
            <Edit2 size={14} />
          </button>
          <button onClick={onDelete} className="text-red-400 hover:text-red-300 p-1.5 rounded hover:bg-red-500/10">
            <Trash2 size={14} />
          </button>
        </div>
      </div>
    </div>
  )
}

function RecipeForm({ business, recipe, items, onSaved, onCancel }) {
  const [form, setForm] = useState({
    name: recipe?.name || '',
    result_item: recipe?.result_item || '',
    result_count: recipe?.result_count || 1,
    craft_time: recipe?.craft_time || 5,
    required_rank: recipe?.required_rank || 1,
    category: recipe?.category || 'general',
    is_active: recipe?.is_active !== undefined ? recipe.is_active === 1 : true,
    ingredients: recipe?.ingredients || [{ item_name: '', count: 1 }],
  })
  const [saving, setSaving] = useState(false)
  const [message, setMessage] = useState(null)

  const handleSubmit = async () => {
    setSaving(true)
    setMessage(null)

    // Filter out empty ingredients
    const validIngredients = form.ingredients.filter(i => i.item_name && i.count > 0)

    if (validIngredients.length === 0) {
      setMessage('At least one ingredient is required')
      setSaving(false)
      return
    }

    const payload = { ...form, ingredients: validIngredients }

    let result
    if (recipe) {
      result = await fetchNui('updateRecipe', {
        businessId: business.business_id,
        recipeId: recipe.id,
        data: payload
      })
    } else {
      result = await fetchNui('createRecipe', {
        businessId: business.business_id,
        ...payload
      })
    }

    if (result.success) {
      onSaved()
    } else {
      setMessage(result.message)
    }
    setSaving(false)
  }

  const addIngredient = () => {
    setForm(prev => ({
      ...prev,
      ingredients: [...prev.ingredients, { item_name: '', count: 1 }]
    }))
  }

  const removeIngredient = (index) => {
    setForm(prev => ({
      ...prev,
      ingredients: prev.ingredients.filter((_, i) => i !== index)
    }))
  }

  const updateIngredient = (index, field, value) => {
    setForm(prev => ({
      ...prev,
      ingredients: prev.ingredients.map((ing, i) =>
        i === index ? { ...ing, [field]: value } : ing
      )
    }))
  }

  return (
    <div className="bg-dark-800 rounded-xl p-6 border border-purple-500/20 space-y-5">
      <div className="flex items-center justify-between">
        <h3 className="text-white font-semibold">{recipe ? 'Edit Recipe' : 'Create New Recipe'}</h3>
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
          <label className="text-xs text-gray-400 mb-1 block">Recipe Name *</label>
          <input
            value={form.name}
            onChange={(e) => setForm(p => ({ ...p, name: e.target.value }))}
            placeholder="Classic Burger"
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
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
          <label className="text-xs text-gray-400 mb-1 block">Required Rank</label>
          <input
            type="number"
            value={form.required_rank}
            onChange={(e) => setForm(p => ({ ...p, required_rank: parseInt(e.target.value) || 1 }))}
            min={1}
            max={4}
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
      </div>

      {/* Result */}
      <div className="grid grid-cols-3 gap-3">
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Result Item *</label>
          <select
            value={form.result_item}
            onChange={(e) => setForm(p => ({ ...p, result_item: e.target.value }))}
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          >
            <option value="">Select item...</option>
            {items.map(item => (
              <option key={item.id} value={item.item_name}>{item.label} ({item.item_name})</option>
            ))}
            <option value="__custom">-- Custom item name --</option>
          </select>
          {form.result_item === '__custom' && (
            <input
              value=""
              onChange={(e) => setForm(p => ({ ...p, result_item: e.target.value }))}
              placeholder="item_name"
              className="w-full mt-1 bg-dark-900 text-white rounded px-3 py-1.5 border border-white/10 text-xs"
            />
          )}
        </div>
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Result Count</label>
          <input
            type="number"
            value={form.result_count}
            onChange={(e) => setForm(p => ({ ...p, result_count: parseInt(e.target.value) || 1 }))}
            min={1}
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
        <div>
          <label className="text-xs text-gray-400 mb-1 block">Craft Time (seconds)</label>
          <input
            type="number"
            value={form.craft_time}
            onChange={(e) => setForm(p => ({ ...p, craft_time: parseInt(e.target.value) || 5 }))}
            min={1}
            max={120}
            className="w-full bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
          />
        </div>
      </div>

      {/* Ingredients */}
      <div>
        <div className="flex items-center justify-between mb-2">
          <label className="text-xs text-gray-400">Ingredients *</label>
          <button
            onClick={addIngredient}
            className="text-purple-400 hover:text-purple-300 text-xs flex items-center gap-1"
          >
            <Plus size={12} /> Add Ingredient
          </button>
        </div>
        <div className="space-y-2">
          {form.ingredients.map((ing, index) => (
            <div key={index} className="flex items-center gap-2">
              <select
                value={ing.item_name}
                onChange={(e) => updateIngredient(index, 'item_name', e.target.value)}
                className="flex-1 bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
              >
                <option value="">Select ingredient...</option>
                {items.map(item => (
                  <option key={item.id} value={item.item_name}>{item.label} ({item.item_name})</option>
                ))}
              </select>
              <input
                type="number"
                value={ing.count}
                onChange={(e) => updateIngredient(index, 'count', parseInt(e.target.value) || 1)}
                min={1}
                className="w-20 bg-dark-700 text-white rounded px-3 py-2 border border-white/10 text-sm"
                placeholder="Qty"
              />
              {form.ingredients.length > 1 && (
                <button
                  onClick={() => removeIngredient(index)}
                  className="text-red-400 hover:text-red-300 p-1.5"
                >
                  <Trash2 size={14} />
                </button>
              )}
            </div>
          ))}
        </div>
      </div>

      {/* Active toggle */}
      <label className="flex items-center gap-2 text-sm text-gray-300 cursor-pointer">
        <input
          type="checkbox"
          checked={form.is_active}
          onChange={(e) => setForm(p => ({ ...p, is_active: e.target.checked }))}
          className="rounded"
        />
        Recipe is active
      </label>

      {/* Actions */}
      <div className="flex justify-end gap-2 pt-2">
        <button onClick={onCancel} className="px-4 py-2 text-sm text-gray-400 hover:text-white">
          Cancel
        </button>
        <button
          onClick={handleSubmit}
          disabled={saving || !form.name || !form.result_item}
          className="bg-purple-600 hover:bg-purple-500 disabled:bg-gray-600 text-white px-5 py-2 rounded-lg text-sm font-medium flex items-center gap-2"
        >
          <Save size={14} />
          {saving ? 'Saving...' : (recipe ? 'Update Recipe' : 'Create Recipe')}
        </button>
      </div>
    </div>
  )
}

export default Recipes
