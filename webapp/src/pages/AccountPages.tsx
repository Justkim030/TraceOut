import { useEffect, useRef, useState, type FormEvent } from "react";
import { Check, Clock3, Heart, MessageCircle, Send, Trash2, UserRound } from "lucide-react";
import { Link } from "react-router-dom";
import { authApi, bookingsApi, favoritesApi, housesApi, messagesApi, notificationsApi, type Booking, type ConversationMessage, type Favorite, type House, type Notification, type User } from "../api";
import { useAuth } from "../auth";
import { ErrorMessage, EmptyState, LoadingState, SuccessMessage } from "../components/Feedback";
import { HouseCard } from "../components/HouseCard";
import { requestBrowserNotifications, showBrowserNotification } from "../browserNotifications";

export function FavoritesPage() {
  const [favorites, setFavorites] = useState<Favorite[]>([]);
  const [houses, setHouses] = useState<House[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");

  async function load() {
    try {
      const saved = await favoritesApi.list();
      setFavorites(saved);
      setHouses(await Promise.all(saved.map((favorite) => housesApi.get(favorite.house))));
    } catch (reason) { setError(reason instanceof Error ? reason.message : "Could not load saved homes."); }
    finally { setLoading(false); }
  }
  useEffect(() => { void load(); }, []);

  async function remove(house: House) {
    const favorite = favorites.find((item) => item.house === house.id);
    if (!favorite) return;
    try {
      await favoritesApi.remove(favorite.id);
      setFavorites((items) => items.filter((item) => item.id !== favorite.id));
      setHouses((items) => items.filter((item) => item.id !== house.id));
    } catch (reason) { setError(reason instanceof Error ? reason.message : "Could not remove saved home."); }
  }
  return <section className="content-section"><div className="section-heading"><div><div className="eyebrow">Your shortlist</div><h1>Saved homes</h1><p>Places you want to come back to.</p></div><Heart size={25} /></div><ErrorMessage>{error}</ErrorMessage>{loading ? <LoadingState /> : houses.length ? <div className="house-grid">{houses.map((house) => <HouseCard key={house.id} house={house} favorite onFavorite={remove} />)}</div> : <EmptyState title="Nothing saved just yet">Browse homes and tap the heart to keep a shortlist.</EmptyState>}</section>;
}

export function BookingsPage() {
  const [bookings, setBookings] = useState<Booking[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const previousStatuses = useRef<Map<number, string> | null>(null);
  async function load() {
    try {
      const current = await bookingsApi.list();
      if (previousStatuses.current) {
        current.forEach((booking) => {
          const previous = previousStatuses.current?.get(booking.id);
          if (previous && previous !== booking.status) {
            void showBrowserNotification(
              "Booking update",
              `${booking.house_name} is now ${booking.status.toLowerCase()}.`,
              `booking-${booking.id}`,
            );
          }
        });
      }
      previousStatuses.current = new Map(current.map((booking) => [booking.id, booking.status]));
      setBookings(current);
    }
    catch (reason) { setError(reason instanceof Error ? reason.message : "Could not load bookings."); }
    finally { setLoading(false); }
  }
  useEffect(() => {
    void load();
    const interval = window.setInterval(() => void load(), 30000);
    return () => window.clearInterval(interval);
  }, []);
  async function cancel(booking: Booking) {
    try { await bookingsApi.cancel(booking.id); await load(); }
    catch (reason) { setError(reason instanceof Error ? reason.message : "Could not cancel booking."); }
  }
  return <section className="content-section"><div className="section-heading"><div><div className="eyebrow">Your plans</div><h1>Booking requests</h1><p>Track every request and what happens next.</p></div><Clock3 size={25} /></div><ErrorMessage>{error}</ErrorMessage>{loading ? <LoadingState /> : bookings.length === 0 ? <EmptyState title="No booking requests yet">When you find a home you love, your requests will show up here.</EmptyState> : <div className="booking-list">{bookings.map((item) => <article className="booking-row" key={item.id}><div className="booking-row-icon"><Clock3 size={20} /></div><div className="booking-row-main"><Link to={`/property/${item.house}`}><h3>{item.house_name}</h3></Link><p>{new Date(item.start_date).toLocaleDateString()} – {new Date(item.end_date).toLocaleDateString()} · {item.num_occupants} people</p><small>{item.notes || "No additional notes"}</small></div><span className={`status-pill status-${item.status.toLowerCase()}`}>{item.status.toLowerCase()}</span>{item.status !== "CANCELLED" && <button className="button button-outline button-small" onClick={() => void cancel(item)}>Cancel request</button>}</article>)}</div>}</section>;
}

export function NotificationsPage() {
  const [items, setItems] = useState<Notification[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [permission, setPermission] = useState<NotificationPermission>(
    "Notification" in window ? window.Notification.permission : "denied",
  );
  useEffect(() => {
    notificationsApi.list().then(setItems).catch((reason) => setError(reason instanceof Error ? reason.message : "Could not load updates.")).finally(() => setLoading(false));
  }, []);
  async function markRead(item: Notification) {
    if (item.is_read) return;
    try {
      await notificationsApi.markRead(item.id);
      setItems((current) => current.map((notification) => notification.id === item.id ? { ...notification, is_read: true } : notification));
    } catch (reason) { setError(reason instanceof Error ? reason.message : "Could not mark update as read."); }
  }
  async function enableNotifications() {
    setError("");
    try {
      const result = await requestBrowserNotifications();
      setPermission(result);
      if (result !== "granted") setError("Browser notifications were not enabled. You can still read updates here.");
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : "Could not enable browser notifications.");
    }
  }
  return <section className="content-section narrow-content"><div className="section-heading"><div><div className="eyebrow">Good to know</div><h1>Your updates</h1><p>Booking changes and important activity.</p></div>{permission !== "granted" && <button className="button button-outline button-small" onClick={() => void enableNotifications()}>Enable browser alerts</button>}</div><ErrorMessage>{error}</ErrorMessage>{loading ? <LoadingState /> : items.length === 0 ? <EmptyState title="You’re all caught up">New updates will appear here.</EmptyState> : <div className="notification-list">{items.map((item) => <button key={item.id} className={`notification-item ${item.is_read ? "" : "is-unread"}`} onClick={() => void markRead(item)}><span className="notification-dot" /><span><strong>{item.title}</strong><p>{item.message}</p><small>{new Date(item.created_at).toLocaleString()}</small></span>{item.is_read ? <Check size={16} /> : <span className="unread-label">New</span>}</button>)}</div>}</section>;
}

export function ProfilePage() {
  const { user, setUser, signOut } = useAuth();
  const [form, setForm] = useState({ first_name: user?.first_name || "", last_name: user?.last_name || "", phone: user?.phone || "" });
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");
  const [busy, setBusy] = useState(false);

  async function save(event: FormEvent) {
    event.preventDefault(); setBusy(true); setError(""); setSuccess("");
    try { setUser(await authApi.updateProfile(form)); setSuccess("Your profile has been updated."); }
    catch (reason) { setError(reason instanceof Error ? reason.message : "Could not save your profile."); }
    finally { setBusy(false); }
  }
  async function deleteAccount() {
    if (!window.confirm("Delete your account and its personal data? This cannot be undone.")) return;
    setError(""); setBusy(true);
    try { await authApi.deleteAccount(password); signOut(); window.location.assign("/"); }
    catch (reason) { setError(reason instanceof Error ? reason.message : "Could not delete the account."); }
    finally { setBusy(false); }
  }
  return <section className="content-section narrow-content"><div className="section-heading"><div><div className="eyebrow">Your account</div><h1>Profile & settings</h1><p>Keep your contact details up to date.</p></div><UserRound size={25} /></div><div className="profile-summary"><div className="profile-avatar">{user?.first_name?.[0] || user?.email[0]}</div><div><strong>{user?.first_name} {user?.last_name}</strong><span>{user?.email}</span><small className="role-label">{user?.role}</small></div></div><ErrorMessage>{error}</ErrorMessage><SuccessMessage>{success}</SuccessMessage><form className="form-stack profile-form" onSubmit={save}><div className="form-grid-two"><label>First name<input value={form.first_name} onChange={(e) => setForm({ ...form, first_name: e.target.value })} /></label><label>Last name<input value={form.last_name} onChange={(e) => setForm({ ...form, last_name: e.target.value })} /></label></div><label>Email address<input disabled value={user?.email || ""} /></label><label>Phone number<input type="tel" value={form.phone} onChange={(e) => setForm({ ...form, phone: e.target.value })} /></label><button className="button button-dark" disabled={busy}>{busy ? "Saving…" : "Save changes"}</button></form><div className="danger-zone"><div><strong>Delete account</strong><p>To confirm, enter your password. This action is permanent.</p></div><div className="danger-actions"><input type="password" placeholder="Current password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} /><button className="button button-danger" disabled={!password || busy} onClick={() => void deleteAccount()}><Trash2 size={16} /> Delete account</button></div></div></section>;
}

export function MessagesPage() {
  const { user } = useAuth();
  const [messages, setMessages] = useState<ConversationMessage[]>([]);
  const [contacts, setContacts] = useState<User[]>([]);
  const [recipient, setRecipient] = useState<number | "">("");
  const [content, setContent] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const [online, setOnline] = useState(false);

  async function load() {
    try {
      const [inbox, people] = await Promise.all([messagesApi.list(), messagesApi.contacts()]);
      setMessages(inbox);
      setContacts(people);
      if (!recipient && people.length) setRecipient(people[0].id);
    } catch (reason) { setError(reason instanceof Error ? reason.message : "Messaging is temporarily unavailable."); }
  }
  useEffect(() => { void load(); }, []);
  const conversation = messages.filter((message) => recipient && (message.sender === recipient || message.recipient === recipient));
  useEffect(() => {
    if (!recipient || typeof recipient !== "number") return;
    const socket = new WebSocket(messagesApi.socketUrl(recipient), messagesApi.socketProtocols());
    socket.onmessage = (event) => {
      try {
        const payload = JSON.parse(event.data) as {
          type: string;
          user_id?: number;
          online?: boolean;
          message_id?: number;
        };
        if (payload.type === "message") {
          void messagesApi.list().then((items) => {
            setMessages(items);
            const message = items.find((item) => item.id === payload.message_id);
            if (message && message.sender !== user?.id) {
              void showBrowserNotification("New StayNest message", message.content, `message-${message.id}`);
            }
          }).catch((reason) => setError(reason instanceof Error ? reason.message : "Could not refresh messages."));
        }
        if (payload.type === "presence" && payload.user_id === recipient) setOnline(Boolean(payload.online));
      } catch {
        setError("Received an invalid real-time update.");
      }
    };
    socket.onerror = () => setOnline(false);
    return () => socket.close();
  }, [recipient]);
  useEffect(() => {
    const unread = conversation.filter((message) => message.recipient === user?.id && !message.is_read).map((message) => message.id);
    if (unread.length) {
      void messagesApi.markRead(unread).then(() => setMessages((items) => items.map((item) => unread.includes(item.id) ? { ...item, is_read: true } : item))).catch(() => undefined);
    }
  }, [conversation, user?.id]);
  async function send(event: FormEvent) {
    event.preventDefault();
    if (!recipient || !content.trim()) return;
    setBusy(true); setError("");
    try {
      await messagesApi.send(recipient, content.trim());
      setContent("");
      await load();
    } catch (reason) { setError(reason instanceof Error ? reason.message : "Message could not be sent."); }
    finally { setBusy(false); }
  }
  return <section className="content-section"><div className="section-heading"><div><div className="eyebrow">Here to help</div><h1>Messages</h1><p>Talk directly with the StayNest property team.</p></div><MessageCircle size={25} /></div><ErrorMessage>{error}</ErrorMessage>{contacts.length === 0 ? <EmptyState title="No conversations yet">Start a conversation from a property listing or check back later.</EmptyState> : <div className="messages-layout"><aside className="conversation-list">{contacts.map((contact) => <button key={contact.id} className={`conversation-contact ${recipient === contact.id ? "is-active" : ""}`} onClick={() => setRecipient(contact.id)}><span className="contact-avatar">{contact.first_name?.[0] || contact.email[0]}</span><span><strong>{contact.first_name || contact.email}</strong><small>{contact.role}{online && recipient === contact.id ? " · online" : ""}</small></span></button>)}</aside><div className="message-panel"><div className="message-thread">{conversation.length === 0 ? <EmptyState title="Say hello">Ask about a property, booking, or anything else.</EmptyState> : conversation.map((message) => <article key={message.id} className={`chat-bubble ${message.sender === user?.id ? "mine" : ""}`}><p>{message.content}</p><small>{message.sender_email} · {new Date(message.created_at).toLocaleString()}</small></article>)}</div><form className="message-compose" onSubmit={send}><textarea value={content} onChange={(e) => setContent(e.target.value)} placeholder="Write a message…" rows={2} /><button className="button button-dark" disabled={busy || !content.trim()}><Send size={17} /> Send</button></form></div></div>}</section>;
}
