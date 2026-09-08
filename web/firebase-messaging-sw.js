importScripts("https://www.gstatic.com/firebasejs/10.7.1/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.7.1/firebase-messaging-compat.js");
importScripts("sw.js?v=20260908_v5");

firebase.initializeApp({
  apiKey: "AIzaSyCN9rccJKr3uDIQkCDImcqBD82fAWVE1hQ",
  authDomain: "mugt-gelsin.firebaseapp.com",
  projectId: "mugt-gelsin",
  storageBucket: "mugt-gelsin.firebasestorage.app",
  messagingSenderId: "337676615490",
  appId: "1:337676615490:web:4b9d3d4422f6884b4de64f"
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage(function(payload) {
  console.log('[firebase-messaging-sw.js] Arka planda FCM bildirimi alındı:', payload);

  const title = (payload && payload.notification && payload.notification.title) || (payload && payload.data && payload.data.title) || '🔔 Yeni Sipariş Geldi!';
  const body = (payload && payload.notification && payload.notification.body) || (payload && payload.data && payload.data.body) || 'Täze sargyt geldi! Sargydy barlamak üçin basyň.';
  const orderId = (payload && payload.data && payload.data.orderId) || ('order-' + Date.now());

  const notificationOptions = {
    body: body,
    icon: 'icons/Icon-192.png',
    badge: 'icons/Icon-192.png',
    tag: orderId,
    renotify: true,
    requireInteraction: true,
    sound: 'order_ringtone.wav',
    vibrate: [500, 200, 500, 200, 800, 300, 1000],
    data: {
      url: self.location.origin,
      orderId: orderId
    }
  };

  return self.registration.showNotification(title, notificationOptions);
});
