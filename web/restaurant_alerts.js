// Gelsin Restaurant Web Audio & Notification Engine
// Plays cheerful custom order_ringtone.wav directly on order arrival,
// manages Service Worker notifications with custom sound & vibration,
// guarantees background tab playback via primed HTML5 Audio,
// and maintains MediaSession background keep-alive.

(function() {
  let audioCtx = null;
  let isAudioUnlocked = false;
  let screenWakeLock = null;
  let blinkTimer = null;
  let originalTitle = document.title || 'Gelsin sargyt';
  let isBlinking = false;
  let keepAliveAudio = null;
  let isKeepAliveRunning = false;
  let customAudioEl = null;

  // 1. Register Service Worker for robust background notifications & PWA
  if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
      navigator.serviceWorker.register('firebase-messaging-sw.js?v=20261122_v1').then((reg) => {
        console.log('[RestaurantAlerts] Unified Service Worker registered:', reg.scope);
      }).catch((err) => {
        console.warn('[RestaurantAlerts] Unified SW failed, trying sw.js:', err);
        navigator.serviceWorker.register('sw.js?v=20261122_v1');
      });
    });
  }

  let orderAudioBuffer = null;
  let isBufferLoading = false;
  let orderRepeatTimer = null;

  // 2. Preload and decode user custom order ringtone for instant 0ms Web Audio playback
  function loadAndDecodeAudio() {
    if (orderAudioBuffer || isBufferLoading) return;
    isBufferLoading = true;
    try {
      fetch('order_ringtone.wav?v=20261122_v3')
        .then(res => res.arrayBuffer())
        .then(arrayBuffer => {
          const ctx = getAudioContext();
          if (ctx) {
            return ctx.decodeAudioData(arrayBuffer).then(decoded => {
              orderAudioBuffer = decoded;
              console.log('[RestaurantAlerts] order_ringtone.wav pre-decoded into AudioBuffer (Zero Latency Ready)');
            });
          }
        })
        .catch(err => {
          console.warn('[RestaurantAlerts] AudioBuffer decode warning:', err);
        })
        .finally(() => {
          isBufferLoading = false;
        });
    } catch (e) {
      isBufferLoading = false;
    }
  }

  function initCustomAudio() {
    loadAndDecodeAudio();
    if (!customAudioEl) {
      customAudioEl = document.getElementById('restaurantOrderAudio');
      if (!customAudioEl) {
        customAudioEl = document.createElement('audio');
        customAudioEl.id = 'restaurantOrderAudio';
        customAudioEl.src = 'order_ringtone.wav?v=20261122_v3';
        customAudioEl.preload = 'auto';
        customAudioEl.volume = 1.0;
        customAudioEl.setAttribute('playsinline', '');
        customAudioEl.setAttribute('webkit-playsinline', '');
        document.body.appendChild(customAudioEl);
      }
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

  // 4. Background Keep-Alive Audio (MediaSession keeps mobile/desktop tab awake in background)
  function enableBackgroundKeepAlive() {
    if (isKeepAliveRunning) return;
    try {
      if (!keepAliveAudio) {
        keepAliveAudio = document.getElementById('restaurantKeepAliveAudio');
        if (!keepAliveAudio) {
          keepAliveAudio = document.createElement('audio');
          keepAliveAudio.id = 'restaurantKeepAliveAudio';
          keepAliveAudio.src = 'keep_alive.wav?v=20261122_v1';
          keepAliveAudio.loop = true;
          keepAliveAudio.volume = 0.05;
          keepAliveAudio.setAttribute('playsinline', '');
          keepAliveAudio.setAttribute('webkit-playsinline', '');
          document.body.appendChild(keepAliveAudio);
        }
      }

      keepAliveAudio.play().then(() => {
        isKeepAliveRunning = true;
        console.log('[RestaurantAlerts] Background KeepAlive audio active via keep_alive.wav');
        if ('mediaSession' in navigator) {
          navigator.mediaSession.metadata = new MediaMetadata({
            title: 'Gelsin sargyt',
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
        console.log('[RestaurantAlerts] KeepAlive waiting for user gesture:', err.message);
      });
    } catch (err) {
      console.warn('[RestaurantAlerts] KeepAlive error:', err);
    }
  }
  window.enableBackgroundKeepAlive = enableBackgroundKeepAlive;

  // 5. Silent auto-unlock on first user gesture (Only runs once, NEVER plays ringtone)
  function unlockAudio() {
    if (isAudioUnlocked) return;
    isAudioUnlocked = true;

    initCustomAudio();
    stopOrderRepeat();

    const ctx = getAudioContext();
    if (ctx) {
      if (ctx.state === 'suspended') {
        ctx.resume().then(() => {
          console.log('[RestaurantAlerts] AudioContext unlocked & resumed');
          loadAndDecodeAudio();
        }).catch(err => {
          console.warn('[RestaurantAlerts] AudioContext resume error:', err);
        });
      } else if (ctx.state === 'running') {
        loadAndDecodeAudio();
      }
    }
    requestWakeLock();
    enableBackgroundKeepAlive();
  }

  function stopOrderRepeat() {
    if (orderRepeatTimer) {
      clearInterval(orderRepeatTimer);
      orderRepeatTimer = null;
    }
  }
  window.stopOrderRepeat = stopOrderRepeat;

  // Attach one-time global user interaction listeners (detaches automatically after first touch)
  const unlockEvents = ['pointerdown', 'touchstart', 'keydown'];
  unlockEvents.forEach(evt => {
    window.addEventListener(evt, unlockAudio, { once: true, passive: true });
  });

  // Synthesizer helper fallback (Sweet cheerful marimba / chime)
  function strikeSweetChime(ctx, freq, startTime, duration, masterGain) {
    const osc1 = ctx.createOscillator();
    const g1 = ctx.createGain();
    osc1.type = 'sine';
    osc1.frequency.setValueAtTime(freq, startTime);
    g1.gain.setValueAtTime(masterGain * 0.90, startTime);
    g1.gain.exponentialRampToValueAtTime(0.0001, startTime + duration);
    osc1.connect(g1);
    g1.connect(ctx.destination);
    osc1.start(startTime);
    osc1.stop(startTime + duration);

    const osc2 = ctx.createOscillator();
    const g2 = ctx.createGain();
    osc2.type = 'sine';
    osc2.frequency.setValueAtTime(freq * 2.0, startTime);
    g2.gain.setValueAtTime(masterGain * 0.20, startTime);
    g2.gain.exponentialRampToValueAtTime(0.0001, startTime + (duration * 0.5));
    osc2.connect(g2);
    g2.connect(ctx.destination);
    osc2.start(startTime);
    osc2.stop(startTime + duration);
  }

  function playSynthesizedBell() {
    try {
      const ctx = getAudioContext();
      if (!ctx) return;
      if (ctx.state === 'suspended') {
        ctx.resume().then(() => playSynthesizedBell()).catch(() => {});
        return;
      }
      const now = ctx.currentTime;
      // Phrase 1: Sweet upward bounce
      strikeSweetChime(ctx, 698.46, now + 0.00, 0.9, 0.70); // F5
      strikeSweetChime(ctx, 880.00, now + 0.20, 0.9, 0.75); // A5
      strikeSweetChime(ctx, 1046.50, now + 0.42, 1.1, 0.85); // C6
      strikeSweetChime(ctx, 1396.91, now + 0.68, 1.5, 0.95); // F6

      // Phrase 2: Ding - Dong!
      strikeSweetChime(ctx, 1396.91, now + 1.60, 1.0, 0.85); // F6
      strikeSweetChime(ctx, 1046.50, now + 1.95, 1.8, 0.95); // C6

      // Phrase 3: Cheerful sparkle
      strikeSweetChime(ctx, 880.00, now + 3.20, 0.8, 0.65); // A5
      strikeSweetChime(ctx, 1046.50, now + 3.42, 1.0, 0.75); // C6
      strikeSweetChime(ctx, 1396.91, now + 3.70, 1.8, 0.90); // F6
    } catch (e) {}
  }

  // Play single chime instance with multi-engine background-resilient cascade
  function playChimeOnce() {
    const isBackground = document.hidden || (document.visibilityState === 'hidden');
    const ctx = getAudioContext();
    let played = false;

    console.log('[RestaurantAlerts] playChimeOnce called. isBackground=' + isBackground + ', ctxState=' + (ctx ? ctx.state : 'null'));

    // 1. If tab is in BACKGROUND or AudioContext is not running:
    // ALWAYS play the primed HTML5 customAudioEl directly!
    // This outputs directly through the phone/desktop speakers even with screen locked!
    if (isBackground || !ctx || ctx.state !== 'running') {
      try {
        initCustomAudio();
        if (customAudioEl) {
          customAudioEl.currentTime = 0;
          customAudioEl.volume = 1.0;
          const p = customAudioEl.play();
          if (p !== undefined) {
            p.then(() => {
              played = true;
              console.log('[RestaurantAlerts] Background HTML5 audio successfully playing');
            }).catch(err => {
              console.warn('[RestaurantAlerts] Background customAudioEl play failed:', err);
              playSynthesizedBell();
            });
          } else {
            played = true;
          }
        }
      } catch (err) {
        console.warn('[RestaurantAlerts] Background audio execution error:', err);
      }
    } else {
      // 2. In foreground when AudioContext is running:
      if (orderAudioBuffer) {
        try {
          const src = ctx.createBufferSource();
          src.buffer = orderAudioBuffer;
          const gainNode = ctx.createGain();
          gainNode.gain.value = 1.0;
          src.connect(gainNode);
          gainNode.connect(ctx.destination);
          src.start(0);
          played = true;
          console.log('[RestaurantAlerts] Foreground Web Audio buffer played');
        } catch (err) {
          console.warn('[RestaurantAlerts] Buffer playback error:', err);
        }
      }

      if (!played) {
        initCustomAudio();
        if (customAudioEl) {
          customAudioEl.currentTime = 0;
          customAudioEl.volume = 1.0;
          customAudioEl.play().catch(() => playSynthesizedBell());
          played = true;
        }
      }
    }

    // 3. Vibration on supported mobile devices
    if ('vibrate' in navigator) {
      try {
        navigator.vibrate([500, 200, 500, 200, 800, 300, 1000]);
      } catch (e) {}
    }
  }

  // Play user custom order ringtone (order_ringtone.wav) with smart repeat
  window.playRestaurantChime = function() {
    try {
      console.log('[RestaurantAlerts] Playing cheerful custom order_ringtone.wav');
      playChimeOnce();

      // Start intermittent reminder ring every 10 seconds until user touches screen (up to 4 repeats)
      stopOrderRepeat();
      let repeatCount = 0;
      orderRepeatTimer = setInterval(() => {
        repeatCount++;
        if (repeatCount >= 4) {
          stopOrderRepeat();
          return;
        }
        console.log('[RestaurantAlerts] Reminder ring repetition #' + repeatCount);
        playChimeOnce();
      }, 10000);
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

      const notifTitle = title || '🔔 Täze Sargyt Geldi!';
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
    originalTitle = document.title || 'gelsin Restoran Paneli';
    let showAlt = true;
    const alertText = customText || '🔔 (1) TÄZE SARGYT GELDI!';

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

  console.log('[RestaurantAlerts] Engine initialized v5 with cheerful ringtone and robust background playback');
})();
