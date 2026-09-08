// mugtgelsin Restaurant Web Audio & Notification Engine
// Plays the user's custom order_ringtone.wav / order_ringtone.m4a directly on order arrival,
// manages Service Worker notifications with custom sound & vibration,
// and maintains MediaSession background keep-alive.

(function() {
  let audioCtx = null;
  let isAudioUnlocked = false;
  let screenWakeLock = null;
  let blinkTimer = null;
  let originalTitle = document.title || 'mugtgelsin Restoran Paneli';
  let isBlinking = false;
  let keepAliveAudio = null;
  let isKeepAliveRunning = false;
  let customAudioEl = null;

  // 1. Register Service Worker for robust background notifications & PWA
  if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
      navigator.serviceWorker.register('firebase-messaging-sw.js?v=20260908_v5').then((reg) => {
        console.log('[RestaurantAlerts] Unified Service Worker registered:', reg.scope);
      }).catch((err) => {
        console.warn('[RestaurantAlerts] Unified SW failed, trying sw.js:', err);
        navigator.serviceWorker.register('sw.js?v=20260908_v5');
      });
    });
  }

  // 2. Preload user custom order ringtone audio element
  function initCustomAudio() {
    if (!customAudioEl) {
      customAudioEl = document.createElement('audio');
      customAudioEl.id = 'restaurantOrderAudio';
      customAudioEl.preload = 'auto';

      const sWav = document.createElement('source');
      sWav.src = 'order_ringtone.wav?v=20260908_v1';
      sWav.type = 'audio/wav';
      customAudioEl.appendChild(sWav);

      const sM4a = document.createElement('source');
      sM4a.src = 'order_ringtone.m4a?v=20260908_v1';
      sM4a.type = 'audio/mp4';
      customAudioEl.appendChild(sM4a);

      document.body.appendChild(customAudioEl);
    }
  }

  // 3. AudioContext initialization
  function getAudioContext() {
    if (!audioCtx) {
      const AudioContextClass = window.AudioContext || window.webkitAudioContext;
      if (AudioContextClass) {
        audioCtx = new AudioContextClass();
      }
    }
    return audioCtx;
  }

  // 4. Background Keep-Alive Audio (MediaSession keeps mobile tab awake in background)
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

  // 5. Auto-unlock audio on any user gesture
  function unlockAudio() {
    initCustomAudio();
    if (customAudioEl) {
      try {
        customAudioEl.load();
      } catch (e) {}
    }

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

  // Synthesizer helper fallback if audio file fails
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
  }

  function playSynthesizedBell() {
    try {
      const ctx = getAudioContext();
      if (!ctx) return;
      if (ctx.state === 'suspended') ctx.resume();
      const now = ctx.currentTime;
      strikeBell(ctx, 1046.50, now + 0.05, 0.7, 0.95);
      strikeBell(ctx, 1318.51, now + 0.35, 0.8, 1.0);
      strikeBell(ctx, 1567.98, now + 0.68, 1.4, 1.0);
      strikeBell(ctx, 1046.50, now + 1.55, 0.7, 0.95);
      strikeBell(ctx, 1318.51, now + 1.85, 0.8, 1.0);
      strikeBell(ctx, 1567.98, now + 2.18, 1.6, 1.0);
    } catch (e) {}
  }

  // Play user custom order ringtone (order_ringtone.wav)
  window.playRestaurantChime = function() {
    try {
      console.log('[RestaurantAlerts] Playing user custom order_ringtone.wav');
      initCustomAudio();

      if (customAudioEl) {
        customAudioEl.currentTime = 0;
        customAudioEl.volume = 1.0;
        const p = customAudioEl.play();
        if (p !== undefined) {
          p.catch(err => {
            console.warn('[RestaurantAlerts] Custom audio play error, falling back to synth:', err);
            playSynthesizedBell();
          });
        }
      } else {
        playSynthesizedBell();
      }

      // Vibration on supported mobile devices
      if ('vibrate' in navigator) {
        try {
          navigator.vibrate([500, 200, 500, 200, 800, 300, 1000]);
        } catch (e) {}
      }
    } catch (err) {
      console.error('[RestaurantAlerts] playRestaurantChime error:', err);
      playSynthesizedBell();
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
      initCustomAudio();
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

  // Show system desktop/mobile notification with custom sound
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
            sound: 'order_ringtone.wav',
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
        sound: 'order_ringtone.wav',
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

  console.log('[RestaurantAlerts] Engine initialized v4 with custom order_ringtone');
})();
