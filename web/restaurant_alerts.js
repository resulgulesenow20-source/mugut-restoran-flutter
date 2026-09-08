// mugtgelsin Restaurant Web Audio & Notification Engine
// Provides 100% offline, zero-network-dependent audio alerts and background notifications.

(function() {
  let audioCtx = null;
  let isAudioUnlocked = false;
  let screenWakeLock = null;
  let blinkTimer = null;
  let originalTitle = document.title || 'mugtgelsin Restoran Paneli';
  let isBlinking = false;

  // Initialize or return AudioContext
  function getAudioContext() {
    if (!audioCtx) {
      const AudioContextClass = window.AudioContext || window.webkitAudioContext;
      if (AudioContextClass) {
        audioCtx = new AudioContextClass();
      }
    }
    return audioCtx;
  }

  // Auto-unlock audio on any user gesture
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
  }

  // Attach global user interaction listeners
  const unlockEvents = ['click', 'touchstart', 'touchend', 'keydown', 'mousedown', 'pointerdown'];
  unlockEvents.forEach(evt => {
    window.addEventListener(evt, unlockAudio, { passive: true });
  });

  // Synthesizer helper for brass service bell
  function strikeBell(ctx, freq, startTime, duration, masterGain) {
    // 1. Fundamental chime
    const osc1 = ctx.createOscillator();
    const g1 = ctx.createGain();
    osc1.type = 'sine';
    osc1.frequency.setValueAtTime(freq, startTime);
    g1.gain.setValueAtTime(masterGain * 0.8, startTime);
    g1.gain.exponentialRampToValueAtTime(0.0001, startTime + duration);
    osc1.connect(g1);
    g1.connect(ctx.destination);
    osc1.start(startTime);
    osc1.stop(startTime + duration);

    // 2. Harmonic bell resonance (overtone at 2.76x)
    const osc2 = ctx.createOscillator();
    const g2 = ctx.createGain();
    osc2.type = 'triangle';
    osc2.frequency.setValueAtTime(freq * 2.76, startTime);
    g2.gain.setValueAtTime(masterGain * 0.35, startTime);
    g2.gain.exponentialRampToValueAtTime(0.0001, startTime + (duration * 0.65));
    osc2.connect(g2);
    g2.connect(ctx.destination);
    osc2.start(startTime);
    osc2.stop(startTime + duration);

    // 3. High metallic strike shimmer (overtone at 4.2x)
    const osc3 = ctx.createOscillator();
    const g3 = ctx.createGain();
    osc3.type = 'sine';
    osc3.frequency.setValueAtTime(freq * 4.2, startTime);
    g3.gain.setValueAtTime(masterGain * 0.25, startTime);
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
      strikeBell(ctx, 1046.50, now + 0.05, 0.7, 0.9); // C6
      strikeBell(ctx, 1318.51, now + 0.35, 0.8, 0.95); // E6
      strikeBell(ctx, 1567.98, now + 0.68, 1.4, 1.0);  // G6

      // Cycle 2: Repeat chime pattern after 1.5s so user can't miss it
      strikeBell(ctx, 1046.50, now + 1.55, 0.7, 0.9);
      strikeBell(ctx, 1318.51, now + 1.85, 0.8, 0.95);
      strikeBell(ctx, 1567.98, now + 2.18, 1.6, 1.0);

      // Cycle 3: Final loud alert chime after 3.2s
      strikeBell(ctx, 1318.51, now + 3.20, 0.8, 0.95);
      strikeBell(ctx, 1760.00, now + 3.50, 1.8, 1.0);  // A6

      // Vibration on supported mobile devices
      if ('vibrate' in navigator) {
        try {
          navigator.vibrate([400, 200, 400, 200, 600]);
        } catch (e) {}
      }
    } catch (err) {
      console.error('[RestaurantAlerts] playRestaurantChime error:', err);
    }
  };

  // Request browser desktop notification permission
  window.requestNotificationPermission = async function() {
    if (!('Notification' in window)) {
      console.warn('[RestaurantAlerts] Notification API not supported');
      return 'unsupported';
    }
    try {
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

  // Show system desktop/mobile notification
  window.showOrderNotification = function(title, body, orderId) {
    try {
      if (!('Notification' in window)) return;
      if (Notification.permission !== 'granted') {
        console.log('[RestaurantAlerts] Cannot show notification, permission is:', Notification.permission);
        return;
      }

      const options = {
        body: body || 'Täze sargyt geldi! Sargydy barlamak üçin basyň.',
        icon: 'icons/Icon-192.png',
        badge: 'icons/Icon-192.png',
        tag: orderId || ('order-' + Date.now()),
        renotify: true,
        requireInteraction: true, // Keep notification pinned on desktop until user interacts
        silent: false
      };

      const notif = new Notification(title || '🔔 Yeni Sipariş Geldi!', options);
      notif.onclick = function() {
        try {
          window.focus();
        } catch (e) {}
        this.close();
        if (window.onNotificationClicked) {
          window.onNotificationClicked(orderId);
        }
      };
    } catch (err) {
      console.error('[RestaurantAlerts] showOrderNotification error:', err);
    }
  };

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

  // Screen Wake Lock to prevent restaurant tablet/laptop from sleeping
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
    }
  });

  console.log('[RestaurantAlerts] Engine initialized');
})();
