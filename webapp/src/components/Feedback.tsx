import { AlertCircle, CheckCircle2 } from "lucide-react";

export function ErrorMessage({ children }: { children: string }) {
  if (!children) return null;
  return <div className="feedback feedback-error" role="alert"><AlertCircle size={17} />{children}</div>;
}

export function SuccessMessage({ children }: { children: string }) {
  if (!children) return null;
  return <div className="feedback feedback-success" role="status"><CheckCircle2 size={17} />{children}</div>;
}

export function LoadingState() {
  return <div className="loading-state"><span className="spinner" /> Loading…</div>;
}

export function EmptyState({ title, children }: { title: string; children?: string }) {
  return <div className="empty-state"><span className="empty-icon">⌂</span><h3>{title}</h3>{children && <p>{children}</p>}</div>;
}
