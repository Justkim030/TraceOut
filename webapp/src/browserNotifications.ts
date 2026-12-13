export async function requestBrowserNotifications(): Promise<NotificationPermission> {
  if (!("Notification" in window)) throw new Error("This browser does not support notifications.");
  return window.Notification.requestPermission();
}

export async function showBrowserNotification(title: string, body: string, tag: string) {
  if (!("Notification" in window) || window.Notification.permission !== "granted") return;
  const options: NotificationOptions = {
    body,
    tag,
    icon: "/icons/icon-192.png",
    badge: "/icons/icon-192.png",
  };
  if ("serviceWorker" in navigator) {
    const registration = await navigator.serviceWorker.ready;
    await registration.showNotification(title, options);
  } else {
    new window.Notification(title, options);
  }
}
