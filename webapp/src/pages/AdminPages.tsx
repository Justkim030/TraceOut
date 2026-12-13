import { useEffect, useState, type FormEvent } from "react";
import { ArrowUpRight, Building2, Check, ClipboardList, Plus, Save, Trash2, X } from "lucide-react";
import { Link } from "react-router-dom";
import { bookingsApi, catalogApi, housesApi, type Booking, type Category, type County, type House } from "../api";
import { ErrorMessage, EmptyState, LoadingState, SuccessMessage } from "../components/Feedback";
import { useAuth } from "../auth";

const blankListing = {
  id: 0,
  name: "",
  category: "",
  price: "",
  available_units: "1",
  total_units: "1",
  description: "",
  address: "",
  landmark: "",
  county: "",
  latitude: "-0.0236",
  longitude: "37.9062",
  contact_name: "",
  contact_phone: "",
  contact_whatsapp: "",
  has_gas: false,
  has_water: false,
  has_electricity: false,
  images_urls: "",
};
type ListingForm = typeof blankListing;

function listingForm(house?: House): ListingForm {
  if (!house) return { ...blankListing };
  return {
    ...blankListing,
    id: house.id,
    name: house.name,
    category: String(house.category.id),
    price: String(house.price),
    available_units: String(house.available_units),
    total_units: String(house.total_units),
    description: house.description,
    address: house.location.address,
    landmark: house.location.landmark || "",
    county: house.location.county ? String(house.location.county) : "",
    latitude: String(house.location.latitude),
    longitude: String(house.location.longitude),
    contact_name: house.contact_name || "",
    contact_phone: house.contact_phone || "",
    contact_whatsapp: house.contact_whatsapp || "",
    has_gas: house.has_gas,
    has_water: house.has_water,
    has_electricity: house.has_electricity,
  };
}

export function ListingsPage() {
  const { user } = useAuth();
  const [houses, setHouses] = useState<House[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [counties, setCounties] = useState<County[]>([]);
  const [form, setForm] = useState<ListingForm | null>(null);
  const [images, setImages] = useState<File[]>([]);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");

  async function load() {
    try {
      const [listings, types, countyList] = await Promise.all([
        housesApi.list("?page_size=100"),
        catalogApi.categories(),
        catalogApi.counties(),
      ]);
      setHouses(listings);
      setCategories(types);
      setCounties(countyList);
    } catch (reason) { setError(reason instanceof Error ? reason.message : "Could not load your listings."); }
    finally { setLoading(false); }
  }
  useEffect(() => { void load(); }, []);

  function update<K extends keyof ListingForm>(field: K, value: ListingForm[K]) {
    setForm((current) => current ? { ...current, [field]: value } : current);
  }

  async function saveListing(event: FormEvent) {
    event.preventDefault();
    if (!form) return;
    setBusy(true); setError(""); setSuccess("");
    const body = new FormData();
    body.append("name", form.name);
    body.append("category", form.category);
    body.append("price", form.price);
    body.append("available_units", form.available_units);
    body.append("total_units", form.total_units);
    body.append("description", form.description);
    body.append("contact_name", form.contact_name);
    body.append("contact_phone", form.contact_phone);
    body.append("contact_whatsapp", form.contact_whatsapp);
    body.append("has_gas", String(form.has_gas));
    body.append("has_water", String(form.has_water));
    body.append("has_electricity", String(form.has_electricity));
    body.append("location", JSON.stringify({
      address: form.address,
      landmark: form.landmark,
      latitude: Number(form.latitude),
      longitude: Number(form.longitude),
      county: form.county ? Number(form.county) : null,
      amenities: [],
    }));
    const imageUrls = form.images_urls.split(/\r?\n/).map((url) => url.trim()).filter(Boolean);
    if (imageUrls.length) body.append("images_urls", JSON.stringify(imageUrls));
    images.forEach((image) => body.append("images", image));
    try {
      if (form.id) await housesApi.update(form.id, body);
      else await housesApi.create(body);
      setForm(null); setImages([]);
      setSuccess(form.id ? "Listing updated." : "Listing created.");
      await load();
    } catch (reason) { setError(reason instanceof Error ? reason.message : "Could not save this listing."); }
    finally { setBusy(false); }
  }

  async function deleteListing(house: House) {
    if (!window.confirm(`Permanently delete "${house.name}"?`)) return;
    setError(""); setSuccess("");
    try {
      await housesApi.remove(house.id);
      setHouses((items) => items.filter((item) => item.id !== house.id));
      setSuccess("Listing deleted.");
    } catch (reason) { setError(reason instanceof Error ? reason.message : "Could not delete the listing."); }
  }

  async function publishListing(house: House) {
    if (!window.confirm(`Confirm that you have permission to publish "${house.name}"?`)) return;
    setError(""); setSuccess("");
    try {
      const updated = await housesApi.publish(house.id);
      setHouses((items) => items.map((item) => item.id === updated.id ? updated : item));
      setSuccess("Listing verified and published.");
    } catch (reason) { setError(reason instanceof Error ? reason.message : "Could not publish the listing."); }
  }

  return (
    <section className="content-section">
      <div className="section-heading"><div><div className="eyebrow">Landlord workspace</div><h1>My listings</h1><p>Create and manage the places you have available.</p></div><button className="button button-dark" onClick={() => { setForm(listingForm()); setImages([]); }}><Plus size={17} /> Add a listing</button></div>
      <ErrorMessage>{error}</ErrorMessage><SuccessMessage>{success}</SuccessMessage>
      {form && <form className="listing-editor" onSubmit={saveListing}>
        <div className="editor-heading"><div><div className="eyebrow">{form.id ? "Update property" : "New property"}</div><h2>{form.id ? "Edit listing" : "Add a place"}</h2></div><button type="button" className="icon-button" aria-label="Close form" onClick={() => setForm(null)}><X size={20} /></button></div>
        <div className="form-grid-two">
          <label>Property name<input required value={form.name} onChange={(e) => update("name", e.target.value)} /></label>
          <label>Category<select required value={form.category} onChange={(e) => update("category", e.target.value)}><option value="">Choose one</option>{categories.map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}</select></label>
          <label>Monthly rent (KES)<input type="number" min="0" step="0.01" required value={form.price} onChange={(e) => update("price", e.target.value)} /></label>
          <div className="form-grid-two"><label>Available units<input type="number" min="0" required value={form.available_units} onChange={(e) => update("available_units", e.target.value)} /></label><label>Total units<input type="number" min="0" required value={form.total_units} onChange={(e) => update("total_units", e.target.value)} /></label></div>
          <label>Address<input required value={form.address} onChange={(e) => update("address", e.target.value)} /></label>
          <label>County<select value={form.county} onChange={(e) => update("county", e.target.value)}><option value="">Select county</option>{counties.map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}</select></label>
          <label>Landmark<input value={form.landmark} onChange={(e) => update("landmark", e.target.value)} /></label>
          <div className="form-grid-two"><label>Latitude<input type="number" min="-90" max="90" step="any" required value={form.latitude} onChange={(e) => update("latitude", e.target.value)} /></label><label>Longitude<input type="number" min="-180" max="180" step="any" required value={form.longitude} onChange={(e) => update("longitude", e.target.value)} /></label></div>
          <label>Contact name<input value={form.contact_name} onChange={(e) => update("contact_name", e.target.value)} /></label>
          <div className="form-grid-two"><label>Phone<input type="tel" value={form.contact_phone} onChange={(e) => update("contact_phone", e.target.value)} /></label><label>WhatsApp<input type="tel" value={form.contact_whatsapp} onChange={(e) => update("contact_whatsapp", e.target.value)} /></label></div>
        </div>
        <label>Description<textarea rows={4} value={form.description} onChange={(e) => update("description", e.target.value)} /></label>
        <div className="checkbox-row">{(["has_water", "has_electricity", "has_gas"] as const).map((key) => <label key={key} className="checkbox-label"><input type="checkbox" checked={form[key]} onChange={(e) => update(key, e.target.checked)} /> {key.replace("has_", "").replace("_", " ")}</label>)}</div>
        <label>Property photos<input type="file" accept="image/*" multiple onChange={(e) => setImages(Array.from(e.target.files || []))} /><small>Choose images up to the server’s configured upload limit.</small></label>
        <label>Or add image URLs<textarea rows={2} placeholder="One image URL per line" value={form.images_urls} onChange={(e) => update("images_urls", e.target.value)} /></label>
        <div className="editor-actions"><button type="button" className="button button-outline" onClick={() => setForm(null)}>Cancel</button><button className="button button-dark" disabled={busy}><Save size={16} /> {busy ? "Saving…" : "Save listing"}</button></div>
      </form>}
      {loading ? <LoadingState /> : houses.length === 0 ? <EmptyState title="No listings yet">Add your first property to get started.</EmptyState> : <div className="listing-table-wrap"><table className="data-table"><thead><tr><th>Property</th><th>Location</th><th>Monthly rent</th><th>Available</th><th>Status</th><th>Actions</th></tr></thead><tbody>{houses.map((house) => <tr key={house.id}><td><Link to={`/property/${house.id}`}><strong>{house.name}</strong><small>{house.category?.name}</small></Link></td><td>{house.location?.address}</td><td>{house.formatted_price}</td><td>{house.available_units}/{house.total_units}</td><td><span className={`status-pill status-${house.status}`}>{house.status}</span></td><td><div className="table-actions">{user?.role === "admin" && house.status !== "published" && <button className="button button-dark button-small" onClick={() => void publishListing(house)}>Publish</button>}<button className="button button-outline button-small" onClick={() => { setForm(listingForm(house)); setImages([]); }}>Edit</button><button className="icon-button danger-icon" aria-label={`Delete ${house.name}`} onClick={() => void deleteListing(house)}><Trash2 size={17} /></button></div></td></tr>)}</tbody></table></div>}
    </section>
  );
}

export function AdminPage() {
  const [stats, setStats] = useState<{ total_listings: number; revenue: number; active_tenants: number; pending_requests: number } | null>(null);
  const [bookings, setBookings] = useState<Booking[]>([]);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);
  async function load() {
    try {
      const [overview, requests] = await Promise.all([bookingsApi.stats(), bookingsApi.list()]);
      setStats(overview); setBookings(requests);
    } catch (reason) { setError(reason instanceof Error ? reason.message : "Could not load the admin dashboard."); }
    finally { setLoading(false); }
  }
  useEffect(() => { void load(); }, []);
  async function updateBooking(booking: Booking, action: "confirm" | "cancel") {
    try {
      if (action === "confirm") await bookingsApi.confirm(booking.id);
      else await bookingsApi.cancel(booking.id);
      await load();
    } catch (reason) { setError(reason instanceof Error ? reason.message : "Could not update booking."); }
  }

  return <section className="content-section"><div className="section-heading"><div><div className="eyebrow">Platform overview</div><h1>Admin dashboard</h1><p>Keep listings and booking requests moving.</p></div><ClipboardList size={25} /></div><ErrorMessage>{error}</ErrorMessage>{loading ? <LoadingState /> : <>
    {stats && <div className="stats-grid"><div className="stat-card"><span>All listings</span><strong>{stats.total_listings}</strong><Building2 size={19} /></div><div className="stat-card"><span>Pending requests</span><strong>{stats.pending_requests}</strong><ClipboardList size={19} /></div><div className="stat-card"><span>Active tenants</span><strong>{stats.active_tenants}</strong><Check size={19} /></div><div className="stat-card"><span>Confirmed rent</span><strong>KES {stats.revenue.toLocaleString()}</strong><ArrowUpRight size={19} /></div></div>}
    <div className="admin-section-heading"><div><h2>Booking requests</h2><p>Review and respond to incoming stays.</p></div><Link className="text-link" to="/listings">Manage listings <ArrowUpRight size={15} /></Link></div>
    {bookings.length === 0 ? <EmptyState title="No booking requests">Requests from renters will appear here.</EmptyState> : <div className="listing-table-wrap"><table className="data-table"><thead><tr><th>Property</th><th>Renter</th><th>Dates</th><th>Guests</th><th>Status</th><th>Actions</th></tr></thead><tbody>{bookings.map((item) => <tr key={item.id}><td><Link to={`/property/${item.house}`}><strong>{item.house_name}</strong></Link></td><td>{item.user_email || "Account unavailable"}</td><td>{item.start_date}<small>to {item.end_date}</small></td><td>{item.num_occupants}</td><td><span className={`status-pill status-${item.status.toLowerCase()}`}>{item.status.toLowerCase()}</span></td><td><div className="table-actions">{item.status === "PENDING" && <button className="button button-dark button-small" onClick={() => void updateBooking(item, "confirm")}><Check size={14} /> Approve</button>}{item.status !== "CANCELLED" && <button className="button button-outline button-small" onClick={() => void updateBooking(item, "cancel")}>Cancel</button>}</div></td></tr>)}</tbody></table></div>}
  </>}</section>;
}
