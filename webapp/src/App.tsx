import { Navigate, Route, Routes } from "react-router-dom";
import { useAuth } from "./auth";
import { AppShell } from "./components/AppShell";
import { ProtectedRoute } from "./components/ProtectedRoute";
import {
  AdminPage,
  AuthPage,
  BookingsPage,
  BrowsePage,
  FavoritesPage,
  ForgotPasswordPage,
  MapPage,
  MessagesPage,
  NotificationsPage,
  ProfilePage,
  PropertyPage,
  ResetPasswordPage,
  ListingsPage,
} from "./pages";

export default function App() {
  const { loading } = useAuth();
  if (loading) return <div className="app-loading">Loading StayNest…</div>;

  return (
    <Routes>
      <Route element={<AppShell />}>
        <Route index element={<BrowsePage />} />
        <Route path="map" element={<MapPage />} />
        <Route path="property/:id" element={<PropertyPage />} />
        <Route path="login" element={<AuthPage mode="login" />} />
        <Route path="register" element={<AuthPage mode="register" />} />
        <Route path="forgot-password" element={<ForgotPasswordPage />} />
        <Route path="reset-password" element={<ResetPasswordPage />} />
        <Route element={<ProtectedRoute />}>
          <Route path="favorites" element={<FavoritesPage />} />
          <Route path="bookings" element={<BookingsPage />} />
          <Route path="messages" element={<MessagesPage />} />
          <Route path="notifications" element={<NotificationsPage />} />
          <Route path="profile" element={<ProfilePage />} />
        </Route>
        <Route element={<ProtectedRoute roles={["landlord", "admin"]} />}>
          <Route path="listings" element={<ListingsPage />} />
        </Route>
        <Route element={<ProtectedRoute roles={["admin"]} />}>
          <Route path="admin" element={<AdminPage />} />
        </Route>
        <Route path="*" element={<Navigate to="/" replace />} />
      </Route>
    </Routes>
  );
}
