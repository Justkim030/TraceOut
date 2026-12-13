export type Role = "renter" | "landlord" | "admin";

export interface User {
  id: number;
  username: string;
  email: string;
  first_name: string;
  last_name: string;
  phone: string;
  role: Role;
}

export interface HouseImage {
  id: number;
  image: string | null;
}

export interface House {
  id: number;
  name: string;
  category: { id: number; name: string };
  location: {
    id: number;
    address: string;
    landmark: string;
    amenities: string[];
    latitude: number;
    longitude: number;
    county: number | null;
  };
  price: string;
  available_units: number;
  total_units: number;
  description: string;
  has_gas: boolean;
  has_water: boolean;
  has_electricity: boolean;
  contact_phone: string | null;
  contact_whatsapp: string | null;
  contact_name: string | null;
  status: "draft" | "published" | "hidden";
  is_verified: boolean;
  owner: number | null;
  images: HouseImage[];
  formatted_price: string;
}

export interface Booking {
  id: number;
  user: number | null;
  user_email: string;
  house: number;
  house_name: string;
  start_date: string;
  end_date: string;
  status: "PENDING" | "CONFIRMED" | "CANCELLED";
  num_occupants: number;
  move_in_date_preference: string | null;
  notes: string;
  created_at: string;
}

export interface Favorite {
  id: number;
  house: number;
  house_name: string;
  house_address: string;
  house_image_url: string | null;
}

export interface Notification {
  id: number;
  title: string;
  message: string;
  is_read: boolean;
  created_at: string;
}

export interface ConversationMessage {
  id: number;
  sender: number;
  sender_email: string;
  recipient: number;
  recipient_email: string;
  content: string;
  created_at: string;
  is_read: boolean;
}

export interface County {
  id: number;
  name: string;
}

export interface Category {
  id: number;
  name: string;
}

export interface Page<T> {
  results: T[];
  count: number;
}

export class ApiError extends Error {
  constructor(
    message: string,
    readonly status: number,
    readonly body: unknown,
  ) {
    super(message);
    this.name = "ApiError";
  }
}

const API_BASE = (import.meta.env.VITE_API_BASE_URL || "/api/v1").replace(/\/$/, "");
const ACCESS_KEY = "staynest.access";
const REFRESH_KEY = "staynest.refresh";

export function saveTokens(access: string, refresh: string) {
  sessionStorage.setItem(ACCESS_KEY, access);
  sessionStorage.setItem(REFRESH_KEY, refresh);
}

export function clearTokens() {
  sessionStorage.removeItem(ACCESS_KEY);
  sessionStorage.removeItem(REFRESH_KEY);
}

async function refreshAccessToken(): Promise<string | null> {
  const refresh = sessionStorage.getItem(REFRESH_KEY);
  if (!refresh) return null;
  const response = await fetch(`${API_BASE}/auth/token/refresh/`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ refresh }),
  });
  if (!response.ok) {
    clearTokens();
    return null;
  }
  const tokens = (await response.json()) as { access: string; refresh?: string };
  saveTokens(tokens.access, tokens.refresh || refresh);
  return tokens.access;
}

function errorMessage(body: unknown, fallback: string): string {
  if (typeof body === "string") return body;
  if (body && typeof body === "object") {
    const record = body as Record<string, unknown>;
    if (typeof record.detail === "string") return record.detail;
    if (typeof record.error === "string") return record.error;
    return Object.entries(record)
      .map(([key, value]) => `${key}: ${Array.isArray(value) ? value.join(", ") : String(value)}`)
      .join(" · ");
  }
  return fallback;
}

export async function request<T>(
  path: string,
  init: RequestInit = {},
  retry = true,
): Promise<T> {
  const headers = new Headers(init.headers);
  if (!(init.body instanceof FormData) && init.body && !headers.has("Content-Type")) {
    headers.set("Content-Type", "application/json");
  }
  const access = sessionStorage.getItem(ACCESS_KEY);
  if (access) headers.set("Authorization", `Bearer ${access}`);
  const response = await fetch(`${API_BASE}${path}`, { ...init, headers });
  if (response.status === 401 && retry && sessionStorage.getItem(REFRESH_KEY)) {
    const refreshed = await refreshAccessToken();
    if (refreshed) return request<T>(path, init, false);
  }
  if (response.status === 204) return undefined as T;
  const body: unknown = await response.json().catch(() => null);
  if (!response.ok) {
    throw new ApiError(errorMessage(body, `Request failed (${response.status})`), response.status, body);
  }
  return body as T;
}

export async function list<T>(path: string): Promise<T[]> {
  const result = await request<T[] | Page<T>>(path);
  return Array.isArray(result) ? result : result.results;
}

export const authApi = {
  async login(email: string, password: string, remember_me = false) {
    const result = await request<{ access: string; refresh: string }>("/auth/login/", {
      method: "POST",
      body: JSON.stringify({ email, password, remember_me }),
    });
    saveTokens(result.access, result.refresh);
    return request<User>("/users/me/");
  },
  async register(data: {
    email: string;
    password: string;
    first_name: string;
    last_name: string;
  }) {
    const result = await request<{ access: string; refresh: string }>("/auth/register/", {
      method: "POST",
      body: JSON.stringify(data),
    });
    saveTokens(result.access, result.refresh);
    return request<User>("/users/me/");
  },
  me: () => request<User>("/users/me/"),
  updateProfile: (data: Partial<Pick<User, "first_name" | "last_name" | "phone">>) =>
    request<User>("/users/me/", { method: "PATCH", body: JSON.stringify(data) }),
  requestPasswordReset: (email: string) =>
    request<{ detail: string }>("/auth/password-reset/", {
      method: "POST",
      body: JSON.stringify({ email }),
    }),
  confirmPasswordReset: (uid: string, token: string, new_password: string) =>
    request<{ detail: string }>(`/auth/password-reset-confirm/${encodeURIComponent(uid)}/${encodeURIComponent(token)}/`, {
      method: "POST",
      body: JSON.stringify({ new_password }),
    }),
  deleteAccount: (password: string) =>
    request<void>("/auth/account/delete/", {
      method: "POST",
      body: JSON.stringify({ password }),
    }),
};

export const housesApi = {
  list: (query = "") => list<House>(`/houses/${query}`),
  get: (id: number) => request<House>(`/houses/${id}/`),
  create: (form: FormData) => request<House>("/houses/", { method: "POST", body: form }),
  update: (id: number, form: FormData) =>
    request<House>(`/houses/${id}/`, { method: "PATCH", body: form }),
  remove: (id: number) => request<void>(`/houses/${id}/`, { method: "DELETE" }),
  publish: (id: number) =>
    request<House>(`/houses/${id}/publish/`, {
      method: "POST",
      body: JSON.stringify({ consent_confirmed: true }),
    }),
  featured: () => list<House>("/houses/featured/"),
};

export const bookingsApi = {
  list: () => list<Booking>("/bookings/"),
  create: (data: {
    house: number;
    start_date: string;
    end_date: string;
    num_occupants: number;
    notes: string;
  }) => request<Booking>("/bookings/", { method: "POST", body: JSON.stringify(data) }),
  cancel: (id: number) => request(`/bookings/${id}/cancel/`, { method: "POST" }),
  confirm: (id: number) => request(`/bookings/${id}/confirm/`, { method: "POST" }),
  stats: () => request<{
    total_listings: number;
    revenue: number;
    active_tenants: number;
    pending_requests: number;
  }>("/houses/dashboard_stats/"),
};

export const favoritesApi = {
  list: () => list<Favorite>("/favorites/"),
  add: (house: number) =>
    request<Favorite>("/favorites/", { method: "POST", body: JSON.stringify({ house }) }),
  remove: (id: number) => request<void>(`/favorites/${id}/`, { method: "DELETE" }),
};

export const notificationsApi = {
  list: () => list<Notification>("/notifications/"),
  unreadCount: () => request<{ unread_count: number }>("/notifications/unread_count/"),
  markRead: (id: number) => request(`/notifications/${id}/mark_as_read/`, { method: "POST" }),
};

export const catalogApi = {
  counties: () => list<County>("/counties/"),
  categories: () => list<Category>("/categories/"),
};

export function houseSocketUrl(): string {
  const configured = import.meta.env.VITE_WS_BASE_URL as string | undefined;
  const origin = configured || window.location.origin;
  const socketOrigin = origin.replace(/^http/, "ws").replace(/\/$/, "");
  return `${socketOrigin}/ws/houses/`;
}

export const messagesApi = {
  contacts: () => request<User[]>("/messages/contacts/"),
  list: () => list<ConversationMessage>("/messages/"),
  send: (recipient: number, content: string) =>
    request<ConversationMessage>("/messages/", {
      method: "POST",
      body: JSON.stringify({ recipient, content }),
    }),
  markRead: (ids: number[]) =>
    request<{ status: string }>("/messages/mark_read/", {
      method: "POST",
      body: JSON.stringify({ ids }),
    }),
  socketUrl(contactId: number) {
    const configured = import.meta.env.VITE_WS_BASE_URL as string | undefined;
    const origin = configured || window.location.origin;
    return `${origin.replace(/^http/, "ws").replace(/\/$/, "")}/ws/messages/${contactId}/`;
  },
  socketProtocols() {
    const access = sessionStorage.getItem(ACCESS_KEY);
    return access ? ["staynest", access] : ["staynest"];
  },
};
