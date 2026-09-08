// mugtgelsin Restaurant Web Audio & Notification Engine
// Provides 100% offline, zero-network-dependent audio alerts, Service Worker background notifications,
// and MediaSession background keep-alive.

(function() {
  let audioCtx = null;
  let isAudioUnlocked = false;
  let screenWakeLock = null;
  let blinkTimer = null;
  let originalTitle = document.title || 'mugtgelsin Restoran Paneli';
  let isBlinking = false;
  let keepAliveAudio = null;
  let isKeepAliveRunning = false;

  // 1. Register Service Worker
  if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
      navigator.serviceWorker.register('sw.js?v=20260908_v3').then((reg) => {
        console.log('[RestaurantAlerts] Service Worker registered with scope:', reg.scope);
      }).catch((err) => {
        console.warn('[RestaurantAlerts] Service Worker registration failed:', err);
      });
    });
  }

  // 2. AudioContext initialization
  function getAudioContext() {
    if (!audioCtx) {
      const AudioContextClass = window.AudioContext || window.webkitAudioContext;
      if (AudioContextClass) {
        audioCtx = new AudioContextClass();
      }
    }
    return audioCtx;
  }

  // 3. Background Keep-Alive Audio (MediaSession keeps mobile tab awake in background)
  function enableBackgroundKeepAlive() {
    if (isKeepAliveRunning) return;
    try {
      if (!keepAliveAudio) {
        keepAliveAudio = document.createElement('audio');
        // Silent 1-second WAV base64 loop
        keepAliveAudio.src = 'data:audio/wav;base64,UklGRigAAABXQVZFZm10IBIAAAABAAEARKwAAIhYAQACABAAAABkYXRhAgAAAAEA';
        keepAliveAudio.loop = true;
        keepAliveAudio.volume = 0.001;
        document.body.appendChild(keepAliveAudio);
      }

      keepAliveAudio.play().then(() => {
        isKeepAliveRunning = true;
        console.log('[RestaurantAlerts] Background KeepAlive audio active');
        if ('mediaSession' in navigator) {
          navigator.mediaSession.metadata = new MediaMetadata({
            title: 'mugtgelsin Restoran Paneli',
            artist: '🔔 Sipariş Bildirim Sistemi Aktif',
            album: 'Canlı Sipariş Takibi',
            artwork: [
              { src: 'icons/Icon-192.png', sizes: '192x192', type: 'image/png' },
              { src: 'icons/Icon-512.png', sizes: '512x512', type: 'image/png' }
            ]
          });
          navigator.mediaSession.playbackState = 'playing';
        }
      }).catch(err => {
        console.log('[RestaurantAlerts] KeepAlive auto-play waiting for user gesture:', err.message);
      });
    } catch (err) {
      console.warn('[RestaurantAlerts] KeepAlive error:', err);
    }
  }
  window.enableBackgroundKeepAlive = enableBackgroundKeepAlive;

  // 4. Auto-unlock audio on any user gesture
  function unlockAudio() {
    const ctx = getAudioContext();
    if (ctx) {
      if (ctx.state === 'suspended') {
        ctx.resume().then(() => {
          isAudioUnlocked = true;
          console.log('[RestaurantAlerts] AudioContext unlocked & resumed');
        }).catch(err => {
          console.warn('[RestaurantAlerts] AudioContext resume error:', err);
        });
      } else if (ctx.state === 'running') {
        isAudioUnlocked = true;
      }
    }
    requestWakeLock();
    enableBackgroundKeepAlive();
  }

  // Attach global user interaction listeners
  const unlockEvents = ['click', 'touchstart', 'touchend', 'keydown', 'mousedown', 'pointerdown'];
  unlockEvents.forEach(evt => {
    window.addEventListener(evt, unlockAudio, { passive: true });
  });

  // 5. Synthesizer helper for brass service bell
  function strikeBell(ctx, freq, startTime, duration, masterGain) {
    const osc1 = ctx.createOscillator();
    const g1 = ctx.createGain();
    osc1.type = 'sine';
    osc1.frequency.setValueAtTime(freq, startTime);
    g1.gain.setValueAtTime(masterGain * 0.85, startTime);
    g1.gain.exponentialRampToValueAtTime(0.0001, startTime + duration);
    osc1.connect(g1);
    g1.connect(ctx.destination);
    osc1.start(startTime);
    osc1.stop(startTime + duration);

    const osc2 = ctx.createOscillator();
    const g2 = ctx.createGain();
    osc2.type = 'triangle';
    osc2.frequency.setValueAtTime(freq * 2.76, startTime);
    g2.gain.setValueAtTime(masterGain * 0.40, startTime);
    g2.gain.exponentialRampToValueAtTime(0.0001, startTime + (duration * 0.65));
    osc2.connect(g2);
    g2.connect(ctx.destination);
    osc2.start(startTime);
    osc2.stop(startTime + duration);

    const osc3 = ctx.createOscillator();
    const g3 = ctx.createGain();
    osc3.type = 'sine';
    osc3.frequency.setValueAtTime(freq * 4.2, startTime);
    g3.gain.setValueAtTime(masterGain * 0.30, startTime);
    g3.gain.exponentialRampToValueAtTime(0.0001, startTime + (duration * 0.35));
    osc3.connect(g3);
    g3.connect(ctx.destination);
    osc3.start(startTime);
    osc3.stop(startTime + duration);
  }

  // Play loud, multi-tone restaurant bell
  window.playRestaurantChime = function() {
    try {
      const ctx = getAudioContext();
      if (!ctx) {
        console.warn('[RestaurantAlerts] No AudioContext available');
        return;
      }

      if (ctx.state === 'suspended') {
        ctx.resume();
      }

      const now = ctx.currentTime;
      console.log('[RestaurantAlerts] Playing restaurant chime at', now);

      // Cycle 1: Crisp, bright 3-tone service bell
      strikeBell(ctx, 1046.50, now + 0.05, 0.7, 0.95); // C6
      strikeBell(ctx, 1318.51, now + 0.35, 0.8, 1.0);  // E6
      strikeBell(ctx, 1567.98, now + 0.68, 1.4, 1.0);  // G6

      // Cycle 2: Repeat chime pattern after 1.5s
      strikeBell(ctx, 1046.50, now + 1.55, 0.7, 0.95);
      strikeBell(ctx, 1318.51, now + 1.85, 0.8, 1.0);
      strikeBell(ctx, 1567.98, now + 2.18, 1.6, 1.0);

      // Cycle 3: Final loud alert chime after 3.2s
      strikeBell(ctx, 1318.51, now + 3.20, 0.8, 1.0);
      strikeBell(ctx, 1760.00, now + 3.50, 1.8, 1.0);  // A6

      // Vibration for mobile devices
      if ('vibrate' in navigator) {
        try {
          navigator.vibrate([500, 200, 500, 200, 800, 300, 1000]);
        } catch (e) {}
      }
    } catch (err) {
      console.error('[RestaurantAlerts] playRestaurantChime error:', err);
    }
  };

  // Request browser desktop/mobile notification permission
  window.requestNotificationPermission = async function() {
    if (!('Notification' in window)) {
      console.warn('[RestaurantAlerts] Notification API not supported');
      return 'unsupported';
    }
    try {
      enableBackgroundKeepAlive();
      const permission = await Notification.requestPermission();
      console.log('[RestaurantAlerts] Notification permission:', permission);
      return permission;
    } catch (err) {
      console.error('[RestaurantAlerts] Notification permission error:', err);
      return 'denied';
    }
  };

  // Get current notification permission
  window.getNotificationPermission = function() {
    if (!('Notification' in window)) return 'unsupported';
    return Notification.permission;
  };

  // Show system desktop/mobile notification (via Service Worker or window Notification)
  window.showOrderNotification = function(title, body, orderId) {
    try {
      if (!('Notification' in window)) return;
      if (Notification.permission !== 'granted') {
        console.log('[RestaurantAlerts] Cannot show notification, permission is:', Notification.permission);
        return;
      }

      const notifTitle = title || '🔔 Yeni Sipariş Geldi!';
      const notifBody = body || 'Täze sargyt geldi! Sargydy barlamak üçin basyň.';
      const notifTag = orderId || ('order-' + Date.now());

      // Try Service Worker registration first (superior background delivery on mobile)
      if ('serviceWorker' in navigator && navigator.serviceWorker.controller) {
        navigator.serviceWorker.controller.postMessage({
          type: 'SHOW_ORDER_NOTIFICATION',
          title: notifTitle,
          body: notifBody,
          orderId: notifTag
        });
      } else if ('serviceWorker' in navigator) {
        navigator.serviceWorker.ready.then((reg) => {
          reg.showNotification(notifTitle, {
            body: notifBody,
            icon: 'icons/Icon-192.png',
            badge: 'icons/Icon-192.png',
            tag: notifTag,
            renotify: true,
            requireInteraction: true,
            vibrate: [500, 200, 500, 200, 800, 300, 1000]
          });
        }).catch(() => {
          fallbackNotification(notifTitle, notifBody, notifTag);
        });
      } else {
        fallbackNotification(notifTitle, notifBody, notifTag);
      }
    } catch (err) {
      console.error('[RestaurantAlerts] showOrderNotification error:', err);
    }
  };

  function fallbackNotification(title, body, orderId) {
    try {
      const notif = new Notification(title, {
        body: body,
        icon: 'icons/Icon-192.png',
        badge: 'icons/Icon-192.png',
        tag: orderId,
        renotify: true,
        requireInteraction: true,
        silent: false
      });
      notif.onclick = function() {
        try { window.focus(); } catch (e) {}
        this.close();
      };
    } catch (e) {}
  }

  // Start blinking tab title when window is hidden
  window.startOrderBlink = function(customText) {
    if (isBlinking) return;
    isBlinking = true;
    originalTitle = document.title || 'mugtgelsin Restoran Paneli';
    let showAlt = true;
    const alertText = customText || '🔔 (1) YENİ SİPARİŞ GELDİ!';

    if (blinkTimer) clearInterval(blinkTimer);
    blinkTimer = setInterval(() => {
      document.title = showAlt ? alertText : originalTitle;
      showAlt = !showAlt;
    }, 900);
  };

  // Stop blinking tab title
  window.stopOrderBlink = function() {
    if (blinkTimer) {
      clearInterval(blinkTimer);
      blinkTimer = null;
    }
    isBlinking = false;
    document.title = originalTitle;
  };

  // Screen Wake Lock
  async function requestWakeLock() {
    if ('wakeLock' in navigator && screenWakeLock === null) {
      try {
        screenWakeLock = await navigator.wakeLock.request('screen');
        screenWakeLock.addEventListener('release', () => {
          screenWakeLock = null;
        });
        console.log('[RestaurantAlerts] Screen Wake Lock acquired');
      } catch (err) {
        console.log('[RestaurantAlerts] Screen Wake Lock:', err.message);
      }
    }
  }
  window.requestWakeLock = requestWakeLock;
  window.unlockAudio = unlockAudio;

  // Visibility change listener
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible') {
      window.stopOrderBlink();
      unlockAudio();
      requestWakeLock();
      if (window.onTabResumed) {
        try {
          window.onTabResumed();
        } catch (e) {}
      }
    } else {
      // Entering background: ensure keepalive audio is playing
      enableBackgroundKeepAlive();
    }
  });

  console.log('[RestaurantAlerts] Engine initialized v3');
})();
