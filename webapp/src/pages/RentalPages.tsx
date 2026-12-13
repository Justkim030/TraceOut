import { useEffect, useMemo, useState, type FormEvent } from "react";
import { ArrowDown, ArrowUpRight, CalendarDays, ChevronLeft, Heart, MapPin, Search, SlidersHorizontal, Users } from "lucide-react";
import { Circle, CircleMarker, MapContainer, Popup, TileLayer } from "react-leaflet";
import { Link, useNavigate, useParams } from "react-router-dom";
import { bookingsApi, catalogApi, favoritesApi, houseSocketUrl, housesApi, type Category, type House } from "../api";
import { useAuth } from "../auth";
import { ErrorMessage, EmptyState, LoadingState, SuccessMessage } from "../components/Feedback";
import { HouseCard } from "../components/HouseCard";

export function BrowsePage() {
  const { user } = useAuth();
  const navigate = useNavigate();
  const [houses, setHouses] = useState<House[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [favorites, setFavorites] = useState<Map<number, number>>(new Map());
  const [search, setSearch] = useState("");
  const [category, setCategory] = useState("");
  const [sort, setSort] = useState("-created_at");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [favoriteError, setFavoriteError] = useState("");
  const [filtersOpen, setFiltersOpen] = useState(false);

  async function load() {
    setLoading(true);
    setError("");
    const params = new URLSearchParams();
    if (search.trim()) params.set("search", search.trim());
    if (category) params.set("category__name", category);
    if (sort) params.set("ordering", sort);
    try {
      setHouses(await housesApi.list(`?${params.toString()}`));
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : "Could not load properties.");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => { void catalogApi.categories().then(setCategories).catch(() => undefined); }, []);
  useEffect(() => { void load(); }, [category, sort]);
  useEffect(() => {
    const timeout = window.setTimeout(() => { void load(); }, 250);
    return () => window.clearTimeout(timeout);
  }, [search]);
  useEffect(() => {
    if (!user) { setFavorites(new Map()); return; }
    void favoritesApi.list().then((items) => setFavorites(new Map(items.map((item) => [item.house, item.id])))).catch(() => undefined);
  }, [user]);
  useEffect(() => {
    let active = true;
    let socket: WebSocket | undefined;
    let retryTimer: number | undefined;
    const connect = () => {
      if (!active) return;
      socket = new WebSocket(houseSocketUrl());
      socket.onmessage = () => { if (active) void load(); };
      socket.onclose = () => { if (active) retryTimer = window.setTimeout(connect, 5000); };
      socket.onerror = () => socket?.close();
    };
    connect();
    return () => { active = false; if (retryTimer) window.clearTimeout(retryTimer); socket?.close(); };
  }, [search, category, sort]);

  async function toggleFavorite(house: House) {
    setFavoriteError("");
    if (!user) { navigate("/login"); return; }
    try {
      const current = favorites.get(house.id);
      if (current) {
        await favoritesApi.remove(current);
        setFavorites((old) => { const next = new Map(old); next.delete(house.id); return next; });
      } else {
        const created = await favoritesApi.add(house.id);
        setFavorites((old) => new Map(old).set(house.id, created.id));
      }
    } catch (reason) {
      setFavoriteError(reason instanceof Error ? reason.message : "Could not update saved properties.");
    }
  }

  return (
    <>
      <section className="hero">
        <div className="hero-content">
          <div className="eyebrow eyebrow-light">A place to land, in Kenya</div>
          <h1>Find a home<br />for what’s <em>next.</em></h1>
          <p>Explore thoughtful rentals, compare the details, and make your next move with confidence.</p>
          <a className="button button-cream" href="#homes">Explore homes <ArrowDown size={16} /></a>
        </div>
        <div className="hero-side-note"><span>01 — 47</span><i /> Counties, one good place at a time</div>
        <div className="hero-decoration"><span className="hero-sun" /><span className="hero-hill hill-back" /><span className="hero-hill hill-front" /></div>
      </section>
      <section className="browse-section" id="homes">
        <div className="section-heading">
          <div><div className="eyebrow">The collection</div><h2>Places worth coming home to</h2><p>Verified listings, clear pricing, and room to make it yours.</p></div>
          <Link className="text-link" to="/map">Explore the map <ArrowUpRight size={16} /></Link>
        </div>
        <form className={`search-panel ${filtersOpen ? "filters-open" : ""}`} onSubmit={(e) => { e.preventDefault(); void load(); }}>
          <label className="search-field"><Search size={18} /><input placeholder="Neighbourhood, city, or keyword" value={search} onChange={(e) => setSearch(e.target.value)} aria-label="Search rentals" /></label>
          <label className="select-field"><span>Property type</span><select value={category} onChange={(e) => setCategory(e.target.value)}><option value="">All homes</option>{categories.map((item) => <option key={item.id} value={item.name}>{item.name}</option>)}</select></label>
          <label className="select-field"><span>Sort by</span><select value={sort} onChange={(e) => setSort(e.target.value)}><option value="-created_at">Recently added</option><option value="price">Price: low to high</option><option value="-price">Price: high to low</option></select></label>
          <button type="button" className="filter-toggle" onClick={() => setFiltersOpen((open) => !open)}><SlidersHorizontal size={17} /> Filters</button>
        </form>
        <ErrorMessage>{error}</ErrorMessage><ErrorMessage>{favoriteError}</ErrorMessage>
        {loading ? <LoadingState /> : houses.length === 0 ? <EmptyState title="No homes found">Try another search or clear the property type filter.</EmptyState> : (
          <div className="house-grid">{houses.map((house) => <HouseCard key={house.id} house={house} favorite={favorites.has(house.id)} onFavorite={toggleFavorite} />)}</div>
        )}
        {!loading && houses.length > 0 && <div className="result-note">Showing {houses.length} homes currently available</div>}
      </section>
      <section className="trust-strip"><div><strong>Made for your move</strong><span>Real listings, useful details, less scrolling.</span></div><div><strong>For every kind of home</strong><span>From a first apartment to a little more room.</span></div><div><strong>Across Kenya</strong><span>Browse your county or explore somewhere new.</span></div></section>
    </>
  );
}

export function PropertyPage() {
  const { id } = useParams();
  const houseId = Number(id);
  const { user } = useAuth();
  const navigate = useNavigate();
  const [house, setHouse] = useState<House | null>(null);
  const [favoriteId, setFavoriteId] = useState<number | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");
  const [busy, setBusy] = useState(false);
  const [booking, setBooking] = useState({ start_date: "", end_date: "", num_occupants: 1, notes: "" });

  useEffect(() => {
    setLoading(true);
    housesApi.get(houseId).then(setHouse).catch((reason) => setError(reason instanceof Error ? reason.message : "Property not found.")).finally(() => setLoading(false));
    if (user) void favoritesApi.list().then((items) => setFavoriteId(items.find((item) => item.house === houseId)?.id ?? null)).catch(() => undefined);
  }, [houseId, user]);

  async function saveFavorite() {
    if (!user) { navigate("/login"); return; }
    try {
      if (favoriteId) { await favoritesApi.remove(favoriteId); setFavoriteId(null); }
      else { const result = await favoritesApi.add(houseId); setFavoriteId(result.id); }
    } catch (reason) { setError(reason instanceof Error ? reason.message : "Could not update saved properties."); }
  }

  async function requestBooking(event: FormEvent) {
    event.preventDefault();
    if (!user) { navigate("/login"); return; }
    setBusy(true); setError(""); setSuccess("");
    try {
      await bookingsApi.create({ house: houseId, ...booking });
      setSuccess("Your booking request is in. We’ll keep you updated.");
      setBooking({ start_date: "", end_date: "", num_occupants: 1, notes: "" });
    } catch (reason) { setError(reason instanceof Error ? reason.message : "Could not submit booking request."); }
    finally { setBusy(false); }
  }

  if (loading) return <LoadingState />;
  if (!house) return <section className="content-section"><ErrorMessage>{error || "Property not found."}</ErrorMessage><Link to="/" className="text-link"><ChevronLeft size={16} /> Back to homes</Link></section>;
  const heroImage = house.images?.[0]?.image;

  return (
    <article className="property-page">
      <Link to="/" className="back-link"><ChevronLeft size={17} /> All homes</Link>
      <div className="property-heading">
        <div><div className="eyebrow">{house.category?.name || "Rental"}{house.location?.county ? ` · ${house.location.address}` : ""}</div><h1>{house.name}</h1><p className="house-location"><MapPin size={16} /> {house.location?.address || "Kenya"}</p></div>
        <button className={`button button-outline ${favoriteId ? "is-favorite" : ""}`} onClick={() => void saveFavorite()}><Heart size={17} fill={favoriteId ? "currentColor" : "none"} /> {favoriteId ? "Saved" : "Save home"}</button>
      </div>
      <div className={`property-gallery ${house.images.length > 1 ? "has-extra" : ""}`}>
        <div className="gallery-main">{heroImage ? <img src={heroImage} alt={house.name} /> : <div className="image-placeholder"><span className="placeholder-house">⌂</span></div>}</div>
        {house.images.slice(1, 3).map((image) => <div className="gallery-extra" key={image.id}>{image.image ? <img src={image.image} alt={`${house.name} interior`} /> : <div className="image-placeholder" />}</div>)}
      </div>
      <div className="property-content">
        <div className="property-details">
          <div className="property-price">{house.formatted_price || `KES ${Number(house.price).toLocaleString()}`}<span> / month</span></div>
          <p>{house.description || "A comfortable place to make your own."}</p>
          <div className="detail-pills">{house.has_water && <span>Water</span>}{house.has_gas && <span>Gas</span>}{house.has_electricity && <span>Electricity</span>}{house.available_units > 0 && <span>{house.available_units} units available</span>}</div>
          {house.location?.latitude !== undefined && <a className="text-link" target="_blank" rel="noreferrer" href={`https://www.openstreetmap.org/?mlat=${house.location.latitude}&mlon=${house.location.longitude}#map=16/${house.location.latitude}/${house.location.longitude}`}>View on map <ArrowUpRight size={15} /></a>}
          {house.contact_name && <div className="contact-card"><div className="contact-avatar">{house.contact_name[0]}</div><div><small>Property contact</small><strong>{house.contact_name}</strong>{house.contact_phone && <span>{house.contact_phone}</span>}</div></div>}
        </div>
        <form className="booking-card" onSubmit={requestBooking}>
          <div className="booking-card-title"><div><div className="eyebrow">Make it yours</div><h2>Request a viewing</h2></div><CalendarDays size={23} /></div>
          <label>Move-in date<input type="date" required min={new Date().toISOString().slice(0, 10)} value={booking.start_date} onChange={(e) => setBooking({ ...booking, start_date: e.target.value, end_date: booking.end_date || e.target.value })} /></label>
          <div className="form-grid-two"><label>End date<input type="date" required min={booking.start_date || new Date().toISOString().slice(0, 10)} value={booking.end_date} onChange={(e) => setBooking({ ...booking, end_date: e.target.value })} /></label><label>People<span className="input-icon"><Users size={16} /><input type="number" min="1" max="20" required value={booking.num_occupants} onChange={(e) => setBooking({ ...booking, num_occupants: Number(e.target.value) })} /></span></label></div>
          <label>Anything we should know?<textarea rows={3} value={booking.notes} onChange={(e) => setBooking({ ...booking, notes: e.target.value })} /></label>
          <ErrorMessage>{error}</ErrorMessage><SuccessMessage>{success}</SuccessMessage>
          <button className="button button-dark button-wide" disabled={busy}>{busy ? "Sending request…" : "Request this home"} <ArrowUpRight size={16} /></button>
          {!user && <small className="muted center-text">You’ll need an account to request a viewing.</small>}
        </form>
      </div>
    </article>
  );
}

export function MapPage() {
  const [houses, setHouses] = useState<House[]>([]);
  const [error, setError] = useState("");
  const [selected, setSelected] = useState<House | null>(null);
  const [loading, setLoading] = useState(true);
  useEffect(() => {
    housesApi.list("?page_size=100").then(setHouses).catch((reason) => setError(reason instanceof Error ? reason.message : "Could not load map listings.")).finally(() => setLoading(false));
  }, []);
  const located = useMemo(() => houses.filter((house) => Number.isFinite(house.location?.latitude) && Number.isFinite(house.location?.longitude)), [houses]);
  const center: [number, number] = located.length ? [located[0].location.latitude, located[0].location.longitude] : [-0.0236, 37.9062];
  return (
    <section className="map-page">
      <div className="section-heading"><div><div className="eyebrow">Explore by location</div><h1>Find your place on the map</h1><p>Browse homes by where you want to be.</p></div><Link className="text-link" to="/">List view <ArrowUpRight size={16} /></Link></div>
      <ErrorMessage>{error}</ErrorMessage>
      {loading ? <LoadingState /> : located.length === 0 ? <EmptyState title="No mapped listings yet">Listings with location details will appear here.</EmptyState> : (
        <div className="map-layout">
          <MapContainer center={center} zoom={7} scrollWheelZoom className="map-canvas">
            <TileLayer attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>' url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png" />
            {located.map((house) => <CircleMarker key={house.id} center={[house.location.latitude, house.location.longitude]} radius={9} pathOptions={{ color: "#173d35", fillColor: "#e6a75d", fillOpacity: 0.9 }} eventHandlers={{ click: () => setSelected(house) }}><Popup><strong>{house.name}</strong><br />{house.formatted_price}</Popup></CircleMarker>)}
            {selected && <Circle center={[selected.location.latitude, selected.location.longitude]} radius={250} pathOptions={{ color: "#173d35", fillOpacity: 0.07 }} />}
          </MapContainer>
          <aside className="map-sidebar"><div className="map-sidebar-heading"><h2>{located.length} homes</h2><span>on the map</span></div>{located.map((house) => <button key={house.id} className={`map-listing ${selected?.id === house.id ? "is-selected" : ""}`} onClick={() => setSelected(house)}><span><strong>{house.name}</strong><small>{house.location.address}</small></span><b>{house.formatted_price}</b><Link to={`/property/${house.id}`} aria-label={`View ${house.name}`}><ArrowUpRight size={17} /></Link></button>)}{selected && <Link className="button button-dark button-wide" to={`/property/${selected.id}`}>View selected home</Link>}</aside>
        </div>
      )}
    </section>
  );
}
