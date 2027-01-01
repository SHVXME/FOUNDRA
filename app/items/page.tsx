'use client';
import { useMemo, useState } from 'react';
import { Search, SlidersHorizontal, RotateCcw } from 'lucide-react';
import ItemCard from '@/components/ItemCard';
import { demoItems } from '@/lib/demo-data';
export default function ItemsPage(){
 const [query,setQuery]=useState('');
 const [status,setStatus]=useState('Found');
 const [category,setCategory]=useState('All');
 const [color,setColor]=useState('');
 const [location,setLocation]=useState('');
 const [time,setTime]=useState('Any time');
 const [advanced,setAdvanced]=useState(false);
 const filtered=useMemo(()=>demoItems.filter(i=>{
  const text=`${i.name} ${i.location} ${i.description} ${i.color||''} ${i.brand||''}`.toLowerCase();
  const matchesTime=time==='Any time'||(time==='Today'&&i.date.toLowerCase().includes('today'))||(time==='This week'&&!i.date.toLowerCase().includes('month'));
  return (status==='All'||i.status===status)&&(category==='All'||i.category===category)&&text.includes(query.toLowerCase())&&(!color||String(i.color||'').toLowerCase().includes(color.toLowerCase()))&&(!location||i.location.toLowerCase().includes(location.toLowerCase()))&&matchesTime;
 }),[query,status,category,color,location,time]);
 const reset=()=>{setQuery('');setStatus('Found');setCategory('All');setColor('');setLocation('');setTime('Any time')};
 return <section className="page-section shell"><div className="page-heading"><span className="eyebrow">LOST SOMETHING? SEARCH POSSIBLE MATCHES</span><h1>Find what you’ve <span>lost.</span></h1><p>Search campus found reports by item name, category, colour, location and when it was found. Open a listing to review the item and its verified campus member.</p></div>
 <div className="filter-bar"><label className="search-box"><Search size={18}/><input value={query} onChange={e=>setQuery(e.target.value)} placeholder="Enter lost item name — e.g. black wallet..."/></label><label className="filter-select"><SlidersHorizontal size={16}/><select value={status} onChange={e=>setStatus(e.target.value)}><option>Found</option><option>Lost</option><option>All</option></select></label><label className="filter-select"><select value={category} onChange={e=>setCategory(e.target.value)}><option>All</option><option>Accessories</option><option>Electronics</option><option>Personal items</option><option>Books</option><option>Documents</option></select></label></div>
 <div className="advanced-filter-head"><button className="text-link" onClick={()=>setAdvanced(!advanced)}><SlidersHorizontal size={15}/>{advanced?'Hide more filters':'More filters'}</button><button className="text-link" onClick={reset}><RotateCcw size={14}/>Reset</button></div>
 {advanced&&<div className="advanced-filter-grid"><label>Colour<input value={color} onChange={e=>setColor(e.target.value)} placeholder="e.g. black, blue"/></label><label>Found / lost at<input value={location} onChange={e=>setLocation(e.target.value)} placeholder="e.g. library, lab"/></label><label>Time period<select value={time} onChange={e=>setTime(e.target.value)}><option>Any time</option><option>Today</option><option>This week</option></select></label></div>}
 <div className="result-count">{filtered.length} {filtered.length===1?'POSSIBLE MATCH':'POSSIBLE MATCHES'} · {status.toUpperCase()} REPORTS</div>{filtered.length?<div className="items-grid">{filtered.map(item=><ItemCard key={item.id} item={item}/>)}</div>:<div className="empty-state"><span>⌕</span><h3>No matches just yet.</h3><p>Try another item name or adjust your filters.</p></div>}<div className="demo-banner">Sample listings are shown. Live search, verified member profiles and collection requests require Supabase setup and authenticated user workflows.</div></section>
}
