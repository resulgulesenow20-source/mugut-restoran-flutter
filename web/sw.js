// mugtgelsin Service Worker for Background Notifications & PWA
const CACHE_NAME = 'mugtgelsin-sw-v2';

self.addEventListener('install', (event) => {
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    clients.claim().then(() => {
      console.log('[ServiceWorker] Activated and claimed clients');
    })
  );
});

// Handle messages from Flutter/Web page
self.addEventListener('message', (event) => {
  if (!event.data) return;

  if (event.data.type === 'SHOW_ORDER_NOTIFICATION') {
    const { title, body, orderId } = event.data;
    const options = {
      body: body || 'Täze sargyt geldi! Sargydy barlamak üçin basyň.',
      icon: 'icons/Icon-192.png',
      badge: 'icons/Icon-192.png',
      tag: orderId || ('order-' + Date.now()),
      renotify: true,
      requireInteraction: true,
      silent: false,
      sound: 'order_ringtone.wav',
      vibrate: [500, 200, 500, 200, 800, 300, 1000],
      data: {
        url: self.location.origin,
        orderId: orderId
      }
    };

    event.waitUntil(
      self.registration.showNotification(title || '🔔 Yeni Sipariş Geldi!', options)
    );
  }
});

// Handle notification click
self.addEventListener('notificationclick', (event) => {
  event.notification.close();

  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then((clientList) => {
      // If a window is already open, focus it
      for (let i = 0; i < clientList.length; i++) {
        const client = clientList[i];
        if ('focus' in client) {
          return client.focus();
        }
      }
      // Otherwise open a new window
      if (clients.openWindow) {
        return clients.openWindow('/');
      }
    })
  );
});

// Handle push events (for Web Push via FCM or server push)
self.addEventListener('push', (event) => {
  let data = {};
  if (event.data) {
    try {
      data = event.data.json();
    } catch (e) {
      data = { body: event.data.text() };
    }
  }

  const title = data.title || '🔔 Yeni Sipariş Geldi!';
  const options = {
    body: data.body || 'Täze sargyt geldi!',
    icon: 'icons/Icon-192.png',
    badge: 'icons/Icon-192.png',
    tag: data.orderId || ('order-' + Date.now()),
    renotify: true,
    requireInteraction: true,
    silent: false,
    sound: 'order_ringtone.wav',
    vibrate: [500, 200, 500, 200, 800, 300, 1000],
    data: {
      url: self.location.origin
    }
  };

  event.waitUntil(
    self.registration.showNotification(title, options)
  );
});
