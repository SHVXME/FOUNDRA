'use client';
import Link from 'next/link';
import { useEffect, useRef, useState } from 'react';
import { Menu, X, ArrowUpRight, Search, ArrowRight } from 'lucide-react';

export default function Navbar() {
  const [open,setOpen] = useState(false);
  const [searchOpen,setSearchOpen] = useState(false);
  const [query,setQuery] = useState('');
  const searchRef = useRef<HTMLInputElement>(null);
  const university = process.env.NEXT_PUBLIC_UNIVERSITY_NAME || 'Your Campus';

  useEffect(() => {
    if (!searchOpen) return;
    const previous = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    const timer = window.setTimeout(() => searchRef.current?.focus(), 120);
    const onKey = (event: KeyboardEvent) => { if (event.key === 'Escape') setSearchOpen(false); };
    window.addEventListener('keydown', onKey);
    return () => { window.clearTimeout(timer); window.removeEventListener('keydown', onKey); document.body.style.overflow = previous; };
  }, [searchOpen]);

  const submitSearch = (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    const params = new URLSearchParams();
    if (query.trim()) params.set('q', query.trim());
    window.location.href = `/items${params.size ? `?${params.toString()}` : ''}`;
  };

  return <>
    <header className="nav-wrap"><nav className="nav shell">
      <Link href="/" className="brand"><span className="brand-mark">F</span><span>FOUNDRA<span className="brand-dot">.</span></span></Link>
      <div className="nav-links"><Link href="/items">Find items</Link><Link href="/archive">Found Archive</Link><Link href="/#how">How it works</Link><Link href="/#about">About</Link></div>
      <div className="nav-actions"><span className="campus-label">{university}</span><button className="quick-search-trigger" onClick={()=>setSearchOpen(true)} aria-label="Search lost items"><Search size={16}/><span>Search</span></button><Link className="nav-login" href="/login">Log in</Link><Link className="button button-small" href="/report">Report lost item <ArrowUpRight size={15}/></Link></div>
      <button className="mobile-toggle" onClick={()=>setOpen(!open)} aria-label="Toggle menu">{open?<X/>:<Menu/>}</button>
      {open && <div className="mobile-menu"><Link onClick={()=>setOpen(false)} href="/items">Find items</Link><Link onClick={()=>setOpen(false)} href="/archive">Found Archive</Link><Link onClick={()=>setOpen(false)} href="/#how">How it works</Link><button onClick={()=>{setOpen(false);setSearchOpen(true)}}>Search items</button><Link onClick={()=>setOpen(false)} href="/login">Log in</Link><Link onClick={()=>setOpen(false)} href="/report">Report an item</Link></div>}
    </nav></header>
    <div className={`quick-search-backdrop${searchOpen?' is-open':''}`} aria-hidden={!searchOpen} onMouseDown={(event)=>{if(event.target===event.currentTarget)setSearchOpen(false)}}>
      <section className="quick-search-dialog" role="dialog" aria-modal="true" aria-labelledby="quick-search-title">
        <button className="quick-search-dismiss" onClick={()=>setSearchOpen(false)} aria-label="Close search"><X size={18}/></button>
        <span className="quick-search-eyebrow">FOUNDRA / QUICK DISCOVERY</span>
        <h2 id="quick-search-title">What have you <em>lost?</em></h2>
        <p>Search campus reports, then refine your results with item details and filters.</p>
        <form className="quick-search-form" onSubmit={submitSearch}><Search size={20}/><input ref={searchRef} value={query} onChange={event=>setQuery(event.target.value)} placeholder="Try ‘black wallet’ or ‘headphones’"/><button type="submit">Search <ArrowRight size={15}/></button></form>
        <div className="quick-search-suggestions"><span>POPULAR SEARCHES</span>{['Phone','Wallet','Headphones','Notebook'].map(term=><button key={term} onClick={()=>setQuery(term)}>{term}</button>)}</div>
        <Link className="quick-search-advanced" href="/items" onClick={()=>setSearchOpen(false)}>Open advanced filters <ArrowUpRight size={15}/></Link>
      </section>
    </div>
  </>;
}
