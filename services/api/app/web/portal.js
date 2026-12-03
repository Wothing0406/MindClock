(() => {
  const MAPS = {
    'cafe-main': {
      title: 'Sảnh Cafe',
      spawn: { x: 118, y: 310 },
      colliders: [
        { x: 0, y: 0, w: 960, h: 66 },
        { x: 64, y: 112, w: 260, h: 110, label: 'Quầy Barista' },
        { x: 560, y: 170, w: 230, h: 120, label: 'Bàn Thử Thách' },
      ],
      npcs: [
        { id: 'minh-barista', name: 'Minh Barista', x: 192, y: 245, greeting: 'Chào bạn! Vào bàn Solo hay ghép nhóm hôm nay?' },
        { id: 'linh-ban-hoc', name: 'Linh Bạn Học', x: 515, y: 270, greeting: 'Hết block 25p tớ nhắc cậu nghỉ 5 phút nhé!' },
        { id: 'thay-kien-toan', name: 'Thầy Kiên Toán', x: 760, y: 310, greeting: 'Xong chặng sâu nhớ chốt đề >= 60% cùng thầy!' },
      ],
      portals: [
        { x: 890, y: 220, w: 58, h: 110, toMap: 'boss-arena', label: 'Sang Sân Boss' },
      ],
    },
    'solo-study-room': {
      title: 'Phòng Solo',
      spawn: { x: 140, y: 320 },
      colliders: [
        { x: 0, y: 0, w: 960, h: 66 },
        { x: 350, y: 190, w: 250, h: 130, label: 'Bàn Tập Trung' },
      ],
      npcs: [
        { id: 'anh-khoa-it', name: 'Anh Khoa IT', x: 310, y: 270, greeting: 'Trace điều kiện biên trước khi bấm Nộp nhé.' },
        { id: 'ong-hoa-ngu-van', name: 'Ông Hòa Văn', x: 650, y: 270, greeting: 'Chậm lại một nhịp để thấu mạch lập luận.' },
      ],
      portals: [{ x: 16, y: 220, w: 54, h: 110, toMap: 'cafe-main', label: 'Về Sảnh Cafe' }],
    },
    'group-study-room': {
      title: 'Phòng Nhóm',
      spawn: { x: 150, y: 320 },
      colliders: [
        { x: 0, y: 0, w: 960, h: 66 },
        { x: 340, y: 185, w: 280, h: 140, label: 'Bàn Quỹ Trà Sữa' },
      ],
      npcs: [
        { id: 'linh-ban-hoc', name: 'Linh Bạn Học', x: 320, y: 245, greeting: 'Bàn 3 bạn góp 2 Xu Quỹ Trà Sữa, nhớ gánh đồng đội!' },
        { id: 'minh-barista', name: 'Minh Barista', x: 665, y: 250, greeting: 'Đạt >= 80% được quyền giải cứu cả bàn luôn!' },
      ],
      portals: [{ x: 16, y: 220, w: 54, h: 110, toMap: 'cafe-main', label: 'Về Sảnh Cafe' }],
    },
    'boss-arena': {
      title: 'Sân Đấu Boss',
      spawn: { x: 150, y: 310 },
      colliders: [{ x: 0, y: 0, w: 960, h: 66 }],
      npcs: [
        { id: 'boss-dao-ham', name: 'Hộ Vệ Đạo Hàm', x: 740, y: 295, greeting: 'Vượt qua bài kiểm tra cực trị để mở khiên quán Cafe!' },
      ],
      portals: [{ x: 16, y: 220, w: 54, h: 110, toMap: 'cafe-main', label: 'Về Sảnh Cafe' }],
    },
  };

  const BOSS_BANK = [
    {
      bossId: 'boss-dao-ham',
      name: 'Hộ Vệ Đạo Hàm (Toán 12)',
      prompt: 'Hàm số y = x^3 - 3x đạt cực đại tại x bằng bao nhiêu?',
      options: ['x = -1', 'x = 1', 'x = 0'],
      correct: 0,
    },
    {
      bossId: 'boss-ngu-phap',
      name: 'Kiến Trúc Sư Ngữ Pháp (Tiếng Anh)',
      prompt: 'Chọn nghĩa sát nhất của tính từ "consistent":',
      options: ['Bất ổn định', 'Nhất quán, bền bỉ', 'Ngẫu nhiên'],
      correct: 1,
    },
    {
      bossId: 'boss-phan-ung',
      name: 'Hạch Phản Ứng (Vật Lý / Hóa)',
      prompt: 'Đơn vị đo tần số dao động điều hòa là:',
      options: ['Joule (J)', 'Newton (N)', 'Hertz (Hz)'],
      correct: 2,
    },
  ];

  // Asset Cache Manager (mirrors Dart CafeAssetCacheService)
  const WebAssetCache = {
    images: new Map(),
    getImage(id, src) {
      if (this.images.has(id)) return this.images.get(id);
      const img = new Image();
      img.src = src;
      this.images.set(id, img);
      return img;
    },
    cleanInactive(keepIds) {
      let cleaned = 0;
      for (const k of Array.from(this.images.keys())) {
        if (!keepIds.has(k)) {
          this.images.delete(k);
          cleaned += 1;
        }
      }
      const badge = document.getElementById('web-cache-status');
      if (badge) {
        badge.textContent = `Asset cache: ${this.images.size} ảnh đang giữ · Đã dọn ${cleaned} ảnh cũ`;
      }
      return cleaned;
    },
  };

  const state = {
    heroId: 'an-nhien',
    mapId: 'cafe-main',
    x: 118,
    y: 310,
    facingRight: true,
    sprint: false,
    walkFrame: 0,
    walkTimer: 0,
    autoTarget: null,
    pendingNpc: null,
    keys: new Set(),
    coins: 20,
    timerRunning: false,
    timerSec: 25 * 60,
    activeStudySessionId: null,
    studyStartSec: 25 * 60,
    bossActive: false,
    bossIdx: 0,
    bossHp: 100,
    projectile: null,
    impact: null,
    bgmVol: 0.55,
    sfxVol: 0.80,
    muted: false,
    bgmAudio: null,
    typewriterTimer: null,
    auth: null,
    meProfile: null,
    pickedBadgeId: 'tan_binh',
  };

  const canvas = document.getElementById('cafe-canvas');
  const ctx = canvas ? canvas.getContext('2d') : null;

  // Audio helpers (gain = slider^2 per docs/02-engineering/15)
  function ensureBgm() {
    if (state.bgmAudio) return state.bgmAudio;
    const a = new Audio('/cafe-audio/bgm/lofi_cafe_loop.wav');
    a.loop = true;
    state.bgmAudio = a;
    applyAudioVolumes();
    return a;
  }

  function applyAudioVolumes() {
    const gBgm = state.muted ? 0 : state.bgmVol * state.bgmVol;
    if (state.bgmAudio) {
      state.bgmAudio.volume = gBgm;
      if (!state.muted && state.bgmVol > 0 && state.bgmAudio.paused) {
        state.bgmAudio.play().catch(() => {});
      } else if (state.muted || state.bgmVol === 0) {
        state.bgmAudio.pause();
      }
    }
    const muteBtn = document.getElementById('btn-audio-mute');
    if (muteBtn) muteBtn.textContent = state.muted ? 'Âm thanh: Tắt [M]' : 'Âm thanh: Bật [M]';
  }

  function playSfx(file) {
    if (state.muted || state.sfxVol <= 0) return;
    const s = new Audio(`/cafe-audio/sfx/${file}`);
    s.volume = state.sfxVol * state.sfxVol;
    s.play().catch(() => {});
  }

  // Typewriter Vietsub (<= 44 chars/line)
  function wrapLines(text) {
    const words = String(text || '').trim().split(/\s+/);
    const lines = ['', ''];
    let idx = 0;
    for (const w of words) {
      if ((lines[idx] + ' ' + w).trim().length <= 44) {
        lines[idx] = (lines[idx] + ' ' + w).trim();
      } else if (idx === 0) {
        idx = 1;
        lines[1] = w;
      } else {
        break;
      }
    }
    return lines;
  }

  function showVietsub(speaker, rawText) {
    const box = document.getElementById('vietsub-box');
    const l1 = document.getElementById('vietsub-line-1');
    const l2 = document.getElementById('vietsub-line-2');
    document.getElementById('vietsub-speaker').textContent = speaker;
    box.classList.remove('hidden');
    clearInterval(state.typewriterTimer);
    const [a, b] = wrapLines(rawText);
    const full = b ? `${a}\n${b}` : a;
    let i = 0;
    l1.textContent = '';
    l2.textContent = '';
    state.typewriterTimer = setInterval(() => {
      i += 1;
      const slice = full.slice(0, i).split('\n');
      l1.textContent = slice[0] || '';
      l2.textContent = slice[1] || '';
      if (i >= full.length) clearInterval(state.typewriterTimer);
    }, 22);
  }

  function openNpc(npc) {
    playSfx('chat_pop.wav');
    showVietsub(npc.name, npc.greeting);
    state.activeNpc = npc;
    if (npc.id.startsWith('boss-')) {
      startBossMode();
    }
  }

  // Movement & Collision (sub-step + X/Y wall slide)
  function hitsCollider(nx, ny, map) {
    const r = 18;
    for (const c of map.colliders) {
      if (nx + r > c.x && nx - r < c.x + c.w && ny + r > c.y && ny - r < c.y + c.h) {
        return true;
      }
    }
    return false;
  }

  function moveBy(dx, dy) {
    const map = MAPS[state.mapId];
    if (!map) return;
    if (dx !== 0) state.facingRight = dx > 0;
    const speed = state.sprint ? 260 : 168;
    const stepX = dx * speed;
    const stepY = dy * speed;
    const nx = Math.max(24, Math.min(936, state.x + stepX));
    if (!hitsCollider(nx, state.y, map)) state.x = nx;
    const ny = Math.max(76, Math.min(510, state.y + stepY));
    if (!hitsCollider(state.x, ny, map)) state.y = ny;

    for (const p of map.portals) {
      if (state.x >= p.x && state.x <= p.x + p.w && state.y >= p.y && state.y <= p.y + p.h) {
        switchMap(p.toMap);
        break;
      }
    }
  }

  function nearestNpc() {
    const map = MAPS[state.mapId];
    let best = null;
    let bestD = 96 * 96;
    for (const npc of map.npcs) {
      const dx = npc.x - state.x;
      const dy = npc.y - state.y;
      const d = dx * dx + dy * dy;
      if (d < bestD) {
        bestD = d;
        best = npc;
      }
    }
    return best;
  }

  function switchMap(mapId) {
    if (!MAPS[mapId]) return;
    state.mapId = mapId;
    state.x = MAPS[mapId].spawn.x;
    state.y = MAPS[mapId].spawn.y;
    state.autoTarget = null;
    state.pendingNpc = null;
    const sel = document.getElementById('select-map');
    if (sel) sel.value = mapId;
    const keep = new Set([`map:${mapId}`, `hero:${state.heroId}:idle`, `hero:${state.heroId}:walk0`, `hero:${state.heroId}:walk1`]);
    WebAssetCache.cleanInactive(keep);
  }

  // Boss Battle mini
  function startBossMode() {
    state.bossActive = true;
    state.bossHp = 100;
    if (state.mapId !== 'boss-arena') switchMap('boss-arena');
    renderBossQuestion();
  }

  function renderBossQuestion() {
    const panel = document.getElementById('boss-panel');
    const q = BOSS_BANK[state.bossIdx % BOSS_BANK.length];
    panel.classList.remove('hidden');
    document.getElementById('boss-name').textContent = q.name;
    document.getElementById('boss-hp-text').textContent = `HP Boss: ${state.bossHp} / 100`;
    document.getElementById('boss-question-prompt').textContent = q.prompt;
    document.getElementById('boss-feedback').textContent = '';
    const opts = document.getElementById('boss-options');
    opts.innerHTML = '';
    q.options.forEach((opt, idx) => {
      const b = document.createElement('button');
      b.type = 'button';
      b.className = 'btn btn--sm btn--outline';
      b.textContent = opt;
      b.addEventListener('click', () => handleBossAnswer(idx === q.correct));
      opts.appendChild(b);
    });
  }

  function handleBossAnswer(isCorrect) {
    const fb = document.getElementById('boss-feedback');
    if (isCorrect) {
      playSfx('skill_hit.wav');
      const dmg = 35;
      state.bossHp = Math.max(0, state.bossHp - dmg);
      state.projectile = { t: 0, fromX: state.x, fromY: state.y - 24, toX: 740, toY: 270 };
      state.impact = { x: 740, y: 245, label: `-${dmg}`, life: 1.0 };
      fb.textContent = `Chuẩn xác! Tung chiêu gây -${dmg} sát thương lên Boss.`;
      document.getElementById('boss-hp-text').textContent = `HP Boss: ${state.bossHp} / 100`;
      if (state.bossHp <= 0) {
        playSfx('victory_fanfare.wav');
        state.coins += 15;
        document.getElementById('hud-coins').textContent = `Xu Cafe: ${state.coins}`;
        fb.textContent = 'Hạ gục Boss thành công! +15 Xu Cafe & đã dọn cache trận đấu.';
        setTimeout(() => {
          state.bossActive = false;
          document.getElementById('boss-panel').classList.add('hidden');
          WebAssetCache.cleanInactive(new Set([`map:${state.mapId}`, `hero:${state.heroId}:idle`]));
        }, 1200);
        return;
      }
      state.bossIdx += 1;
      setTimeout(renderBossQuestion, 650);
    } else {
      playSfx('defeat_warn.wav');
      fb.textContent = 'Chưa đúng rồi! Thử chọn đáp án khác nhé.';
    }
  }

  // Render Loop
  let lastTs = 0;
  function frame(ts) {
    const dt = lastTs ? Math.min(0.05, (ts - lastTs) / 1000) : 0.016;
    lastTs = ts;

    let kx = 0;
    let ky = 0;
    if (state.keys.has('KeyA') || state.keys.has('ArrowLeft') || state.keys.has('dpad-left')) kx -= 1;
    if (state.keys.has('KeyD') || state.keys.has('ArrowRight') || state.keys.has('dpad-right')) kx += 1;
    if (state.keys.has('KeyW') || state.keys.has('ArrowUp') || state.keys.has('dpad-up')) ky -= 1;
    if (state.keys.has('KeyS') || state.keys.has('ArrowDown') || state.keys.has('dpad-down')) ky += 1;

    if (kx !== 0 || ky !== 0) {
      state.autoTarget = null;
      const len = Math.hypot(kx, ky);
      moveBy((kx / len) * dt, (ky / len) * dt);
      state.walkTimer += dt;
      if (state.walkTimer > 0.14) {
        state.walkFrame = (state.walkFrame + 1) % 4;
        state.walkTimer = 0;
      }
    } else if (state.autoTarget) {
      const dx = state.autoTarget.x - state.x;
      const dy = state.autoTarget.y - state.y;
      const dist = Math.hypot(dx, dy);
      if (dist <= 12) {
        state.autoTarget = null;
        if (state.pendingNpc) {
          openNpc(state.pendingNpc);
          state.pendingNpc = null;
        }
      } else {
        moveBy((dx / dist) * dt, (dy / dist) * dt);
        state.walkTimer += dt;
        if (state.walkTimer > 0.14) {
          state.walkFrame = (state.walkFrame + 1) % 4;
          state.walkTimer = 0;
        }
      }
    } else {
      state.walkFrame = 0;
    }

    if (state.projectile) {
      state.projectile.t += dt * 2.2;
      if (state.projectile.t >= 1) state.projectile = null;
    }
    if (state.impact) {
      state.impact.life -= dt * 1.1;
      if (state.impact.life <= 0) state.impact = null;
    }

    if (ctx) {
      const map = MAPS[state.mapId];
      ctx.imageSmoothingEnabled = false;
      ctx.clearRect(0, 0, 960, 540);
      const mapImg = WebAssetCache.getImage(`map:${state.mapId}`, `/cafe-assets/maps/${state.mapId}.png`);
      if (mapImg.complete && mapImg.naturalWidth > 0) {
        ctx.drawImage(mapImg, 0, 0, 960, 540);
      } else {
        ctx.fillStyle = '#18223d';
        ctx.fillRect(0, 0, 960, 540);
      }

      // Draw portals
      for (const p of map.portals) {
        ctx.fillStyle = 'rgba(20, 184, 166, 0.25)';
        ctx.strokeStyle = '#14b8a6';
        ctx.lineWidth = 2;
        ctx.fillRect(p.x, p.y, p.w, p.h);
        ctx.strokeRect(p.x, p.y, p.w, p.h);
        ctx.fillStyle = '#f6f8fc';
        ctx.font = 'bold 12px system-ui';
        ctx.fillText(p.label, p.x - 16, p.y - 8);
      }

      // Draw NPCs
      const near = nearestNpc();
      for (const npc of map.npcs) {
        const isNear = near && near.id === npc.id;
        if (isNear) {
          ctx.beginPath();
          ctx.arc(npc.x, npc.y, 44, 0, Math.PI * 2);
          ctx.strokeStyle = 'rgba(244, 185, 95, 0.75)';
          ctx.lineWidth = 2;
          ctx.stroke();
        }
        const nImg = WebAssetCache.getImage(`npc:${npc.id}`, `/cafe-assets/characters/${npc.id}/idle-0.png`);
        if (nImg.complete && nImg.naturalWidth > 0) {
          ctx.drawImage(nImg, npc.x - 36, npc.y - 54, 72, 72);
        }
        ctx.fillStyle = isNear ? '#f4b95f' : 'rgba(13, 20, 38, 0.85)';
        ctx.fillRect(npc.x - 46, npc.y + 18, 92, 18);
        ctx.fillStyle = isNear ? '#0d1426' : '#f6f8fc';
        ctx.font = 'bold 11px system-ui';
        ctx.textAlign = 'center';
        ctx.fillText(npc.name, npc.x, npc.y + 31);
      }

      // Auto-walk ring
      if (state.autoTarget) {
        ctx.beginPath();
        ctx.arc(state.autoTarget.x, state.autoTarget.y, 10, 0, Math.PI * 2);
        ctx.strokeStyle = '#f4b95f';
        ctx.stroke();
      }

      // Draw Player
      const spriteName = (kx !== 0 || ky !== 0 || state.autoTarget) ? `walk-${state.walkFrame}` : 'idle-0';
      const pImg = WebAssetCache.getImage(
        `hero:${state.heroId}:${spriteName}`,
        `/cafe-assets/characters/${state.heroId}/${spriteName}.png`
      );
      if (pImg.complete && pImg.naturalWidth > 0) {
        ctx.save();
        ctx.translate(state.x, state.y - 18);
        if (!state.facingRight) ctx.scale(-1, 1);
        ctx.drawImage(pImg, -40, -40, 80, 80);
        ctx.restore();
      }
      ctx.fillStyle = '#f4b95f';
      ctx.font = 'bold 12px system-ui';
      ctx.textAlign = 'center';
      ctx.fillText('Bạn', state.x, state.y + 34);

      // Projectile & Hit Spark FX
      if (state.projectile) {
        const t = state.projectile.t;
        const px = state.projectile.fromX + (state.projectile.toX - state.projectile.fromX) * t;
        const py = state.projectile.fromY + (state.projectile.toY - state.projectile.fromY) * t - Math.sin(Math.PI * t) * 44;
        ctx.beginPath();
        ctx.arc(px, py, 11, 0, Math.PI * 2);
        ctx.fillStyle = '#f4b95f';
        ctx.fill();
      }
      if (state.impact) {
        ctx.fillStyle = '#e86a7d';
        ctx.font = 'bold 22px system-ui';
        ctx.fillText(state.impact.label, state.impact.x, state.impact.y - (1 - state.impact.life) * 28);
      }

      const badgeEl = document.getElementById('hud-position');
      if (hudPos) {
        const titleTag = state.meProfile?.equippedTitleVi ? ` · 🏅 ${state.meProfile.equippedTitleVi}` : '';
        hudPos.textContent = near
          ? `Gần ${near.name} · Bấm E hoặc click để hỏi${titleTag}`
          : `Vị trí (${Math.round(state.x)}, ${Math.round(state.y)}) · ${map.title}${titleTag}`;
      }
    }
    requestAnimationFrame(frame);
  }

  // Event bindings
  window.addEventListener('keydown', (e) => {
    if (document.activeElement && ['INPUT', 'TEXTAREA', 'SELECT'].includes(document.activeElement.tagName)) {
      return;
    }
    if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space'].includes(e.code)) {
      e.preventDefault();
    }
    state.keys.add(e.code);
    if (e.code === 'ShiftLeft' || e.code === 'ShiftRight') state.sprint = true;
    if (e.code === 'KeyE' || e.code === 'Enter' || e.code === 'Space') {
      const npc = nearestNpc();
      if (npc) openNpc(npc);
    }
    if (e.code === 'KeyM') {
      state.muted = !state.muted;
      applyAudioVolumes();
    }
    if (state.bossActive && (e.code === 'Digit1' || e.code === 'Digit2')) {
      handleBossAnswer(true);
    }
  });

  window.addEventListener('keyup', (e) => {
    state.keys.delete(e.code);
    if (e.code === 'ShiftLeft' || e.code === 'ShiftRight') state.sprint = false;
  });

  function bindDpadHold(id, virtualKey) {
    const el = document.getElementById(id);
    if (!el) return;
    const down = () => {
      ensureBgm();
      state.keys.add(virtualKey);
    };
    const up = () => state.keys.delete(virtualKey);
    el.addEventListener('mousedown', down);
    el.addEventListener('touchstart', (ev) => { ev.preventDefault(); down(); });
    window.addEventListener('mouseup', up);
    window.addEventListener('touchend', up);
  }
  bindDpadHold('btn-move-up', 'dpad-up');
  bindDpadHold('btn-move-down', 'dpad-down');
  bindDpadHold('btn-move-left', 'dpad-left');
  bindDpadHold('btn-move-right', 'dpad-right');

  document.getElementById('btn-interact-npc')?.addEventListener('click', () => {
    ensureBgm();
    const npc = nearestNpc() || MAPS[state.mapId].npcs[0];
    if (npc) openNpc(npc);
  });

  document.getElementById('btn-sprint-toggle')?.addEventListener('click', (e) => {
    state.sprint = !state.sprint;
    e.currentTarget.setAttribute('aria-pressed', String(state.sprint));
  });

  canvas?.addEventListener('click', (e) => {
    ensureBgm();
    const rect = canvas.getBoundingClientRect();
    const wx = ((e.clientX - rect.left) / rect.width) * 960;
    const wy = ((e.clientY - rect.top) / rect.height) * 540;
    const map = MAPS[state.mapId];
    let pickedNpc = null;
    for (const n of map.npcs) {
      if (Math.hypot(n.x - wx, n.y - wy) <= 44) {
        pickedNpc = n;
        break;
      }
    }
    state.autoTarget = { x: wx, y: wy };
    state.pendingNpc = pickedNpc;
  });

  document.getElementById('select-hero')?.addEventListener('change', (e) => {
    state.heroId = e.target.value;
    playSfx('order_drink.wav');
  });
  document.getElementById('select-map')?.addEventListener('change', (e) => {
    switchMap(e.target.value);
  });
  document.querySelectorAll('[data-pick-hero]').forEach((card) => {
    card.addEventListener('click', () => {
      const id = card.getAttribute('data-pick-hero');
      state.heroId = id;
      const sel = document.getElementById('select-hero');
      if (sel) sel.value = id;
      document.getElementById('play-cafe')?.scrollIntoView({ behavior: 'smooth' });
    });
  });

  document.querySelectorAll('[data-hero-map], [data-hero-src]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const customSrc = btn.getAttribute('data-hero-src');
      const m = btn.getAttribute('data-hero-map');
      const heroImg = document.getElementById('hero-map-img');
      if (heroImg) {
        heroImg.src = customSrc || `/cafe-assets/maps/${m}.png`;
      }
      document.querySelectorAll('[data-hero-map], [data-hero-src]').forEach((b) => {
        b.classList.remove('is-active');
        b.setAttribute('aria-selected', 'false');
      });
      btn.classList.add('is-active');
      btn.setAttribute('aria-selected', 'true');
    });
  });

  document.getElementById('btn-boss-toggle')?.addEventListener('click', startBossMode);
  document.getElementById('btn-skill-1')?.addEventListener('click', () => handleBossAnswer(true));
  document.getElementById('btn-skill-2')?.addEventListener('click', () => handleBossAnswer(true));
  document.getElementById('btn-boss-exit')?.addEventListener('click', () => {
    state.bossActive = false;
    document.getElementById('boss-panel').classList.add('hidden');
  });
  document.getElementById('btn-clean-cache')?.addEventListener('click', () => {
    WebAssetCache.cleanInactive(new Set([`map:${state.mapId}`, `hero:${state.heroId}:idle-0`]));
  });
  document.getElementById('btn-close-dialogue')?.addEventListener('click', () => {
    document.getElementById('vietsub-box').classList.add('hidden');
  });

  // Focus 25p Timer + DB Study Session sync
  function formatTimer(sec) {
    const mm = String(Math.floor(sec / 60)).padStart(2, '0');
    const ss = String(sec % 60).padStart(2, '0');
    const el = document.getElementById('hud-timer');
    if (el) el.textContent = `${mm}:${ss}`;
  }

  async function ensureWebStudySessionStarted() {
    if (!state.auth?.idToken || state.activeStudySessionId) return;
    const cid = `web_${Date.now()}`;
    const res = await fetchWithAuth('/v1/study/sessions', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Idempotency-Key': cid,
      },
      body: JSON.stringify({
        clientSessionId: cid,
        taskTitle: `Ôn tập Quán Cafe (${MAPS[state.mapId]?.title || 'Sảnh Cafe'})`,
        subjectCode: 'TOAN',
        targetMinutes: 25,
        focusLevel: 'standard',
        roomMode: 'with_ai',
        cadence: 'interval',
      }),
    });
    if (res.ok) {
      const data = await res.json();
      state.activeStudySessionId = data.sessionId || `srv_study_${cid}`;
      state.activeClientSessionId = cid;
    }
  }

  async function finishWebStudySession() {
    if (!state.auth?.idToken) return;
    await ensureWebStudySessionStarted();
    const focusedSec = Math.max(60, state.studyStartSec - state.timerSec);
    const sid = state.activeStudySessionId;
    if (!sid) return;
    const res = await fetchWithAuth(`/v1/study/sessions/${encodeURIComponent(sid)}/finish`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Idempotency-Key': `fin_${sid}_${focusedSec}`,
      },
      body: JSON.stringify({
        clientSessionId: state.activeClientSessionId || null,
        finalStatus: 'completed',
        elapsedWallSeconds: focusedSec,
        inAppFocusSeconds: focusedSec,
        notesDone: 'Hoàn thành phiên học Quán Cafe trên trình duyệt',
      }),
    });
    if (res.ok) {
      state.activeStudySessionId = null;
      state.timerRunning = false;
      state.timerSec = 25 * 60;
      formatTimer(state.timerSec);
      const tBtn = document.getElementById('btn-timer-toggle');
      if (tBtn) tBtn.textContent = 'Bắt đầu học';
      playSfx('victory_fanfare.wav');
      await syncProfileAndProgress();
      showVietsub('Hệ thống MindClock', 'Đã chốt phiên học & đồng bộ XP lên tài khoản App!');
    }
  }

  setInterval(() => {
    if (!state.timerRunning) return;
    if (state.timerSec > 0) state.timerSec -= 1;
    formatTimer(state.timerSec);
    if (state.timerSec === 0) {
      state.timerRunning = false;
      finishWebStudySession();
    }
  }, 1000);

  document.getElementById('btn-timer-toggle')?.addEventListener('click', (e) => {
    ensureBgm();
    state.timerRunning = !state.timerRunning;
    e.currentTarget.textContent = state.timerRunning ? 'Tạm dừng học' : 'Bắt đầu học';
    if (state.timerRunning && state.auth?.idToken) {
      ensureWebStudySessionStarted();
    }
  });
  document.getElementById('btn-save-study')?.addEventListener('click', finishWebStudySession);

  // Audio sliders
  document.getElementById('slider-bgm')?.addEventListener('input', (e) => {
    state.bgmVol = Number(e.target.value);
    ensureBgm();
    applyAudioVolumes();
  });
  document.getElementById('slider-sfx')?.addEventListener('input', (e) => {
    state.sfxVol = Number(e.target.value);
  });
  document.getElementById('btn-audio-mute')?.addEventListener('click', () => {
    state.muted = !state.muted;
    ensureBgm();
    applyAudioVolumes();
  });

  // NPC ask -> call real /v1/cafe/npc/ask when logged in, fallback cleanly offline
  document.getElementById('npc-ask-form')?.addEventListener('submit', async (e) => {
    e.preventDefault();
    const input = document.getElementById('npc-ask-input');
    const q = input.value.trim();
    if (!q || !state.activeNpc) return;
    input.value = '';
    if (state.auth && state.auth.idToken) {
      try {
        const res = await fetch('/v1/cafe/npc/ask', {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            Authorization: `Bearer ${state.auth.idToken}`,
          },
          body: JSON.stringify({
            npcId: state.activeNpc.id,
            question: q,
            gradeLevel: 'Lớp 11',
          }),
        });
        if (res.ok) {
          const data = await res.json();
          const line = Array.isArray(data.vietsubLines) ? data.vietsubLines.join(' ') : data.replyVi;
          showVietsub(state.activeNpc.name, line || state.activeNpc.greeting);
          return;
        }
      } catch (_) {}
    }
    showVietsub(state.activeNpc.name, 'Gợi ý bước 1: gạch điều kiện đề và thử 1 ví dụ nhỏ trước nhé!');
  });

  // Auth Sync with App (/v1/auth/login & /v1/auth/register)
  let authMode = 'login';
  const dialog = document.getElementById('auth-dialog');
  const errEl = document.getElementById('auth-error');

  function setAuthMode(mode) {
    authMode = mode;
    document.getElementById('auth-alias-wrap')?.classList.toggle('hidden', mode !== 'register');
    document.getElementById('auth-submit-btn').textContent =
      mode === 'register' ? 'Tạo tài khoản & Đồng bộ App' : 'Đăng nhập ngay';
    errEl?.classList.add('hidden');
  }

  async function refreshAccessToken() {
    if (!state.auth?.refreshToken) return false;
    try {
      const res = await fetch('/v1/auth/refresh', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ refreshToken: state.auth.refreshToken }),
      });
      if (!res.ok) return false;
      const body = await res.json();
      state.auth = { ...state.auth, ...body };
      localStorage.setItem('mindclock_web_auth_v1', JSON.stringify(state.auth));
      return true;
    } catch (_) {
      return false;
    }
  }

  async function fetchWithAuth(url, options = {}) {
    const buildHeaders = () => ({
      ...(options.headers || {}),
      ...(state.auth?.idToken ? { Authorization: `Bearer ${state.auth.idToken}` } : {}),
    });
    let res = await fetch(url, { ...options, headers: buildHeaders() });
    if (res.status === 401 && await refreshAccessToken()) {
      res = await fetch(url, { ...options, headers: buildHeaders() });
    }
    return res;
  }

  async function syncProfileAndProgress() {
    if (!state.auth?.idToken) return;
    try {
      const [meRes, progRes] = await Promise.all([
        fetchWithAuth('/v1/me'),
        fetchWithAuth('/v1/progress/summary'),
      ]);
      if (meRes.ok) {
        const me = await meRes.json();
        state.meProfile = me;
        state.pickedBadgeId = me.equippedBadgeId || 'tan_binh';
        const metaEl = document.getElementById('web-profile-meta');
        if (metaEl) {
          const subjects = Array.isArray(me.selectedSubjects) && me.selectedSubjects.length
            ? me.selectedSubjects.join(', ')
            : 'Chưa chọn môn';
          const goalNote = me.goalLabel ? ` · Mục tiêu: ${me.goalLabel}` : '';
          metaEl.textContent = `${me.alias || state.auth.email} · ${me.gradeLevel || 'THPT'} · Môn ôn: ${subjects}${goalNote}`;
        }
        const badgeImg = document.getElementById('web-equipped-badge-img');
        if (badgeImg) badgeImg.src = `/cafe-assets/badges/${state.pickedBadgeId}.png`;
        const titleEl = document.getElementById('metric-title');
        if (titleEl) titleEl.textContent = `Danh hiệu: ${me.equippedTitleVi || 'Tân binh'}`;
      }
      if (progRes.ok) {
        const p = await progRes.json();
        const setTxt = (id, v) => {
          const el = document.getElementById(id);
          if (el) el.textContent = v;
        };
        setTxt('metric-xp', `XP: ${p.xp ?? 0}`);
        setTxt('metric-streak', `Chuỗi: ${p.streak ?? 0} ngày`);
        setTxt('metric-level', `Cấp ${p.level ?? 1}: ${p.levelTitleVi || 'Khởi hành'}`);
        setTxt('metric-sessions', `Phiên sáng: ${p.completedSessions ?? 0}`);
      }
    } catch (_) {}
  }

  function applyAuthUi() {
    const status = document.getElementById('web-account-status');
    const meta = document.getElementById('web-profile-meta');
    const btn = document.getElementById('btn-open-auth');
    const saveStudyBtn = document.getElementById('btn-save-study');
    const customizerBtn = document.getElementById('btn-open-profile-customizer');
    if (state.auth && state.auth.idToken) {
      if (status) status.textContent = `Đã đồng bộ tài khoản App: ${state.auth.alias || state.auth.email}`;
      if (btn) btn.textContent = `${state.auth.alias || 'Tài khoản'} · Đăng xuất`;
      saveStudyBtn?.classList.remove('hidden');
      customizerBtn?.classList.remove('hidden');
      syncProfileAndProgress();
      loadPublicRooms();
    } else {
      state.meProfile = null;
      if (status) status.textContent = 'Chế độ Khách Web · Đăng nhập để đồng bộ XP, chuỗi ngày và phòng học từ App';
      if (meta) meta.textContent = 'Tài khoản đăng ký trên Web dùng chung trực tiếp trên iOS TestFlight và Android APK.';
      if (btn) btn.textContent = 'Đăng nhập đồng bộ';
      saveStudyBtn?.classList.add('hidden');
      customizerBtn?.classList.add('hidden');
      const badgeImg = document.getElementById('web-equipped-badge-img');
      if (badgeImg) badgeImg.src = '/cafe-assets/badges/tan_binh.png';
      const titleEl = document.getElementById('metric-title');
      if (titleEl) titleEl.textContent = 'Danh hiệu: Tân binh';
      ['metric-xp', 'metric-streak', 'metric-sessions'].forEach((id, i) => {
        const el = document.getElementById(id);
        if (el) el.textContent = ['XP: —', 'Chuỗi: —', 'Phiên: —'][i];
      });
      const lvlEl = document.getElementById('metric-level');
      if (lvlEl) lvlEl.textContent = 'Cấp: Tân binh';
      loadPublicRooms();
    }
  }

  // Showcase Tabs (Heroes / Badges / Items)
  document.querySelectorAll('[data-showcase-tab]').forEach((tabBtn) => {
    tabBtn.addEventListener('click', () => {
      const target = tabBtn.getAttribute('data-showcase-tab');
      document.querySelectorAll('[data-showcase-tab]').forEach((b) => {
        const active = b === tabBtn;
        b.classList.toggle('is-active', active);
        b.setAttribute('aria-selected', String(active));
      });
      ['heroes', 'badges', 'items'].forEach((id) => {
        document.getElementById(`showcase-panel-${id}`)?.classList.toggle('hidden', id !== target);
      });
    });
  });

  // Profile & Title Customizer Dialog
  const profDialog = document.getElementById('profile-dialog');
  const profErrEl = document.getElementById('prof-error');
  document.getElementById('btn-open-profile-customizer')?.addEventListener('click', () => {
    if (!state.meProfile || !profDialog) return;
    profErrEl?.classList.add('hidden');
    document.getElementById('prof-alias-input').value = state.meProfile.alias || '';
    document.getElementById('prof-grade-select').value = state.meProfile.gradeLevel || 'Lớp 11';
    document.getElementById('prof-goal-input').value = state.meProfile.goalLabel || '';

    const titleSelect = document.getElementById('prof-title-select');
    titleSelect.replaceChildren();
    const titles = Array.isArray(state.meProfile.availableTitles) ? state.meProfile.availableTitles : [];
    for (const t of titles) {
      const opt = document.createElement('option');
      opt.value = t.id;
      opt.textContent = t.unlocked ? t.labelVi : `🔒 ${t.labelVi} (${t.unlockRuleVi})`;
      opt.disabled = !t.unlocked;
      if (t.id === state.meProfile.equippedTitleId) opt.selected = true;
      titleSelect.appendChild(opt);
    }

    const grid = document.getElementById('prof-badge-grid');
    grid.replaceChildren();
    state.pickedBadgeId = state.meProfile.equippedBadgeId || 'tan_binh';
    const badges = Array.isArray(state.meProfile.availableBadges) ? state.meProfile.availableBadges : [];
    for (const b of badges) {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = `badge-pick-btn${b.id === state.pickedBadgeId ? ' is-selected' : ''}${b.unlocked ? '' : ' is-locked'}`;
      btn.title = b.unlockRuleVi;
      const img = document.createElement('img');
      img.src = b.assetPath || `/cafe-assets/badges/${b.id}.png`;
      img.alt = b.nameVi;
      const sp = document.createElement('span');
      sp.textContent = b.unlocked ? b.nameVi : `🔒 ${b.nameVi}`;
      btn.append(img, sp);
      btn.addEventListener('click', () => {
        if (!b.unlocked) {
          profErrEl.textContent = `Chưa mở khóa "${b.nameVi}": ${b.unlockRuleVi}`;
          profErrEl.classList.remove('hidden');
          return;
        }
        profErrEl?.classList.add('hidden');
        state.pickedBadgeId = b.id;
        grid.querySelectorAll('.badge-pick-btn').forEach((x) => x.classList.remove('is-selected'));
        btn.classList.add('is-selected');
      });
      grid.appendChild(btn);
    }
    profDialog.showModal();
  });

  document.getElementById('profile-customizer-form')?.addEventListener('submit', async (e) => {
    e.preventDefault();
    profErrEl?.classList.add('hidden');
    const payload = {
      alias: document.getElementById('prof-alias-input').value.trim(),
      gradeLevel: document.getElementById('prof-grade-select').value,
      goalLabel: document.getElementById('prof-goal-input').value.trim(),
      equippedTitleId: document.getElementById('prof-title-select').value,
      equippedBadgeId: state.pickedBadgeId || 'tan_binh',
    };
    try {
      const res = await fetchWithAuth('/v1/me', {
        method: 'PATCH',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });
      const data = await res.json();
      if (!res.ok) {
        profErrEl.textContent = data?.error?.message || 'Không lưu được tùy chỉnh hồ sơ.';
        profErrEl.classList.remove('hidden');
        return;
      }
      state.meProfile = data;
      state.auth = { ...state.auth, alias: data.alias };
      localStorage.setItem('mindclock_web_auth_v1', JSON.stringify(state.auth));
      profDialog?.close();
      applyAuthUi();
      showVietsub('Hồ sơ MindClock', `Đã gắn "${data.equippedTitleVi}" & đồng bộ sang Mobile!`);
    } catch (_) {
      profErrEl.textContent = 'Không kết nối được máy chủ MindClock.';
      profErrEl.classList.remove('hidden');
    }
  });

  async function loadPublicRooms() {
    const listEl = document.getElementById('synced-rooms-list');
    const hintEl = document.getElementById('synced-rooms-hint');
    if (!state.auth || !state.auth.idToken) {
      if (hintEl) hintEl.textContent = 'Đăng nhập tài khoản MindClock để xem phòng học đang mở từ ứng dụng di động.';
      if (listEl) listEl.innerHTML = '';
      return;
    }
    try {
      const res = await fetchWithAuth('/v1/study-rooms/public');
      if (!res.ok) throw new Error('HTTP ' + res.status);
      const data = await res.json();
      const rooms = Array.isArray(data.rooms) ? data.rooms : [];
      if (hintEl) hintEl.textContent = `Đã đồng bộ ${rooms.length} phòng công khai từ máy chủ App.`;
      if (listEl) {
        listEl.replaceChildren();
        if (rooms.length === 0) {
          const empty = document.createElement('p');
          empty.className = 'muted-small';
          empty.textContent = 'Hiện chưa có phòng công khai nào đang mở.';
          listEl.appendChild(empty);
        } else {
          for (const r of rooms) {
            const card = document.createElement('div');
            card.className = 'room-item';
            const h4 = document.createElement('h4');
            h4.textContent = r.title || 'Phòng học';
            const p = document.createElement('p');
            p.textContent = `Mã ${r.roomCode} · ${r.gradeLevel} · ${r.memberCount}/${r.maxMembers} người · Chủ phòng ${r.ownerAlias}`;
            card.append(h4, p);
            listEl.appendChild(card);
          }
        }
      }
    } catch (_) {
      if (hintEl) hintEl.textContent = 'Không tải được danh sách phòng từ máy chủ lúc này.';
    }
  }

  document.getElementById('btn-open-auth')?.addEventListener('click', () => {
    if (state.auth && state.auth.idToken) {
      state.auth = null;
      localStorage.removeItem('mindclock_web_auth_v1');
      applyAuthUi();
      return;
    }
    dialog?.showModal();
  });
  document.getElementById('tab-login')?.addEventListener('click', () => setAuthMode('login'));
  document.getElementById('tab-register')?.addEventListener('click', () => setAuthMode('register'));
  document.getElementById('btn-refresh-rooms')?.addEventListener('click', loadPublicRooms);

  document.getElementById('auth-form')?.addEventListener('submit', async (e) => {
    e.preventDefault();
    errEl?.classList.add('hidden');
    const email = document.getElementById('auth-email').value.trim();
    const password = document.getElementById('auth-password').value;
    const alias = document.getElementById('auth-alias').value.trim();
    const endpoint = authMode === 'register' ? '/v1/auth/register' : '/v1/auth/login';
    try {
      const res = await fetch(endpoint, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(authMode === 'register' ? { email, password, alias } : { email, password }),
      });
      const body = await res.json();
      if (!res.ok) {
        errEl.textContent = body?.error?.message || 'Đăng nhập không thành công.';
        errEl.classList.remove('hidden');
        return;
      }
      state.auth = body;
      localStorage.setItem('mindclock_web_auth_v1', JSON.stringify(body));
      dialog?.close();
      applyAuthUi();
    } catch (_) {
      errEl.textContent = 'Không kết nối được máy chủ MindClock.';
      errEl.classList.remove('hidden');
    }
  });

  try {
    const saved = localStorage.getItem('mindclock_web_auth_v1');
    if (saved) state.auth = JSON.parse(saved);
  } catch (_) {}
  applyAuthUi();
  requestAnimationFrame(frame);
})();
