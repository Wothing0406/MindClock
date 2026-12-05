(() => {
  // Pixel-calibrated geometry (960x540) matching rendered map PNGs so player & NPCs never stand on tables or arches.
  const MAP_PROPS = {
    'cafe-main': [
      { id: 'espresso-machine', src: '/cafe-assets/props/espresso-machine.png', x: 188, y: 342, w: 124, h: 96 },
      { id: 'retro-jukebox', src: '/cafe-assets/props/retro-jukebox.png', x: 52, y: 445, w: 72, h: 92 },
      { id: 'monstera-pot', src: '/cafe-assets/props/monstera-pot.png', x: 50, y: 278, w: 60, h: 72 },
      { id: 'monstera-pot', src: '/cafe-assets/props/monstera-pot.png', x: 50, y: 516, w: 58, h: 70 },
      { id: 'monstera-pot', src: '/cafe-assets/props/monstera-pot.png', x: 716, y: 508, w: 56, h: 68 },
      { id: 'round-study-table', src: '/cafe-assets/props/round-study-table.png', x: 400, y: 310, w: 96, h: 74 },
      { id: 'round-study-table', src: '/cafe-assets/props/round-study-table.png', x: 562, y: 310, w: 96, h: 74 },
      { id: 'round-study-table', src: '/cafe-assets/props/round-study-table.png', x: 400, y: 462, w: 96, h: 74 },
      { id: 'round-study-table', src: '/cafe-assets/props/round-study-table.png', x: 562, y: 462, w: 96, h: 74 },
    ],
    // solo-study-room.png đã có sẵn bàn học chữ nhật, ghế, jukebox, kệ sách & cây xanh đúng tỉ lệ 960x540 (không chèn prop thừa đè lên bàn).
    'solo-study-room': [],
    'group-study-room': [
      { id: 'retro-jukebox', src: '/cafe-assets/props/retro-jukebox.png', x: 146, y: 220, w: 72, h: 88 },
      { id: 'rolling-whiteboard', src: '/cafe-assets/props/rolling-whiteboard.png', x: 672, y: 196, w: 132, h: 98 },
      { id: 'round-study-table', src: '/cafe-assets/props/round-study-table.png', x: 486, y: 356, w: 136, h: 92 },
    ],
    'boss-arena': [
      { id: 'chalkboard-parabola', src: '/cafe-assets/props/chalkboard-parabola.png', x: 480, y: 148, w: 168, h: 92 },
    ],
  };

  // A* pathfinding on a 32px navigation grid (no diagonal corner-cutting)
  const GRID_CELL = 32;
  const GRID_COLS = Math.ceil(960 / GRID_CELL);
  const GRID_ROWS = Math.ceil(540 / GRID_CELL);
  const navGridCache = new Map();

  function buildNavGrid(mapId, map) {
    if (navGridCache.has(mapId)) return navGridCache.get(mapId);
    const grid = new Uint8Array(GRID_COLS * GRID_ROWS);
    for (let gy = 0; gy < GRID_ROWS; gy++) {
      for (let gx = 0; gx < GRID_COLS; gx++) {
        const wx = gx * GRID_CELL + GRID_CELL / 2;
        const wy = gy * GRID_CELL + GRID_CELL / 2;
        if (wx < 24 || wx > 936 || wy < 60 || wy > 510) {
          grid[gy * GRID_COLS + gx] = 1;
          continue;
        }
        let blocked = false;
        for (const c of map.colliders || []) {
          if (wx + 12 > c.x && wx - 12 < c.x + c.w && wy + 8 > c.y && wy - 8 < c.y + c.h) {
            blocked = true;
            break;
          }
        }
        grid[gy * GRID_COLS + gx] = blocked ? 1 : 0;
      }
    }
    navGridCache.set(mapId, grid);
    return grid;
  }

  function findPathAStar(fromX, fromY, toX, toY, mapId, map) {
    const grid = buildNavGrid(mapId, map);
    const clampX = (g) => Math.max(0, Math.min(GRID_COLS - 1, g));
    const clampY = (g) => Math.max(0, Math.min(GRID_ROWS - 1, g));
    const sx = clampX(Math.floor(fromX / GRID_CELL));
    const sy = clampY(Math.floor(fromY / GRID_CELL));
    let tx = clampX(Math.floor(toX / GRID_CELL));
    let ty = clampY(Math.floor(toY / GRID_CELL));
    // If clicked inside a solid collider, snap target to nearest walkable cell
    if (grid[ty * GRID_COLS + tx] === 1) {
      let best = null;
      let bestD = Infinity;
      for (let r = 1; r <= 3; r++) {
        for (let dy = -r; dy <= r; dy++) {
          for (let dx = -r; dx <= r; dx++) {
            const nx = tx + dx;
            const ny = ty + dy;
            if (nx >= 0 && nx < GRID_COLS && ny >= 0 && ny < GRID_ROWS && grid[ny * GRID_COLS + nx] === 0) {
              const d = dx * dx + dy * dy;
              if (d < bestD) { bestD = d; best = { x: nx, y: ny }; }
            }
          }
        }
        if (best) break;
      }
      if (!best) return [{ x: toX, y: toY }];
      tx = best.x;
      ty = best.y;
    }
    const startKey = sy * GRID_COLS + sx;
    const goalKey = ty * GRID_COLS + tx;
    if (startKey === goalKey) return [{ x: toX, y: toY }];
    const open = [startKey];
    const cameFrom = new Int32Array(GRID_COLS * GRID_ROWS).fill(-1);
    const gScore = new Float32Array(GRID_COLS * GRID_ROWS).fill(Infinity);
    const fScore = new Float32Array(GRID_COLS * GRID_ROWS).fill(Infinity);
    const closed = new Uint8Array(GRID_COLS * GRID_ROWS);
    gScore[startKey] = 0;
    fScore[startKey] = Math.hypot(tx - sx, ty - sy);
    const dirs = [
      [1, 0, 1], [-1, 0, 1], [0, 1, 1], [0, -1, 1],
      [1, 1, 1.414], [-1, 1, 1.414], [1, -1, 1.414], [-1, -1, 1.414],
    ];
    let iter = 0;
    while (open.length && iter++ < 420) {
      let bestIdx = 0;
      for (let i = 1; i < open.length; i++) {
        if (fScore[open[i]] < fScore[open[bestIdx]]) bestIdx = i;
      }
      const curr = open.splice(bestIdx, 1)[0];
      if (curr === goalKey) {
        const pts = [];
        let k = curr;
        while (k !== startKey && k >= 0) {
          const cx = k % GRID_COLS;
          const cy = Math.floor(k / GRID_COLS);
          pts.push({ x: cx * GRID_CELL + GRID_CELL / 2, y: cy * GRID_CELL + GRID_CELL / 2 });
          k = cameFrom[k];
        }
        pts.reverse();
        if (pts.length) pts[pts.length - 1] = { x: toX, y: toY };
        return pts;
      }
      closed[curr] = 1;
      const cx = curr % GRID_COLS;
      const cy = Math.floor(curr / GRID_COLS);
      for (const [dx, dy, cost] of dirs) {
        const nx = cx + dx;
        const ny = cy + dy;
        if (nx < 0 || nx >= GRID_COLS || ny < 0 || ny >= GRID_ROWS) continue;
        const nk = ny * GRID_COLS + nx;
        if (closed[nk] || grid[nk] === 1) continue;
        if (dx !== 0 && dy !== 0) {
          if (grid[cy * GRID_COLS + nx] === 1 || grid[ny * GRID_COLS + cx] === 1) continue;
        }
        const ng = gScore[curr] + cost;
        if (ng < gScore[nk]) {
          cameFrom[nk] = curr;
          gScore[nk] = ng;
          fScore[nk] = ng + Math.hypot(tx - nx, ty - ny);
          if (!open.includes(nk)) open.push(nk);
        }
      }
    }
    return [{ x: toX, y: toY }];
  }

  // Offscreen silhouette tint cache for crisp white hit-flash on Boss hits
  let flashCanvas = null;
  let flashCtx = null;
  function drawWhiteTintedSprite(targetCtx, img, dx, dy, dw, dh) {
    if (!flashCanvas) {
      flashCanvas = document.createElement('canvas');
      flashCanvas.width = 96;
      flashCanvas.height = 96;
      flashCtx = flashCanvas.getContext('2d');
    }
    if (!flashCtx) {
      targetCtx.drawImage(img, dx, dy, dw, dh);
      return;
    }
    flashCtx.clearRect(0, 0, 96, 96);
    flashCtx.globalCompositeOperation = 'source-over';
    flashCtx.drawImage(img, 0, 0, dw, dh);
    flashCtx.globalCompositeOperation = 'source-atop';
    flashCtx.fillStyle = 'rgba(255, 255, 255, 0.85)';
    flashCtx.fillRect(0, 0, dw, dh);
    flashCtx.globalCompositeOperation = 'source-over';
    targetCtx.drawImage(flashCanvas, 0, 0, dw, dh, dx, dy, dw, dh);
  }

  // Non-Boss NPC 4-state FSM (idle | patrol | sit_study | greet) with hysteresis (105px enter / 145px exit)
  const npcAiMemory = new Map();
  function updateNpcAi(npc, idx, mapId, map, dt) {
    if (npc.homeX === undefined) {
      npc.homeX = npc.x;
      npc.homeY = npc.y;
      npc.rx = npc.x;
      npc.ry = npc.y;
    }
    if (npc.id.startsWith('boss-')) {
      npc.rx = npc.x;
      npc.ry = npc.y;
      npc.fsmState = 'idle';
      return npc;
    }
    const memKey = `${mapId}:${npc.id}`;
    let mem = npcAiMemory.get(memKey);
    if (!mem) {
      mem = {
        fsm: 'idle',
        timer: 1.5 + idx * 0.9,
        target: null,
        facingRight: idx % 2 === 0,
        moving: false,
      };
      npcAiMemory.set(memKey, mem);
    }
    const distToPlayer = Math.hypot(state.x - npc.rx, state.y - npc.ry);
    if (mem.fsm !== 'greet' && distToPlayer < 105) {
      mem.fsm = 'greet';
      mem.moving = false;
      mem.facingRight = state.x >= npc.rx;
    } else if (mem.fsm === 'greet' && distToPlayer > 145) {
      mem.fsm = 'idle';
      mem.timer = 1.8;
    }
    if (mem.fsm === 'greet') {
      mem.facingRight = state.x >= npc.rx;
    } else {
      mem.timer -= dt;
      if (mem.fsm === 'patrol' && mem.target) {
        const dx = mem.target.x - npc.rx;
        const dy = mem.target.y - npc.ry;
        const d = Math.hypot(dx, dy);
        if (d < 6) {
          mem.fsm = 'idle';
          mem.timer = 2.6 + (idx % 3);
          mem.moving = false;
          mem.target = null;
        } else {
          const step = Math.min(d, 44 * dt);
          const nx = npc.rx + (dx / d) * step;
          const ny = npc.ry + (dy / d) * step;
          if (!hitsCollider(nx, ny, map)) {
            npc.rx = nx;
            npc.ry = ny;
            mem.facingRight = dx >= 0;
            mem.moving = true;
          } else {
            mem.fsm = 'idle';
            mem.timer = 1.6;
            mem.moving = false;
            mem.target = null;
          }
        }
      } else if (mem.timer <= 0) {
        if (mem.fsm === 'idle' && (idx % 2 === 0)) {
          const offsets = [[-36, 10], [36, -10], [0, 26], [28, 22]];
          const pick = offsets[(Math.floor(performance.now() / 1000) + idx) % offsets.length];
          const tx = Math.max(48, Math.min(912, npc.homeX + pick[0]));
          const ty = Math.max(120, Math.min(488, npc.homeY + pick[1]));
          if (!hitsCollider(tx, ty, map)) {
            mem.fsm = 'patrol';
            mem.target = { x: tx, y: ty };
          } else {
            mem.timer = 2.4;
          }
        } else if (mem.fsm === 'idle') {
          mem.fsm = 'sit_study';
          mem.timer = 3.6;
          mem.moving = false;
        } else {
          mem.fsm = 'idle';
          mem.timer = 2.4 + idx * 0.5;
          mem.moving = false;
        }
      }
    }
    npc.fsmState = mem.fsm;
    npc.facingRight = mem.facingRight;
    npc.isMoving = mem.moving;
    return mem;
  }

  const MAPS = {
    'cafe-main': {
      title: 'Sảnh Cafe',
      spawn: { x: 212, y: 484 },
      colliders: [
        { x: 0, y: 0, w: 960, h: 158, label: 'Tường Bắc & Bàn cửa sổ' },
        { x: 14, y: 148, w: 88, h: 70, label: 'Bàn đơn trái' },
        { x: 632, y: 0, w: 328, h: 174, label: 'Kệ sách & Bảng' },
        { x: 706, y: 176, w: 86, h: 54, label: 'Bàn Chuyên Môn 1' },
        { x: 814, y: 176, w: 86, h: 54, label: 'Bàn Chuyên Môn 2' },
        { x: 16, y: 215, w: 68, h: 65, label: 'Cây cảnh' },
        { x: 16, y: 345, w: 72, h: 100, label: 'Máy Jukebox' },
        { x: 16, y: 445, w: 68, h: 75, label: 'Chậu cây góc' },
        { x: 92, y: 262, w: 194, h: 80, label: 'Quầy Espresso' },
        { x: 114, y: 338, w: 170, h: 108, label: 'Quầy Bánh & Thu ngân' },
        { x: 344, y: 244, w: 112, h: 68, label: 'Bàn Nhóm 1' },
        { x: 344, y: 390, w: 112, h: 74, label: 'Bàn Nhóm 2' },
        { x: 500, y: 242, w: 124, h: 72, label: 'Bàn Thảo Luận 1' },
        { x: 500, y: 390, w: 124, h: 76, label: 'Bàn Thảo Luận 2' },
        { x: 742, y: 314, w: 38, h: 146, label: 'Trụ cổng trái' },
        { x: 846, y: 314, w: 42, h: 146, label: 'Trụ cổng phải' },
        { x: 742, y: 296, w: 146, h: 44, label: 'Vòm cổng Boss' },
        { x: 688, y: 435, w: 56, h: 75, label: 'Chậu cây cổng' },
        { x: 0, y: 504, w: 124, h: 36, label: 'Tường Nam' },
        { x: 246, y: 504, w: 714, h: 36, label: 'Tường Nam' },
      ],
      seats: [
        { id: 'c1', x: 400, y: 228, label: 'Ghế Bàn 1' },
        { id: 'c2', x: 324, y: 282, label: 'Ghế Cạnh Bàn 1' },
        { id: 'c3', x: 536, y: 228, label: 'Ghế Bàn Thảo Luận' },
        { id: 'c4', x: 400, y: 376, label: 'Ghế Bàn 2' },
      ],
      npcs: [
        { id: 'minh-barista', name: 'Minh Barista', x: 312, y: 370, role: 'Quầy Barista · Mua/Bán đồ', greeting: 'Quán vừa pha mẻ Cold Brew mới! Chọn Mở Cửa hàng bên dưới để mua/bán đồ uống tăng lực nhé.' },
        { id: 'linh-ban-hoc', name: 'Linh Bạn Học', x: 478, y: 354, role: 'Đồng hành Phòng Học', greeting: 'Muốn học nhóm hay tự học? Cậu bấm Mở Phòng học hoặc ngồi ghế [F] cùng tớ nhé!' },
        { id: 'thay-kien-toan', name: 'Thầy Kiên Toán', x: 748, y: 274, role: 'Cố vấn Toán THPT', greeting: 'Trước khi vào Cổng Boss, hãy gõ bài toán em đang vướng hoặc bấm Đấu Boss Toán AI ngay!' },
        { id: 'gia-huy', name: 'Gia Huy', x: 646, y: 394, role: 'Dẫn đường Cổng Boss', greeting: 'Bước vào vòng sáng cổng phía phải để đấu Boss kiến thức AI và nhận Xu Cafe!' },
        { id: 'ms-vy-anh', name: 'Ms. Vy Anh', x: 554, y: 198, role: 'Cố vấn Tiếng Anh THPT', greeting: 'Soi kỹ thì động từ, từ khóa câu điều kiện và collocation để đánh gục Boss Tiếng Anh nhé!' },
        { id: 'coach-an-dgnl', name: 'Coach An ĐGNL', x: 476, y: 204, role: 'Cố vấn GDCD & ĐGNL', greeting: 'Cần luyện phản xạ ĐGNL hay hỏi nhanh câu GDCD? Bấm [E] chọn môn cùng tôi ngay!' },
        { id: 'khoi-chuyen-sinh', name: 'Khôi Chuyển Sinh', x: 648, y: 456, role: 'Cổng Thế giới Song song', greeting: 'Cánh cổng Sân Boss AI đang mở sáng rực bên phải! Sẵn sàng bước vào trận thử thách chưa?' },
      ],
      portals: [
        { x: 266, y: 170, w: 64, h: 36, toMap: 'solo-study-room', label: 'Phòng Solo' },
        { x: 654, y: 186, w: 50, h: 40, toMap: 'group-study-room', label: 'Phòng Nhóm' },
        { x: 786, y: 414, w: 56, h: 48, toMap: 'boss-arena', label: 'Sân Boss AI' },
      ],
    },
    'solo-study-room': {
      title: 'Phòng Solo',
      spawn: { x: 165, y: 355 },
      colliders: [
        { x: 0, y: 0, w: 960, h: 172, label: 'Tường & Cửa sổ' },
        { x: 132, y: 134, w: 108, h: 122, label: 'Máy Jukebox' },
        { x: 394, y: 184, w: 172, h: 66, label: 'Bàn Tập Trung' },
        { x: 726, y: 66, w: 184, h: 186, label: 'Kệ sách ôn thi' },
        { x: 36, y: 392, w: 112, h: 110, label: 'Cây góc cửa' },
        { x: 706, y: 280, w: 52, h: 155, label: 'Trụ cổng trái' },
        { x: 874, y: 280, w: 46, h: 155, label: 'Trụ cổng phải' },
        { x: 706, y: 266, w: 214, h: 48, label: 'Vòm cổng Boss' },
        { x: 0, y: 0, w: 56, h: 540, label: 'Tường Tây' },
        { x: 916, y: 0, w: 44, h: 540, label: 'Tường Đông' },
        { x: 0, y: 504, w: 960, h: 36, label: 'Tường Nam' },
      ],
      seats: [
        { id: 'solo-desk', x: 480, y: 244, label: 'Ghế Bàn Tập Trung' },
      ],
      npcs: [
        { id: 'thay-kien-toan', name: 'Thầy Kiên Toán', subjectCode: 'TOAN', x: 678, y: 315, role: 'Cố vấn Toán THPT', greeting: 'Tập trung 1 môn thật sâu nhé! Có câu Toán nào vướng cứ chạm hỏi thầy ngay bên cạnh.' },
      ],
      portals: [
        { x: 60, y: 245, w: 56, h: 108, toMap: 'cafe-main', label: 'Về Sảnh Cafe' },
        { x: 760, y: 390, w: 110, h: 72, toMap: 'boss-arena', label: 'Sang Sân Boss' },
      ],
    },
    'group-study-room': {
      title: 'Phòng Nhóm',
      spawn: { x: 185, y: 345 },
      colliders: [
        { x: 0, y: 0, w: 960, h: 164, label: 'Tường Bắc' },
        { x: 106, y: 104, w: 82, h: 116, label: 'Jukebox Nhóm' },
        { x: 214, y: 132, w: 38, h: 74, label: 'Cột Mic' },
        { x: 588, y: 76, w: 168, h: 122, label: 'Bảng trắng nhóm' },
        { x: 348, y: 262, w: 276, h: 96, label: 'Bàn Nhóm Dài' },
        { x: 744, y: 428, w: 196, h: 96, label: 'Quầy Trà Sữa' },
        { x: 0, y: 0, w: 54, h: 540, label: 'Tường Tây' },
        { x: 924, y: 0, w: 36, h: 540, label: 'Tường Đông' },
        { x: 0, y: 506, w: 960, h: 34, label: 'Tường Nam' },
      ],
      seats: [
        { id: 'g-n1', x: 416, y: 242, label: 'Ghế Nhóm Bắc 1' },
        { id: 'g-n2', x: 486, y: 242, label: 'Ghế Nhóm Bắc 2' },
        { id: 'g-s1', x: 416, y: 382, label: 'Ghế Nhóm Nam 1' },
        { id: 'g-s2', x: 558, y: 382, label: 'Ghế Nhóm Nam 2' },
      ],
      npcs: [
        { id: 'anh-khoa-it', name: 'Anh Khoa IT', x: 280, y: 325, role: 'Cố vấn Tin học & Logic', greeting: 'Team đang chờ bạn đấy! Mở Phòng học để tạo hoặc nhập mã mời phòng bạn bè nhé.' },
        { id: 'anh-hai-ly', name: 'Anh Hải Lý', x: 682, y: 256, role: 'Cố vấn Vật Lý THPT', greeting: 'Cần ôn dao động, điện xoay chiều hay công thức Lý? Gõ ngay câu hỏi hoặc đấu Boss Lý AI!' },
        { id: 'bac-minh-su', name: 'Bác Minh Sử', x: 690, y: 320, role: 'Cố vấn Lịch Sử THPT', greeting: 'Nhớ gắn mỗi chiến dịch vào đúng mốc năm và ý nghĩa lịch sử cốt lõi nhé cháu!' },
        { id: 'co-ha-dia', name: 'Cô Hà Địa', x: 486, y: 444, role: 'Cố vấn Địa Lý THPT', greeting: 'Soi kỹ Atlat và đặc trưng gió mùa từng vùng kinh tế trọng điểm để ghi điểm tuyệt đối nhé!' },
      ],
      portals: [
        { x: 56, y: 245, w: 56, h: 105, toMap: 'cafe-main', label: 'Về Sảnh Cafe' },
        { x: 774, y: 84, w: 90, h: 95, toMap: 'boss-arena', label: 'Cửa Sang Boss' },
      ],
    },
    'boss-arena': {
      title: 'Sân Đấu Boss',
      spawn: { x: 185, y: 315 },
      colliders: [
        { x: 0, y: 0, w: 960, h: 158, label: 'Thành Bắc' },
        { x: 388, y: 62, w: 184, h: 138, label: 'Đài Triệu Hồi Boss' },
        { x: 168, y: 74, w: 84, h: 150, label: 'Cột Đá Tây Bắc' },
        { x: 708, y: 74, w: 84, h: 150, label: 'Cột Đá Đông Bắc' },
        { x: 174, y: 348, w: 80, h: 156, label: 'Cột Đá Tây Nam' },
        { x: 708, y: 348, w: 80, h: 156, label: 'Cột Đá Đông Nam' },
        { x: 768, y: 220, w: 98, h: 106, label: 'Trụ Máy Nhập Đề' },
        { x: 0, y: 0, w: 68, h: 540, label: 'Thành Tây' },
        { x: 896, y: 0, w: 64, h: 540, label: 'Thành Đông' },
        { x: 0, y: 492, w: 960, h: 48, label: 'Thành Nam' },
      ],
      seats: [],
      npcs: [
        { id: 'boss-dao-ham', name: 'Boss Tri Thức AI', x: 480, y: 244, role: 'Boss Sinh Câu Hỏi AI', greeting: 'Ta triệu hồi câu hỏi theo môn bạn chọn! Thắng ta để nhận Xu & Danh hiệu.' },
        { id: 'thay-kien-toan', name: 'Thầy Kiên (Trọng tài)', x: 298, y: 290, role: 'Cố vấn Sân Đấu', greeting: 'Đừng quên dùng Cold Brew / Matcha trong Cửa hàng để tăng sát thương Boss!' },
        { id: 'bao-thach-thuc', name: 'Bảo Thách Thức', x: 644, y: 290, role: 'Trọng tài Đấu Nhanh', greeting: 'Né vùng nguy hiểm đỏ để tích +5 ATK phản công! Bấm Đấu Nhanh hoặc Đổi Boss bất cứ lúc nào!' },
      ],
      portals: [
        { x: 68, y: 215, w: 62, h: 120, toMap: 'cafe-main', label: 'Về Sảnh Cafe' },
      ],
    },
  };

  // Shop & Cafe Order Menu catalog matching real PNG items in /cafe-assets/items/*.png
  const SHOP_ITEMS = [
    { id: 'ca-phe-sua-da', category: 'order', name: 'Cà Phê Sữa Đá', buy: 10, kind: 'atk', power: 16, desc: 'Đặc sản quán MindClock: +16 sát thương đánh Boss' },
    { id: 'tra-dao-cam-sa', category: 'order', name: 'Trà Đào Cam Sả', buy: 9, kind: 'heal', power: 24, desc: 'Thanh mát dịu giọng: hồi +24 HP giữa trận' },
    { id: 'soda-viet-quat', category: 'order', name: 'Soda Việt Quất', buy: 10, kind: 'heal', power: 26, desc: 'Sảng khoái tập trung: hồi +26 HP cho bạn' },
    { id: 'banh-mi-cafe', category: 'order', name: 'Bánh Mì Kẹp Giòn', buy: 11, kind: 'heal', power: 30, desc: 'Chắc bụng học sâu: hồi +30 HP phiên sáng' },
    { id: 'tiramisu-cup', category: 'order', name: 'Tiramisu Cacao', buy: 12, kind: 'atk', power: 18, desc: 'Ngọt dịu tỉnh táo: +18 sát thương trả lời Boss' },
    { id: 'combo-morning-tray', category: 'order', name: 'Combo Bàn Sáng', buy: 20, kind: 'atk', power: 28, desc: 'Khay Cà phê & Croissant: +28 sát thương Boss AI' },
    { id: 'battle-cold-brew', category: 'arena', name: 'Cold Brew Tỉnh Táo', buy: 12, kind: 'atk', power: 20, desc: '+20 sát thương mỗi đòn đúng khi đánh Boss' },
    { id: 'battle-matcha', category: 'arena', name: 'Matcha Tập Trung', buy: 10, kind: 'heal', power: 30, desc: 'Hồi +30 HP cho bạn giữa trận Boss AI' },
    { id: 'golden-fountain-pen', category: 'arena', name: 'Bút Máy Hoàng Kim', buy: 18, kind: 'coin', power: 10, desc: 'Thưởng thêm +10 Xu Cafe khi hạ Boss' },
    { id: 'streak-shield', category: 'arena', name: 'Khiên Giữ Chuỗi', buy: 16, kind: 'heal', power: 50, desc: 'Bảo toàn +50 HP & chặn phản đòn Boss' },
    { id: 'study-candle', category: 'arena', name: 'Nến Học Đêm', buy: 8, kind: 'atk', power: 12, desc: '+12 sát thương trí tuệ ở Phòng Solo / Boss' },
    { id: 'lofi-headphones', category: 'arena', name: 'Tai Nghe Lofi', buy: 10, kind: 'coin', power: 5, desc: '+5 Xu khi chốt phiên học tập trung' },
    { id: 'milk-tea-group-pot', category: 'order', name: 'Ấm Trà Sữa Nhóm', buy: 14, kind: 'atk', power: 18, desc: 'Cổ vũ tinh thần bàn nhóm (+18 sát thương)' },
    { id: 'exp-croissant', category: 'order', name: 'Bánh Sừng Bò EXP', buy: 9, kind: 'heal', power: 25, desc: 'Nạp năng lượng sáng (+25 HP)' },
    { id: 'morning-alarm-clock', category: 'arena', name: 'Chuông Thức Dậy Vàng', buy: 15, kind: 'coin', power: 8, desc: 'Thưởng thêm +8 Xu Cafe khi hoàn thành lượt' },
    { id: 'duel-challenge-ticket', category: 'arena', name: 'Vé Thách Đấu Boss', buy: 18, kind: 'atk', power: 25, desc: '+25 sát thương phản biện trực diện Boss' },
    { id: 'hint-feather-quill', category: 'arena', name: 'Bút Lông Gợi Ý', buy: 14, kind: 'atk', power: 22, desc: '+22 sát thương cho câu trả lời chuẩn bước' },
    { id: 'cyan-defense-rune', category: 'arena', name: 'Ấn Ký Phòng Thủ', buy: 16, kind: 'heal', power: 45, desc: 'Tạo giáp bảo vệ, hồi +45 HP ngay lập tức' },
  ];

  // Dynamic 4-chapter storyline synced to logged-in user's grade & subjects
  const SUBJECT_LABELS_VI = {
    TOAN: 'Toán',
    NGU_VAN: 'Ngữ Văn',
    TIENG_ANH: 'Tiếng Anh',
    VAT_LY: 'Vật Lý',
    HOA_HOC: 'Hóa Học',
    SINH_HOC: 'Sinh Học',
    LICH_SU: 'Lịch Sử',
    DIA_LY: 'Địa Lý',
    TIN_HOC: 'Tin Học',
    GDCD: 'GDCD',
  };

  function getStoryChapters() {
    const me = state?.meProfile;
    const grade = me?.gradeLevel || 'THPT';
    const subjs = Array.isArray(me?.selectedSubjects) && me.selectedSubjects.length
      ? me.selectedSubjects.slice(0, 2).map((s) => SUBJECT_LABELS_VI[s] || s).join(' & ')
      : (SUBJECT_LABELS_VI[state?.studySubject || 'TOAN'] || 'Toán');
    const goalHint = me?.goalLabel ? ` (Mục tiêu: ${me.goalLabel})` : '';
    const heroCall = me?.alias ? `${me.alias}` : 'bạn';
    return [
      { id: 'c1', title: `Chương 1: Khởi Động Sảnh Cafe (${grade})`, desc: `Chào ${heroCall}! Ghé Minh Barista [E] hoặc chuẩn bị đồ uống cho ca ôn ${subjs}.`, rewardCoins: 15 },
      { id: 'c2', title: `Chương 2: Block Tập Trung ${subjs}`, desc: `Vào Phòng Solo, ngồi ghế [F] và bắt đầu 1 phiên học ${subjs} ${grade}${goalHint}.`, rewardCoins: 20 },
      { id: 'c3', title: `Chương 3: Phòng Học Nhóm (${grade})`, desc: `Mở Hub Phòng học hoặc vào Phòng Nhóm ôn ${subjs} cùng bạn bè và xem BXH Tuần.`, rewardCoins: 20 },
      { id: 'c4', title: `Chương 4: Boss Tri Thức ${subjs}`, desc: `Sang Sân Đấu Boss và hạ Boss bằng câu hỏi AI chuẩn trình độ ${grade}.`, rewardCoins: 30 },
    ];
  }

  // Subject-matched Random Boss pools + Mentor Referee NPCs (10 THPT subjects)
  const SUBJECT_BOSS_POOLS = {
    TOAN: {
      mentor: { id: 'thay-kien-toan', name: 'Thầy Kiên (Toán)', role: 'Trọng tài Toán THPT', greeting: 'Nhớ kiểm tra ĐKXĐ, vectơ pháp tuyến Oxyz và tâm tỉ cự trước khi tung đòn vào Boss Toán!' },
      bosses: [
        { bossSpriteId: 'boss-dao-ham', bossName: 'Thống Lĩnh Không Gian Oxyz', skill: 'Lưới Tọa Độ Oxyz', tip: 'Viết phương trình vectơ pháp tuyến và hình chiếu vuông góc nhanh ra nháp!' },
        { bossSpriteId: 'boss-dao-ham', bossName: 'Hộ Vệ Đạo Hàm Thực Tế', skill: 'Laze Parabol Cực Trị', tip: 'Mô hình hóa hàm mục tiêu và kiểm tra điều kiện biên thực tế.' },
      ],
    },
    NGU_VAN: {
      mentor: { id: 'ong-hoa-ngu-van', name: 'Ông Hòa (Ngữ Văn)', role: 'Trọng tài Ngữ Văn THPT', greeting: 'Đọc thật kỹ ngữ liệu, bắt trúng biện pháp tu từ và luận điểm chính nhé trò!' },
      bosses: [
        { bossSpriteId: 'ong-hoa-ngu-van', bossName: 'Mê Cung Điển Tích Văn Chương', skill: 'Trường Ngữ Nghĩa Ẩn Dụ', tip: 'Phân biệt rõ Nhân hóa, Ẩn dụ (tương đồng) và Hoán dụ (gần gũi).' },
        { bossSpriteId: 'ong-hoa-ngu-van', bossName: 'Thủ Hộ Nghị Luận Hiện Đại', skill: 'Bút Tháp Phản Biện', tip: 'Chọn luận điểm bám sát thông điệp chính của văn bản.' },
      ],
    },
    TIENG_ANH: {
      mentor: { id: 'ms-vy-anh', name: 'Ms. Vy (Tiếng Anh)', role: 'Trọng tài Tiếng Anh THPT', greeting: 'Soi kỹ Discourse Markers, Leaflet Cloze và đảo ngữ để đánh gục Boss Anh!' },
      bosses: [
        { bossSpriteId: 'boss-ngu-phap', bossName: 'Pháp Sư Học Thuật Ngữ Pháp', skill: 'Mê Cung Leaflet Cloze', tip: 'Kiểm tra đại từ quan hệ sau dấu phẩy và liên từ nối đoạn a–e.' },
        { bossSpriteId: 'boss-ngu-phap', bossName: 'Warden Đọc Hiểu Học Thuật', skill: 'Khóa Suy Luận Ngữ Cảnh', tip: 'Quét ngữ cảnh quanh từ khóa thay vì dịch từng từ.' },
      ],
    },
    VAT_LY: {
      mentor: { id: 'anh-hai-ly', name: 'Anh Hải Lý', role: 'Trọng tài Vật Lý THPT', greeting: 'Nhớ quy đổi đơn vị chuẩn SI (Kelvin T = t + 273, Tesla, mét) trước khi chốt đòn Vật Lý!' },
      bosses: [
        { bossSpriteId: 'anh-hai-ly', bossName: 'Lõi Cảm Ứng Từ Cao Áp', skill: 'Xung Từ Thông Faraday', tip: 'Kiểm tra góc hợp bởi vectơ pháp tuyến n và cảm ứng từ B.' },
        { bossSpriteId: 'anh-hai-ly', bossName: 'Hạch Khí Áp Nhiệt Động', skill: ' Áp Suất Đẳng Tích', tip: 'Luôn đổi nhiệt độ sang Kelvin trước khi lập tỉ số p/T.' },
      ],
    },
    HOA_HOC: {
      mentor: { id: 'chi-trang-hoa', name: 'Chị Trang (Hóa)', role: 'Trọng tài Hóa Học THPT', greeting: 'Cân bằng hệ số phản ứng và bảo toàn electron/khối lượng thật chuẩn nhé!' },
      bosses: [
        { bossSpriteId: 'boss-phan-ung', bossName: 'Giả Kim Đại Sư Phản Ứng', skill: 'Bão Thủy Phân Este', tip: 'Chú ý tỉ lệ 1:2 của este phenol và kiềm dư trong chất rắn khan.' },
        { bossSpriteId: 'boss-phan-ung', bossName: 'Bậc Thầy Điện Hóa Pin', skill: 'Mưa Điện Phân Faraday', tip: 'Áp dụng bảo toàn electron n_e = I·t / F.' },
      ],
    },
    SINH_HOC: {
      mentor: { id: 'anh-nam-sinh', name: 'Anh Nam (Sinh)', role: 'Trọng tài Sinh Học THPT', greeting: 'Nắm vững chiều mạch gốc 3\'→5\', Operon Lac và di truyền quần thể để thắng Boss Sinh!' },
      bosses: [
        { bossSpriteId: 'anh-nam-sinh', bossName: 'Chúa Tể Mã Di Truyền Operon', skill: 'Xoắn Kép Phiên Mã', tip: 'Đề cho mạch bổ sung 5\'→3\' thì mARN chỉ thay T bằng U!' },
        { bossSpriteId: 'anh-nam-sinh', bossName: 'Vệ Thần Quần Thể Hardy', skill: 'Ma Trận Tần Số Alen', tip: 'Kiểm tra p + q = 1 và cấu trúc cân bằng p² + 2pq + q² = 1.' },
      ],
    },
    LICH_SU: {
      mentor: { id: 'bac-minh-su', name: 'Bác Minh (Sử)', role: 'Trọng tài Lịch Sử THPT', greeting: 'Đọc kỹ tư liệu gốc, đối chiếu tính chất pháp lý và thế trận để phản công Boss Sử!' },
      bosses: [
        { bossSpriteId: 'bac-minh-su', bossName: 'Chiến Thần Biên Niên Sử', skill: 'Dấu Ấn Ngoại Giao 1954–1973', tip: 'Phân biệt bố trí lực lượng giữa Giơ-ne-vơ 1954 và Pa-ri 1973.' },
        { bossSpriteId: 'bac-minh-su', bossName: 'Kỵ Sĩ Công Cuộc Đổi Mới', skill: 'Trọng Tâm Kinh Tế 1986', tip: 'Đổi mới giữ vững mục tiêu CNXH, lấy kinh tế làm trọng tâm.' },
      ],
    },
    DIA_LY: {
      mentor: { id: 'co-ha-dia', name: 'Cô Hà (Địa)', role: 'Trọng tài Địa Lý THPT', greeting: 'Nhìn kỹ đơn vị bảng số liệu (% cơ cấu khác sản lượng thực) trước khi tung đòn Địa Lý!' },
      bosses: [
        { bossSpriteId: 'co-ha-dia', bossName: 'Đế Chế Khí Áp & Vùng Kinh Tế', skill: 'Ma Trận Bảng Số Liệu', tip: 'Bảng chỉ cho tỉ trọng % thì không suy diễn sản lượng tuyệt đối giảm!' },
        { bossSpriteId: 'co-ha-dia', bossName: 'Hộ Vệ Nông Nghiệp Xanh ĐBSCL', skill: 'Chuyển Đổi Thuận Thiên', tip: 'Nâng cao giá trị gia tăng luôn gắn với chế biến sâu.' },
      ],
    },
    TIN_HOC: {
      mentor: { id: 'anh-khoa-it', name: 'Anh Khoa IT', role: 'Trọng tài Tin Học & AI', greeting: 'Phân tích độ phức tạp O(log n), cấu trúc HTML/CSS và khóa ngoại SQL trước khi Gửi!' },
      bosses: [
        { bossSpriteId: 'anh-khoa-it', bossName: 'Kiến Trúc Sư Thuật Toán & AI', skill: 'Tường Lửa Đệ Quy O(n log n)', tip: 'Tính log2(N) cho Tìm kiếm nhị phân và kiểm tra điều kiện JOIN SQL.' },
      ],
    },
    GDCD: {
      mentor: { id: 'coach-an-dgnl', name: 'Coach An (GDKT&PL)', role: 'Trọng tài Kinh tế & Pháp luật', greeting: 'Phân biệt rõ nghĩa vụ pháp lý bắt buộc (Thuế, BHXH) và bảo hiểm phi lợi nhuận nhé!' },
      bosses: [
        { bossSpriteId: 'bao-thach-thuc', bossName: 'Phán Quan Kinh Tế & Pháp Chế', skill: 'Cán Cân An Sinh Xã Hội', tip: 'BHXH bắt buộc do cả người lao động và doanh nghiệp cùng đóng.' },
      ],
    },
  };

  function pickBossForSubject(subjectCode, excludeName = '') {
    const code = SUBJECT_BOSS_POOLS[subjectCode] ? subjectCode : 'TOAN';
    const spec = SUBJECT_BOSS_POOLS[code];
    const pool = spec.bosses;
    const candidates = pool.length > 1 && excludeName
      ? pool.filter((b) => b.bossName !== excludeName)
      : pool;
    const chosen = candidates[Math.floor(Math.random() * candidates.length)] || pool[0];
    state.activeBoss = { ...chosen, subjectCode: code };
    state.activeMentorNpc = { ...spec.mentor };
    const arenaMap = MAPS['boss-arena'];
    if (arenaMap) {
      arenaMap.npcs = [
        {
          id: chosen.bossSpriteId,
          name: `${chosen.bossName} (Ải ${state.stageLevel || 1})`,
          x: 480,
          y: 244,
          role: `${SUBJECT_LABELS_VI[code] || code} · ${chosen.skill}`,
          greeting: `Ta là ${chosen.bossName}! Chọn đúng môn ${SUBJECT_LABELS_VI[code] || code} để quyết đấu vượt Ải ${state.stageLevel || 1}!`,
        },
        {
          id: spec.mentor.id,
          name: spec.mentor.name,
          x: 298,
          y: 290,
          role: spec.mentor.role,
          greeting: spec.mentor.greeting,
        },
      ];
    }
    return { boss: state.activeBoss, mentor: state.activeMentorNpc };
  }

  const EXTRA_SUBJECT_BOSS_BANK = {
    HOA_HOC: [
      { p: 'Kim loại nào sau đây dẫn điện tốt nhất trong điều kiện thường?', opts: ['Bạc (Ag)', 'Sắt (Fe)', 'Nhôm (Al)'], ans: 'Bạc (Ag)', hint: 'Thứ tự dẫn điện: Ag > Cu > Au > Al > Fe.', src: 'Ngân hàng Hóa Học THPT' },
      { p: 'Dung dịch nào làm quỳ tím chuyển sang màu xanh?', opts: ['NaOH', 'HCl', 'NaCl'], ans: 'NaOH', hint: 'Bazơ tan (kiềm) làm quỳ tím hóa xanh.', src: 'Ngân hàng Hóa Học THPT' },
    ],
    SINH_HOC: [
      { p: 'Theo nguyên tắc bổ sung trong phân tử ADN mạch kép, A luôn liên kết với loại nuclêôtit nào?', opts: ['T (Timin)', 'G (Guanin)', 'X (Xitozin)'], ans: 'T (Timin)', hint: 'Trong ADN: A-T bằng 2 liên kết hiđrô, G-X bằng 3 liên kết.', src: 'Ngân hàng Sinh Học THPT' },
      { p: 'Bào quan nào là trung tâm tạo năng lượng ATP chính cho tế bào nhân thực?', opts: ['Ti thể', 'Ribôxôm', 'Bộ máy Gôngi'], ans: 'Ti thể', hint: 'Ti thể thực hiện hô hấp tế bào sản xuất ATP.', src: 'Ngân hàng Sinh Học THPT' },
    ],
    LICH_SU: [
      { p: 'Chiến thắng Điện Biên Phủ "lừng lẫy năm châu, chấn động địa cầu" giành thắng lợi trọn vẹn vào ngày nào?', opts: ['7/5/1954', '19/8/1945', '30/4/1975'], ans: '7/5/1954', hint: 'Chiến dịch kết thúc vào tháng 5 năm 1954 buộc Pháp ký Hiệp định Giơ-ne-vơ.', src: 'Ngân hàng Lịch Sử THPT' },
      { p: 'Công cuộc Đổi mới toàn diện đất nước tại Việt Nam được đề ra từ Đại hội Đảng lần thứ mấy?', opts: ['Đại hội VI (1986)', 'Đại hội IV (1976)', 'Đại hội IX (2001)'], ans: 'Đại hội VI (1986)', hint: 'Mốc khởi xướng Đổi mới là tháng 12/1986.', src: 'Ngân hàng Lịch Sử THPT' },
    ],
    DIA_LY: [
      { p: 'Gió mùa Đông Bắc hoạt động mạnh nhất ở vùng nào của nước ta vào nửa đầu mùa đông?', opts: ['Miền Bắc', 'Tây Nguyên', 'Đồng bằng sông Cửu Long'], ans: 'Miền Bắc', hint: 'Dãy Bạch Mã chặn phần lớn gió mùa Đông Bắc tràn sâu vào Nam.', src: 'Ngân hàng Địa Lý THPT' },
      { p: 'Đâu là đặc sản nông nghiệp chủ lực gắn liền với vùng Tây Nguyên?', opts: ['Cà phê & Hồ tiêu', 'Lúa gạo vùng trũng', 'Cây ăn quả ôn đới'], ans: 'Cà phê & Hồ tiêu', hint: 'Đất đỏ bazan Tây Nguyên cực thuận lợi cho cây công nghiệp lâu năm.', src: 'Ngân hàng Địa Lý THPT' },
    ],
    GDCD: [
      { p: 'Người điều khiển xe mô tô vượt đèn đỏ gây cản trở giao thông phải chịu trách nhiệm pháp lý nào?', opts: ['Trách nhiệm hành chính', 'Trách nhiệm hình sự bắt buộc', 'Trách nhiệm kỷ luật'], ans: 'Trách nhiệm hành chính', hint: 'Vi phạm trật tự an toàn giao thông mức chưa gây hậu quả nghiêm trọng bị xử phạt hành chính.', src: 'Ngân hàng GDCD THPT' },
      { p: 'Công dân đủ bao nhiêu tuổi trở lên có quyền bầu cử đại biểu Quốc hội và HĐND theo Hiến pháp Việt Nam?', opts: ['Đủ 18 tuổi', 'Đủ 16 tuổi', 'Đủ 21 tuổi'], ans: 'Đủ 18 tuổi', hint: 'Đủ 18 tuổi có quyền bầu cử, đủ 21 tuổi có quyền ứng cử.', src: 'Ngân hàng GDCD THPT' },
    ],
  };

  // Rich offline randomized Boss question builders (used when guest or offline fallback)
  function buildDynamicFallbackBossQuestion(subjectCode) {
    if (EXTRA_SUBJECT_BOSS_BANK[subjectCode]) {
      const bank = EXTRA_SUBJECT_BOSS_BANK[subjectCode];
      const item = bank[Math.floor(Math.random() * bank.length)];
      const pairs = item.opts.map((t, i) => ({ t, ok: i === 0 })).sort(() => Math.random() - 0.5);
      return {
        prompt: item.p,
        options: pairs.map((x) => x.t),
        accepted: [item.ans],
        correctIdx: pairs.findIndex((x) => x.ok),
        hintVi: item.hint,
        steps: ['Đọc kỹ dữ kiện môn học và loại trừ các phương án không phù hợp.'],
        sourceLabel: item.src,
      };
    }
    const a = 2 + Math.floor(Math.random() * 5);
    const b = 1 + Math.floor(Math.random() * 6);
    if (subjectCode === 'NGU_VAN') {
      const bank = [
        { p: 'Biện pháp tu từ nào gọi sự vật bằng từ ngữ vốn dùng cho con người?', opts: ['Nhân hóa', 'Hoán dụ', 'Nói giảm nói tránh'], ans: 'Nhân hóa', c: 0, hint: 'Hãy nhớ khái niệm thổi hồn tính cách người vào vật.' },
        { p: 'Phong cách ngôn ngữ chính trong văn bản nghị luận xã hội là:', opts: ['Sinh hoạt', 'Chính luận', 'Báo chí'], ans: 'Chính luận', c: 1, hint: 'Dùng lý lẽ và dẫn chứng bàn luận vấn đề tư tưởng, xã hội.' },
      ];
      const q = bank[Math.floor(Math.random() * bank.length)];
      return { prompt: q.p, options: q.opts, accepted: [q.ans], correctIdx: q.c, hintVi: q.hint, steps: ['Xác định đặc trưng phong cách/tu từ rồi loại trừ đáp án sai.'], sourceLabel: 'Ngân hàng Ngữ Văn THPT' };
    }
    if (subjectCode === 'TIENG_ANH') {
      const bank = [
        { p: 'Choose the closest synonym of "perseverance":', opts: ['Determination', 'Hesitation', 'Neglect'], ans: 'Determination', c: 0, hint: 'Sự kiên trì bền bỉ tương đương quyết tâm không bỏ cuộc.' },
        { p: 'If she ____ earlier, she would not have missed the morning review.', opts: ['wakes up', 'had woken up', 'would wake up'], ans: 'had woken up', c: 1, hint: 'Câu điều kiện loại 3 trái quá khứ dùng had + V3/ed.' },
      ];
      const q = bank[Math.floor(Math.random() * bank.length)];
      return { prompt: q.p, options: q.opts, accepted: [q.ans], correctIdx: q.c, hintVi: q.hint, steps: ['Kiểm tra thì câu điều kiện / nghĩa từ vựng theo ngữ cảnh.'], sourceLabel: 'Ngân hàng Tiếng Anh THPT' };
    }
    if (subjectCode === 'VAT_LY') {
      const f = a * 2;
      return {
        prompt: `Một vật dao động điều hòa thực hiện ${f * 10} dao động toàn phần trong 10 giây. Tần số f bằng bao nhiêu Hz?`,
        options: [`${f} Hz`, `${f * 2} Hz`, `${Math.max(1, f - 1)} Hz`],
        accepted: [String(f), `${f} Hz`, `${f}Hz`],
        correctIdx: 0,
        hintVi: 'Tần số f = số dao động N chia cho khoảng thời gian t (giây).',
        steps: [`Áp dụng f = N / t = ${f * 10} / 10 = ${f} Hz.`],
        sourceLabel: 'Vật Lý Biến Thiên',
      };
    }
    if (subjectCode === 'TIN_HOC') {
      const n = 4 + Math.floor(Math.random() * 4);
      const ans = Math.pow(2, n);
      return {
        prompt: `Thuật toán tìm kiếm nhị phân (Binary Search) trên mảng đã sắp xếp ${ans} phần tử cần tối đa bao nhiêu bước so sánh chính?`,
        options: [`${n} bước`, `${ans / 2} bước`, `${n + 4} bước`],
        accepted: [String(n), `${n} bước`],
        correctIdx: 0,
        hintVi: 'Mỗi bước chia đôi tập tìm kiếm, nên xấp xỉ log2(N).',
        steps: [`log2(${ans}) = ${n} bước.`],
        sourceLabel: 'Tin Học Biến Thiên',
      };
    }
    // TOAN dynamic derivative / linear / quadratic root
    const xVal = b;
    const rhs = a * xVal + 3;
    return {
      prompt: `[Toán AI] Tìm nghiệm x của phương trình bậc nhất ${a}x + 3 = ${rhs} (hoặc cực trị f'(x) = ${a}x - ${a * xVal} = 0):`,
      options: [`x = ${xVal}`, `x = ${xVal + 2}`, `x = ${Math.max(0, xVal - 1)}`],
      accepted: [String(xVal), `x=${xVal}`, `x = ${xVal}`],
      correctIdx: 0,
      hintVi: `Chuyển vế 3 sang phải rồi chia hai vế cho ${a}.`,
      steps: [`${a}x = ${rhs} - 3 = ${rhs - 3}`, `x = ${rhs - 3} / ${a} = ${xVal}`],
      sourceLabel: 'Toán THPT Biến Thiên',
    };
  }

  // Context-aware local coach reply (so NPCs NEVER repeat 1 dead fallback sentence!)
  const npcHistories = {};
  const npcTipCounters = {};
  function buildContextualNpcReply(npc, userQuestion, isCycle = false) {
    const q = String(userQuestion || '').toLowerCase();
    const id = npc.id;
    if (isCycle || !userQuestion) {
      const cycleBank = {
        'minh-barista': [
          'Mẻ Cold Brew vừa xong! Bấm "Cửa hàng & Đồ" để mua Cold Brew (+20 ATK) hoặc bán lại đồ dư lấy 60% Xu.',
          'Bạn có thể ngồi ghế gần Bàn Nhóm [F] hoặc ghé Phòng Nhóm xem phòng bạn bè đang học.',
        ],
        'linh-ban-hoc': [
          'Nhịp Pomodoro chuẩn là 25p tập trung sâu + 5p đứng dậy uống nước. Ngồi ghế [F] rồi bấm Bắt đầu học nhé!',
          'Mẹo ghi nhớ: xong 1 câu khó, tóm tắt công thức cốt lõi thành 1 dòng ngắn vào vở nháp.',
        ],
        'thay-kien-toan': [
          'Toán 10–12 hay mất điểm vì quên ĐKXĐ (mẫu khác 0, biểu thức trong căn >= 0). Hãy kiểm tra trước khi biến đổi!',
          'Thử bước vào Cổng Sáng sang Sân Đấu Boss rồi bấm "Tạo câu Boss AI" môn Toán cùng thầy nhé.',
        ],
        'ong-hoa-ngu-van': [
          'Nghị luận văn học hay nằm ở dẫn chứng nguyên văn ngắn mà đắt. Trò đừng kể lể tóm tắt lại cốt truyện!',
          'Gặp đề đọc hiểu, gạch ngay từ khóa hỏi ("biện pháp tu từ", "tác dụng", "thông điệp") rồi trả lời trúng trọng tâm.',
        ],
        'anh-khoa-it': [
          'Khi code hoặc làm Tin học, test ngay trường hợp biên N = 0, N = 1 hoặc mảng đã sắp xếp để tránh TLE O(n^2)!',
          'Đăng nhập cùng tài khoản App để tạo Phòng học trên Web và đồng bộ XP về điện thoại Android/iOS.',
        ],
        'ms-vy-anh': [
          'Gặp bài đọc hiểu Tiếng Anh, đọc câu hỏi trước để khoanh từ khóa (scanning) thay vì dịch từng chữ một!',
          'Với câu từ vựng, chú ý collocation và tiền tố/hậu tố để đoán nghĩa nhanh.',
        ],
        'boss-dao-ham': [
          'Muốn thắng ta nhanh? Hãy chọn đúng môn sở trường, gõ đáp án kèm Cold Brew từ Quầy Barista!',
        ],
      };
      const arr = cycleBank[id] || [npc.greeting];
      const idx = (npcTipCounters[id] || 0) % arr.length;
      npcTipCounters[id] = idx + 1;
      return arr[idx];
    }

    // Khi chưa đăng nhập hoặc mất kết nối tới backend AI, thông báo trung thực thay vì giả câu trả lời AI lệch chủ đề!
    return `[Chưa kết nối Gemini AI] Vui lòng Đăng nhập ở góc trên (hoặc kiểm tra kết nối máy chủ api.ieltsoasis.site) để ${npc.name} trả lời trực tiếp câu hỏi "${userQuestion.slice(0, 48)}" bằng AI thật!`;
  }

  // Asset Cache Manager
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
      return cleaned;
    },
  };

  // State persisted separately per logged-in UID (fallback guest scope when logged out)
  function ecoStorageKey(uidOverride) {
    const uid = uidOverride !== undefined ? uidOverride : (state?.auth?.uid || 'guest');
    return `mindclock_web_cafe_eco_v2_${uid || 'guest'}`;
  }

  function loadEcoState(uid) {
    try {
      const raw = localStorage.getItem(ecoStorageKey(uid));
      if (raw) return JSON.parse(raw);
    } catch (_) {}
    return null;
  }

  function reloadEcoForCurrentUser() {
    const saved = loadEcoState();
    state.coins = saved?.coins ?? 20;
    state.inventory = saved?.inventory ?? { 'battle-cold-brew': 1 };
    state.storyDone = saved?.storyDone ?? {};
    state.stageLevel = Math.max(1, Number(saved?.stageLevel || 1));
    state.clearedStages = Math.max(0, Number(saved?.clearedStages || 0));
    saveEcoState();
    updateStoryBanner();
  }

  const state = {
    heroId: 'an-nhien',
    mapId: 'cafe-main',
    x: 212,
    y: 484,
    facingRight: true,
    sprint: false,
    seated: null,
    showHitboxes: false,
    walkFrame: 0,
    walkTimer: 0,
    vx: 0,
    vy: 0,
    camX: 480,
    camY: 270,
    camZoom: 1.0,
    camRpgMode: false,
    hitStopUntil: 0,
    bossHitFlashUntil: 0,
    hazardZones: [],
    hazardSpawnTimer: 3.2,
    servedDrinkId: null,
    clockStyle: 'alarm_teal',
    studyGoal: 'Giải trọn 10 câu trọng tâm & ghi công thức',
    pendingRoomTarget: null,
    autoTarget: null,
    autoPath: [],
    pendingNpc: null,
    keys: new Set(),
    shopFilter: 'all',
    coins: 20,
    stageLevel: 1,
    clearedStages: 0,
    activeBoss: null,
    activeMentorNpc: null,
    inventory: { 'battle-cold-brew': 1 },
    activeBuffAtk: 0,
    activeBuffCoin: 0,
    storyDone: {},
    timerRunning: false,
    timerSec: 25 * 60,
    activeStudySessionId: null,
    studyStartSec: 25 * 60,
    bossActive: false,
    bossMaxHp: 100,
    bossHp: 100,
    playerHp: 100,
    playerArmor: 50,
    playerQi: 0,
    selectedSkillSlot: 'basic',
    bossDifficulty: 1.0,
    groupEventWave: 0,
    currentBossQ: null,
    projectile: null,
    impact: null,
    particles: [],
    fxBursts: [],
    playerAnim: { pose: null, until: 0 },
    npcAnim: { pose: null, until: 0 },
    shakeTime: 0,
    dustCooldown: 0,
    bgmVol: 0.55,
    sfxVol: 0.80,
    muted: false,
    bgmAudio: null,
    typewriterTimer: null,
    auth: null,
    meProfile: null,
    pickedBadgeId: 'tan_binh',
    portalLatchUntil: 0,
    dynamicLinesCache: {},
  };

  function saveEcoState() {
    try {
      localStorage.setItem(
        ecoStorageKey(),
        JSON.stringify({
          coins: state.coins,
          inventory: state.inventory,
          storyDone: state.storyDone,
          stageLevel: state.stageLevel,
          clearedStages: state.clearedStages,
        })
      );
    } catch (_) {}
    const stageEl = document.getElementById('hud-stage');
    if (stageEl) stageEl.textContent = `Ải ${state.stageLevel} · Đã vượt ${state.clearedStages}`;
    const el = document.getElementById('hud-coins');
    if (el) el.textContent = `Xu Cafe: ${state.coins}`;
    const shopLabel = document.getElementById('shop-coins-label');
    if (shopLabel) shopLabel.textContent = `Xu hiện có: ${state.coins}`;
    const miniStage = document.getElementById('hud-stage-mini');
    if (miniStage) miniStage.textContent = `Ải ${state.stageLevel} · Vượt ${state.clearedStages}`;
    const miniCoins = document.getElementById('hud-coins-mini');
    if (miniCoins) miniCoins.textContent = `🪙 ${state.coins}`;
    const hpFill = document.getElementById('hud-hp-fill');
    if (hpFill) hpFill.style.width = `${Math.max(0, Math.min(100, state.playerHp))}%`;
    const miniAvatar = document.getElementById('hud-hero-avatar');
    if (miniAvatar) miniAvatar.src = `/cafe-assets/characters/${state.heroId}/idle-0.png`;
    const miniLabel = document.getElementById('hud-hero-label');
    if (miniLabel) {
      const heroSel = document.getElementById('select-hero');
      const heroOpt = heroSel?.selectedOptions?.[0]?.textContent?.split('(')[0]?.trim();
      miniLabel.textContent = state.meProfile?.alias || heroOpt || 'Bạn';
    }
  }

  function pushToast(message) {
    const stack = document.getElementById('toast-stack');
    if (!stack) return;
    const node = document.createElement('div');
    node.className = 'toast-item';
    node.textContent = message;
    stack.appendChild(node);
    setTimeout(() => node.remove(), 4200);
  }

  function completeStoryChapter(chapId) {
    if (state.storyDone[chapId]) return;
    const chapters = getStoryChapters();
    const chap = chapters.find((c) => c.id === chapId);
    if (!chap) return;
    state.storyDone[chapId] = true;
    state.coins += chap.rewardCoins;
    saveEcoState();
    playSfx('victory_fanfare.wav');
    pushToast(`🎉 Hoàn thành ${chap.title}! +${chap.rewardCoins} Xu Cafe`);
    updateStoryBanner();
  }

  function updateStoryBanner() {
    const chapters = getStoryChapters();
    const doneCount = chapters.filter((c) => state.storyDone[c.id]).length;
    const next = chapters.find((c) => !state.storyDone[c.id]);
    const pill = document.getElementById('story-chapter-pill');
    const txt = document.getElementById('story-objective-text');
    const btn = document.getElementById('btn-open-story');
    if (btn) btn.textContent = `Cốt truyện (${doneCount}/${chapters.length})`;
    if (next) {
      if (pill) pill.textContent = next.title;
      if (txt) txt.textContent = `${next.desc} (Thưởng +${next.rewardCoins} Xu)`;
    } else {
      if (pill) pill.textContent = 'Hoàn thành 4/4 Chương MindClock!';
      if (txt) txt.textContent = 'Bạn đã hoàn tất hành trình hôm nay · Tiếp tục luyện Boss & BXH Tuần!';
    }
  }

  async function runEngineBootSequence() {
    const bootEl = document.getElementById('stage-boot-overlay');
    const fillEl = document.getElementById('boot-progress-fill');
    const pctEl = document.getElementById('boot-percent-text');
    const statusEl = document.getElementById('boot-status-text');
    if (!bootEl) return;

    const preloadImgs = [
      '/cafe-assets/maps/cafe-main.png',
      '/cafe-assets/maps/solo-study-room.png',
      '/cafe-assets/maps/group-study-room.png',
      '/cafe-assets/maps/boss-arena.png',
      `/cafe-assets/characters/${state.heroId}/idle-0.png`,
      '/cafe-assets/characters/boss-dao-ham/idle-0.png',
      '/cafe-assets/characters/boss-ngu-phap/idle-0.png',
      '/cafe-assets/characters/boss-phan-ung/idle-0.png',
      '/cafe-assets/ui/victory-banner-frame.png',
      '/cafe-assets/ui/stage-clear-frame.png',
      '/cafe-assets/ui/defeat-banner-frame.png',
      '/cafe-assets/ui/match-vs-crest.png',
      '/cafe-assets/fx/slash_teal/fx-1.png',
      '/cafe-assets/fx/counter_amber/fx-1.png',
      '/cafe-assets/fx/heal_emerald/fx-1.png',
      '/cafe-assets/fx/victory_burst/fx-1.png',
      '/cafe-assets/fx/focus_halo/fx-2.png',
      '/cafe-assets/fx/walk_dust/fx-1.png',
    ];
    let done = 0;
    let skipped = false;
    const updateBar = () => {
      const pct = Math.min(100, Math.round((done / preloadImgs.length) * 100));
      if (fillEl) fillEl.style.width = `${Math.max(10, pct)}%`;
      if (pctEl) pctEl.textContent = `${pct}%`;
      if (statusEl) {
        statusEl.textContent = pct >= 100
          ? 'Đã nạp xong bản đồ, nhân vật, Boss & khung 2D!'
          : `Đang nạp tài nguyên đồ họa & âm thanh (${done}/${preloadImgs.length})...`;
      }
    };
    updateBar();

    document.getElementById('btn-boot-skip')?.addEventListener('click', () => {
      skipped = true;
      bootEl.classList.add('hidden');
    }, { once: true });

    await Promise.all(
      preloadImgs.map((src) => new Promise((resolve) => {
        const im = WebAssetCache.getImage(`boot:${src}`, src);
        if (im.complete) {
          done += 1;
          updateBar();
          resolve();
          return;
        }
        const finish = () => {
          done += 1;
          updateBar();
          resolve();
        };
        im.addEventListener('load', finish, { once: true });
        im.addEventListener('error', finish, { once: true });
      }))
    );
    if (!skipped && !prefersReducedMotion()) {
      await new Promise((r) => setTimeout(r, 260));
    }
    bootEl.classList.add('hidden');
  }

  async function showStageLoading(message, durationMs = 420, vsContext = null) {
    const overlay = document.getElementById('stage-loading-overlay');
    const label = document.getElementById('stage-loading-text');
    const meta = document.getElementById('stage-loading-meta');
    const fill = document.getElementById('stage-loading-fill');
    const pctEl = document.getElementById('stage-loading-pct');
    const vsCard = document.getElementById('vs-loading-card');
    const logo = document.getElementById('stage-loading-logo');
    if (!overlay) return;
    if (label) label.textContent = message;
    if (vsContext && vsCard) {
      vsCard.classList.remove('hidden');
      logo?.classList.add('hidden');
      const heroImg = document.getElementById('vs-hero-img');
      const heroName = document.getElementById('vs-hero-name');
      const bossImg = document.getElementById('vs-boss-img');
      const bossName = document.getElementById('vs-boss-name');
      if (heroImg) heroImg.src = `/cafe-assets/characters/${state.heroId}/idle-0.png`;
      if (heroName) heroName.textContent = state.meProfile?.alias || 'Bạn';
      if (bossImg) bossImg.src = `/cafe-assets/characters/${vsContext.boss.bossSpriteId}/idle-0.png`;
      if (bossName) bossName.textContent = vsContext.boss.bossName;
      if (meta) {
        meta.textContent = `Ải ${vsContext.stageLevel} · Trọng tài: ${vsContext.mentor.name} · Mẹo: ${vsContext.boss.tip}`;
        meta.classList.remove('hidden');
      }
    } else {
      vsCard?.classList.add('hidden');
      meta?.classList.add('hidden');
      logo?.classList.remove('hidden');
    }

    if (fill) fill.style.width = '20%';
    if (pctEl) pctEl.textContent = '20%';
    overlay.classList.remove('hidden');

    const stepWait = Math.max(80, Math.round(durationMs / 3));
    await new Promise((r) => setTimeout(r, stepWait));
    if (fill) fill.style.width = '64%';
    if (pctEl) pctEl.textContent = '64%';
    await new Promise((r) => setTimeout(r, stepWait));
    if (fill) fill.style.width = '100%';
    if (pctEl) pctEl.textContent = '100%';
    await new Promise((r) => setTimeout(r, Math.max(60, durationMs - stepWait * 2)));
    overlay.classList.add('hidden');
  }

  const canvas = document.getElementById('cafe-canvas');
  const ctx = canvas ? canvas.getContext('2d') : null;

  // Audio helpers (gain = slider^2)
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

  // Typewriter Vietsub (clean multi-sentence wrap up to 2 lines x 58 chars)
  function wrapLines(text) {
    const words = String(text || '').trim().split(/\s+/);
    const lines = ['', ''];
    let idx = 0;
    for (const w of words) {
      if ((lines[idx] + ' ' + w).trim().length <= 58) {
        lines[idx] = (lines[idx] + ' ' + w).trim();
      } else if (idx === 0) {
        idx = 1;
        lines[1] = w;
      } else {
        lines[1] = (lines[1] + ' ' + w).trim().slice(0, 74);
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
    }, 18);
  }

  async function prewarmNpcLine(npcId) {
    const subj = state.studySubject || 'TOAN';
    const cacheKey = `${npcId}:${subj}`;
    if (!state.auth?.idToken || state.dynamicLinesCache[cacheKey]) return;
    try {
      const res = await fetchWithAuth('/v1/cafe/npc/dynamic-lines', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          npcId,
          gradeLevel: state.meProfile?.gradeLevel || 'Lớp 11',
          subjectCode: subj,
          scenarios: ['cafe_greeting', 'deep60_pass', 'break5m_ask'],
        }),
      });
      if (res.ok) {
        const data = await res.json();
        if (data.linesByScenario) {
          state.dynamicLinesCache[cacheKey] = Object.values(data.linesByScenario).flat().filter(Boolean);
        }
      }
    } catch (_) {}
  }

  function renderNpcRoleplayActions(npc) {
    const bar = document.getElementById('vietsub-roleplay-actions');
    if (!bar) return;
    bar.replaceChildren();
    const addAct = (label, cls, fn) => {
      const b = document.createElement('button');
      b.type = 'button';
      b.className = `btn btn--xs ${cls}`;
      b.textContent = label;
      b.addEventListener('click', fn);
      bar.appendChild(b);
    };
    const subjMap = {
      'thay-kien-toan': 'TOAN',
      'ong-hoa-ngu-van': 'NGU_VAN',
      'anh-hai-ly': 'VAT_LY',
      'gia-huy': 'TIENG_ANH',
      'ms-vy-anh': 'TIENG_ANH',
      'chi-trang-hoa': 'HOA_HOC',
      'anh-nam-sinh': 'SINH_HOC',
      'bac-minh-su': 'LICH_SU',
      'co-ha-dia': 'DIA_LY',
      'coach-an-dgnl': 'GDCD',
    };
    if (npc.id === 'minh-barista') {
      addAct('Mở Quầy Mua/Bán Đồ', 'btn--sunrise', () => {
        renderShop();
        document.getElementById('shop-dialog')?.showModal();
      });
      addAct('Mua nhanh Cold Brew (12 Xu)', 'btn--teal', () => {
        if (state.coins < 12) {
          pushToast(`Cần 12 Xu Cafe (bạn có ${state.coins} Xu).`);
          return;
        }
        state.coins -= 12;
        state.inventory['battle-cold-brew'] = (state.inventory['battle-cold-brew'] || 0) + 1;
        state.servedDrinkId = 'battle-cold-brew';
        playSfx('order_drink.wav');
        saveEcoState();
        completeStoryChapter('c1');
        pushToast('Đã mua Cold Brew Tỉnh Táo (-12 Xu)!');
      });
    } else if (npc.id === 'linh-ban-hoc' || npc.id === 'anh-khoa-it') {
      addAct('Mở Hub Phòng Học', 'btn--teal', () => openRoomHubDialog());
      addAct('Ngồi học tập trung ngay', 'btn--sunrise', () => {
        document.getElementById('vietsub-box')?.classList.add('hidden');
        if (!state.timerRunning) document.getElementById('btn-timer-toggle')?.click();
      });
    } else if (npc.id === 'khoi-chuyen-sinh') {
      addAct('Bước vào Sân Boss AI', 'btn--sunrise', () => {
        document.getElementById('vietsub-box')?.classList.add('hidden');
        switchMap('boss-arena');
      });
      addAct('Mở Hub Phòng Học', 'btn--teal', () => openRoomHubDialog());
    } else if (npc.id === 'bao-thach-thuc') {
      addAct('Khai Cuộc Boss Ngay', 'btn--sunrise', () => {
        document.getElementById('vietsub-box')?.classList.add('hidden');
        startBossMode({ randomize: true });
      });
      addAct('Mở Cửa hàng Buff', 'btn--outline', () => {
        renderShop();
        document.getElementById('shop-dialog')?.showModal();
      });
    } else if (subjMap[npc.id]) {
      const subj = subjMap[npc.id];
      const subjLabelMap = {
        TOAN: 'Toán',
        VAT_LY: 'Vật lí',
        VAT_LI: 'Vật lí',
        HOA_HOC: 'Hóa học',
        TIENG_ANH: 'Tiếng Anh',
        NGU_VAN: 'Ngữ văn',
        SINH_HOC: 'Sinh học',
        LICH_SU: 'Lịch sử',
        DIA_LY: 'Địa lí',
        TIN_HOC: 'Tin học',
      };
      const subjVi = subjLabelMap[subj] || subj;
      addAct(`Đấu Boss AI (${subjVi})`, 'btn--sunrise', () => {
        const bSel = document.getElementById('boss-subject-select');
        if (bSel) bSel.value = subj;
        document.getElementById('vietsub-box')?.classList.add('hidden');
        startBossMode();
      });
      addAct(`Đặt đồng hồ môn ${subjVi}`, 'btn--outline', () => {
        const sSel = document.getElementById('study-subject-select');
        if (sSel) sSel.value = subj;
        state.studySubject = subj;
        pushToast(`Đã chọn môn ${subjVi} cho bộ đếm giờ học!`);
      });
    } else if (npc.id.startsWith('boss-')) {
      addAct('Chiến Đấu Boss AI', 'btn--sunrise', () => startBossMode());
      addAct('Mở Cửa hàng Buff', 'btn--outline', () => {
        renderShop();
        document.getElementById('shop-dialog')?.showModal();
      });
    }
  }

  function openNpc(npc) {
    playSfx('chat_pop.wav');
    state.activeNpc = npc;
    const npcSubjEl = document.getElementById('npc-subject-select');
    if (npcSubjEl) npcSubjEl.value = state.studySubject || 'TOAN';
    const cacheKey = `${npc.id}:${state.studySubject || 'TOAN'}`;
    const cached = state.dynamicLinesCache[cacheKey];
    const line = Array.isArray(cached) && cached.length
      ? cached[Math.floor(Math.random() * cached.length)]
      : npc.greeting;
    showVietsub(`${npc.name} (${npc.role || 'NPC'})`, line);
    renderNpcRoleplayActions(npc);
    if (npc.id === 'minh-barista') completeStoryChapter('c1');
    if (state.auth?.idToken) prewarmNpcLine(npc.id);
    if (npc.id.startsWith('boss-')) {
      startBossMode();
    }
  }

  // Feet-hitbox physics + corner nudge
  function hitsCollider(nx, ny, map) {
    const rx = 14;
    const ry = 8;
    for (const c of map.colliders) {
      if (nx + rx > c.x && nx - rx < c.x + c.w && ny + ry > c.y && ny - ry < c.y + c.h) {
        return true;
      }
    }
    return false;
  }

  function moveBy(dx, dy) {
    if (state.seated) state.seated = null;
    const map = MAPS[state.mapId];
    if (!map) return;
    if (dx !== 0) state.facingRight = dx > 0;
    const speed = state.sprint ? 265 : 175;
    const stepX = dx * speed;
    const stepY = dy * speed;

    const nx = Math.max(24, Math.min(936, state.x + stepX));
    if (!hitsCollider(nx, state.y, map)) {
      state.x = nx;
    } else if (Math.abs(dx) > 0.01 && Math.abs(dy) < 0.01) {
      for (const nudge of [-8, 8, -14, 14]) {
        const candY = Math.max(60, Math.min(510, state.y + Math.sign(nudge) * 2.5));
        if (!hitsCollider(nx, state.y + nudge, map) && !hitsCollider(state.x, candY, map)) {
          state.y = candY;
          break;
        }
      }
    }

    const ny = Math.max(60, Math.min(510, state.y + stepY));
    if (!hitsCollider(state.x, ny, map)) {
      state.y = ny;
    } else if (Math.abs(dy) > 0.01 && Math.abs(dx) < 0.01) {
      for (const nudge of [-10, 10, -18, 18]) {
        const candX = Math.max(24, Math.min(936, state.x + Math.sign(nudge) * 2.5));
        if (!hitsCollider(state.x + nudge, ny, map) && !hitsCollider(candX, state.y, map)) {
          state.x = candX;
          break;
        }
      }
    }

    if (Date.now() > state.portalLatchUntil) {
      for (const p of map.portals) {
        if (state.x >= p.x && state.x <= p.x + p.w && state.y >= p.y && state.y <= p.y + p.h) {
          state.portalLatchUntil = Date.now() + 1400;
          switchMap(p.toMap);
          break;
        }
      }
    }
  }

  function nearestSeat() {
    const map = MAPS[state.mapId];
    let best = null;
    let bestD = 48 * 48;
    for (const s of map.seats || []) {
      const d = (s.x - state.x) ** 2 + (s.y - state.y) ** 2;
      if (d < bestD) {
        bestD = d;
        best = s;
      }
    }
    return best;
  }

  function toggleSitNearest() {
    if (state.seated) {
      state.seated = null;
      pushToast('Đã đứng dậy khỏi bàn học.');
      return;
    }
    const seat = nearestSeat();
    if (!seat) {
      pushToast('Hãy đi tới gần một chiếc ghế trống rồi bấm [F] để ngồi học.');
      return;
    }
    state.seated = seat;
    state.x = seat.x;
    state.y = seat.y;
    state.autoTarget = null;
    playSfx('chat_pop.wav');
    pushToast(`Đang ngồi tại ${seat.label} — tập trung sâu!`);
  }

  function nearestNpc() {
    const map = MAPS[state.mapId];
    let best = null;
    let bestD = 92 * 92;
    for (const npc of map.npcs) {
      const nx = npc.rx ?? npc.x;
      const ny = npc.ry ?? npc.y;
      const d = (nx - state.x) ** 2 + (ny - state.y) ** 2;
      if (d < bestD) {
        bestD = d;
        best = npc;
      }
    }
    return best;
  }

  const SOLO_MENTOR_BY_SUBJECT = {
    TOAN: { id: 'thay-kien-toan', name: 'Thầy Kiên Toán', role: 'Cố vấn Toán THPT', greeting: 'Phòng yên tĩnh rồi! Thầy phụ trách đồng hành môn Toán cùng em trong phiên này.' },
    VAT_LY: { id: 'anh-hai-ly', name: 'Anh Hải Lý', role: 'Cố vấn Vật lí THPT', greeting: 'Đặt đồng hồ xong chưa? Vướng công thức Lý hay dao động/điện cứ gọi anh.' },
    VAT_LI: { id: 'anh-hai-ly', name: 'Anh Hải Lý', role: 'Cố vấn Vật lí THPT', greeting: 'Đặt đồng hồ xong chưa? Vướng công thức Lý hay dao động/điện cứ gọi anh.' },
    HOA_HOC: { id: 'chi-trang-hoa', name: 'Chị Trang Hóa', role: 'Cố vấn Hóa học THPT', greeting: 'Chào em! Phiên này mình chỉ tập trung Hóa học — cần cân bằng phương trình cứ hỏi chị nhé.' },
    SINH_HOC: { id: 'anh-nam-sinh', name: 'Anh Nam Sinh', role: 'Cố vấn Sinh học THPT', greeting: 'Anh ở đây hỗ trợ riêng môn Sinh học — cứ bình tĩnh giải trọn đề.' },
    NGU_VAN: { id: 'ong-hoa-ngu-van', name: 'Ông Hòa Văn', role: 'Cố vấn Ngữ văn THPT', greeting: 'Chậm một nhịp đọc kỹ ngữ liệu Ngữ văn nhé, cần gợi ý dàn ý cứ hỏi ta.' },
    LICH_SU: { id: 'bac-minh-su', name: 'Bác Minh Sử', role: 'Cố vấn Lịch sử THPT', greeting: 'Gắn từng mốc sự kiện thật chắc, cần rà lại bối cảnh Lịch sử thì gọi bác.' },
    DIA_LY: { id: 'co-ha-dia', name: 'Cô Hà Địa', role: 'Cố vấn Địa lí THPT', greeting: 'Soi kỹ Atlat và bảng số liệu Địa lí nhé, cô hỗ trợ ngay tại đây.' },
    TIN_HOC: { id: 'anh-khoa-it', name: 'Anh Khoa IT', role: 'Cố vấn Tin học THPT', greeting: 'Cần rà thuật toán hay SQL/Python cứ hỏi anh trực tiếp trong phòng Solo này.' },
    TIENG_ANH: { id: 'ms-vy-anh', name: 'Ms. Vy Anh', role: 'Cố vấn Tiếng Anh THPT', greeting: 'Focus strictly on English today — hỏi chị bất kỳ câu ngữ pháp hoặc đọc hiểu nào!' },
    GDCD: { id: 'coach-an-dgnl', name: 'Coach An ĐGNL', role: 'Cố vấn GDKT & PL', greeting: 'Ôn GDKT&PL / ĐGNL trọn phiên thật tập trung nhé!' },
  };

  function syncSoloRoomSubjectNpc() {
    const soloMap = MAPS['solo-study-room'];
    if (!soloMap) return;
    const subj = (state.studySubject || 'TOAN').toUpperCase();
    const spec = SOLO_MENTOR_BY_SUBJECT[subj] || SOLO_MENTOR_BY_SUBJECT.TOAN;
    soloMap.npcs = [
      { id: spec.id, name: spec.name, subjectCode: subj, x: 678, y: 315, role: spec.role, greeting: spec.greeting },
    ];
  }

  async function switchMap(mapId, opts = {}) {
    if (!MAPS[mapId]) return;
    if ((mapId === 'solo-study-room' || mapId === 'group-study-room') && !opts.confirmed && state.mapId !== mapId) {
      state.autoTarget = null;
      state.autoPath = [];
      state.keys.clear();
      const sel = document.getElementById('select-map');
      if (sel) sel.value = state.mapId;
      openRoomEntrySetup(mapId);
      return;
    }
    state.seated = null;
    state.autoTarget = null;
    state.autoPath = [];
    state.pendingNpc = null;
    state.hazardZones = [];
    state.vx = 0;
    state.vy = 0;
    await showStageLoading(`Đang vào ${MAPS[mapId].title}...`, 340);
    state.mapId = mapId;
    if (mapId === 'solo-study-room') syncSoloRoomSubjectNpc();
    state.x = MAPS[mapId].spawn.x;
    state.y = MAPS[mapId].spawn.y;
    state.camX = state.x;
    state.camY = state.y;
    const sel = document.getElementById('select-map');
    if (sel) sel.value = mapId;
    const keep = new Set([`map:${mapId}`, `hero:${state.heroId}:idle`, `hero:${state.heroId}:walk0`, `hero:${state.heroId}:walk1`]);
    WebAssetCache.cleanInactive(keep);
    syncInRoomClockUi();
    if (mapId === 'group-study-room') completeStoryChapter('c3');
    if (mapId === 'solo-study-room' || mapId === 'group-study-room') {
      const guide = MAPS[mapId].npcs[0];
      if (guide) {
        showVietsub(guide.name, `Đã đặt Đồng hồ lên bàn (${SUBJECT_LABELS_VI[state.studySubject] || state.studySubject}). Mục tiêu: ${state.studyGoal}`);
        state.activeNpc = guide;
        renderNpcRoleplayActions(guide);
      }
    }
  }

  // AI Boss Battle (subject-matched random Boss + Mentor NPC + /v1/questions/personalized + stage scaling)
  async function loadBossQuestion({ showLoading = true } = {}) {
    const subj = document.getElementById('boss-subject-select')?.value || state.studySubject || 'TOAN';
    state.studySubject = subj;
    if (!state.activeBoss || state.activeBoss.subjectCode !== subj) {
      pickBossForSubject(subj);
    }
    const { boss, mentor } = { boss: state.activeBoss, mentor: state.activeMentorNpc };
    if (showLoading) {
      await showStageLoading(
        `Đang vào trận Ải ${state.stageLevel}: ${boss.bossName} (${SUBJECT_LABELS_VI[subj] || subj})...`,
        480,
        { subjectCode: subj, boss, mentor, stageLevel: state.stageLevel }
      );
    }
    let qObj = null;
    if (state.auth?.idToken) {
      try {
        const res = await fetchWithAuth('/v1/bosses/encounter', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            subjectCode: subj,
            gradeLevel: state.meProfile?.gradeLevel || 'Lớp 12',
            bossLevel: state.stageLevel || 1,
            playerLevel: Math.max(1, Number(state.meProfile?.level || 1)),
            includeSolutionForPractice: true,
          }),
        });
        if (res.ok) {
          const data = await res.json();
          const qs = Array.isArray(data.questions) ? data.questions : [];
          const mcqItem = qs.find((it) => it.questionFormat === 'MULTIPLE_CHOICE') || qs[0];
          if (mcqItem && Array.isArray(mcqItem.options) && mcqItem.options.length >= 4) {
            const cIdx = Number(mcqItem.correctIndex || 0);
            const passagePrefix = mcqItem.contextPassageVi ? `${mcqItem.contextPassageVi}\n` : '';
            const solSteps = Array.isArray(mcqItem.solution?.stepByStepVi) ? mcqItem.solution.stepByStepVi : [];
            qObj = {
              prompt: `[${data.aiGenerated ? 'Gemini AI Live' : 'QĐ 764 Chuẩn'} · Tuần ${data.schoolWeek || 14} · ${mcqItem.topicTitleVi || subj}] ${passagePrefix}${mcqItem.stem}`,
              options: mcqItem.options.slice(0, 4),
              accepted: [String(mcqItem.options[cIdx] || '').trim().toLowerCase()],
              correctIdx: cIdx,
              hintVi: mcqItem.solution?.howToFixVi || boss.tip || 'Phân tích dữ kiện thực tế từng bước.',
              steps: solSteps,
              sourceLabel: data.boss?.bossNameVi || boss.bossName,
            };
          }
        }
      } catch (_) {}
    }
    if (!qObj) qObj = buildDynamicFallbackBossQuestion(subj);
    state.currentBossQ = qObj;
    renderBossPanel();
  }

  function renderBossBuffBar() {
    const bar = document.getElementById('boss-buff-bar');
    if (!bar) return;
    bar.replaceChildren();
    for (const item of SHOP_ITEMS) {
      const qty = state.inventory[item.id] || 0;
      if (qty <= 0) continue;
      const b = document.createElement('button');
      b.type = 'button';
      b.className = 'btn btn--xs btn--outline';
      b.textContent = `Dùng ${item.name} (x${qty})`;
      b.addEventListener('click', () => useInventoryItem(item.id));
      bar.appendChild(b);
    }
  }

  function renderBossPanel() {
    const panel = document.getElementById('boss-panel');
    const q = state.currentBossQ;
    if (!panel || !q) return;
    panel.classList.remove('hidden');
    const bossTitle = state.activeBoss?.bossName || q.sourceLabel;
    document.getElementById('boss-name').textContent = `Ải ${state.stageLevel} · ${bossTitle}`;
    document.getElementById('boss-hp-text').textContent =
      `Boss: ${state.bossHp}/${state.bossMaxHp} HP · Bạn: ${state.playerHp} HP · Giáp: ${state.playerArmor}/50 · Qi: ${state.playerQi}/3${state.activeBuffAtk ? ` (+${state.activeBuffAtk} ATK)` : ''}`;
    document.getElementById('boss-question-prompt').textContent = q.prompt;
    document.getElementById('boss-feedback').textContent = `Cố vấn ${state.activeMentorNpc?.name || 'MindClock'}: ${q.hintVi}`;
    updateBossSkillButtons();
    renderBossBuffBar();

    const opts = document.getElementById('boss-options');
    opts.replaceChildren();
    q.options.forEach((opt, idx) => {
      const b = document.createElement('button');
      b.type = 'button';
      b.className = 'btn btn--sm btn--outline';
      b.textContent = opt;
      b.addEventListener('click', () => resolveBossAttempt(idx === q.correctIdx));
      opts.appendChild(b);
    });
  }

  function updateBossSkillButtons() {
    const s0 = document.getElementById('btn-skill-0');
    const s1 = document.getElementById('btn-skill-1');
    const s2 = document.getElementById('btn-skill-2');
    if (!s0 || !s1 || !s2) return;
    if (state.selectedSkillSlot === 'skill1' && state.playerQi < 1) state.selectedSkillSlot = 'basic';
    if (state.selectedSkillSlot === 'skill2' && state.playerQi < 2) state.selectedSkillSlot = 'basic';
    const slots = [
      [s0, 'basic', true],
      [s1, 'skill1', state.playerQi >= 1],
      [s2, 'skill2', state.playerQi >= 2],
    ];
    for (const [btn, key, enabled] of slots) {
      const active = state.selectedSkillSlot === key;
      btn.disabled = !enabled;
      btn.setAttribute('aria-pressed', String(active));
      btn.classList.toggle('btn--primary', active);
    }
  }

  function selectBossSkillSlot(slot) {
    if (slot === 'skill1' && state.playerQi < 1) {
      pushToast('Cần tối thiểu 1 Qi (trả lời đúng 1 câu Đánh thường để tích Qi).');
      return;
    }
    if (slot === 'skill2' && state.playerQi < 2) {
      pushToast('Cần tối thiểu 2 Qi cho Tuyệt Kỹ (52 ST).');
      return;
    }
    state.selectedSkillSlot = slot;
    updateBossSkillButtons();
  }

  function showStageResult({ won, boss, coinsEarned = 0, stars = 3 }) {
    const overlay = document.getElementById('stage-result-overlay');
    const bannerImg = document.getElementById('result-banner-img');
    const titleEl = document.getElementById('result-banner-title');
    const frameEl = document.getElementById('stage-result-panel');
    const starsEl = document.getElementById('result-stars');
    const summaryEl = document.getElementById('result-summary-text');
    const rewardsEl = document.getElementById('result-rewards-pill');
    const nextBtn = document.getElementById('btn-result-next-stage');
    if (!overlay) return;

    state.bossActive = false;
    document.getElementById('boss-panel')?.classList.add('hidden');
    overlay.classList.remove('hidden');

    if (won) {
      if (bannerImg) bannerImg.src = '/cafe-assets/ui/victory-banner-frame.png';
      if (titleEl) titleEl.textContent = `CHIẾN THẮNG · VƯỢT ẢI ${state.stageLevel}!`;
      frameEl?.classList.remove('is-defeat');
      if (starsEl) starsEl.textContent = `${'★'.repeat(stars)}${'☆'.repeat(3 - stars)}`;
      if (summaryEl) {
        summaryEl.textContent = `Bạn cùng ${state.activeMentorNpc?.name || 'cố vấn'} đã hạ gục ${boss.bossName} (${SUBJECT_LABELS_VI[boss.subjectCode] || boss.subjectCode})!`;
      }
      if (rewardsEl) rewardsEl.textContent = `+${coinsEarned} Xu Cafe · Mở khóa Ải ${state.stageLevel + 1}`;
      if (nextBtn) nextBtn.textContent = `Vượt Ải ${state.stageLevel + 1} →`;
    } else {
      if (bannerImg) bannerImg.src = '/cafe-assets/ui/defeat-banner-frame.png';
      if (titleEl) titleEl.textContent = `CHƯA VƯỢT ẢI ${state.stageLevel} · THỬ LẠI!`;
      frameEl?.classList.add('is-defeat');
      if (starsEl) starsEl.textContent = '☆☆☆';
      if (summaryEl) {
        summaryEl.textContent = `${boss.bossName} phản công mạnh! Mẹo của ${state.activeMentorNpc?.name || 'trọng tài'}: ${boss.tip}`;
      }
      if (rewardsEl) rewardsEl.textContent = `Ghé Quầy Barista mua Cold Brew/Matcha để tăng ATK & hồi HP`;
      if (nextBtn) nextBtn.textContent = `Hồi Sức Đấu Lại Ải ${state.stageLevel}`;
    }
  }

  async function startBossMode({ advanceStage = false, randomize = true } = {}) {
    document.getElementById('stage-result-overlay')?.classList.add('hidden');
    if (advanceStage) state.stageLevel += 1;
    const subj = document.getElementById('boss-subject-select')?.value || state.studySubject || 'TOAN';
    if (randomize || !state.activeBoss || state.activeBoss.subjectCode !== subj) {
      pickBossForSubject(subj, state.activeBoss?.bossName || '');
    }
    const diffMult = Number(document.getElementById('boss-difficulty-select')?.value || 1.0);
    state.bossDifficulty = diffMult;
    state.bossActive = true;
    state.bossMaxHp = Math.round((100 + (state.stageLevel - 1) * 25) * diffMult);
    state.bossHp = state.bossMaxHp;
    state.playerHp = 100;
    state.playerArmor = 50;
    state.playerQi = 0;
    state.selectedSkillSlot = 'basic';
    state.hazardZones = [];
    state.hazardSpawnTimer = Math.max(1.8, 3.2 / Math.max(0.8, diffMult));
    state.hitStopUntil = 0;
    state.bossHitFlashUntil = 0;
    saveEcoState();
    if (state.mapId !== 'boss-arena') await switchMap('boss-arena');
    await loadBossQuestion({ showLoading: true });
  }

  function resolveBossAttempt(isCorrect) {
    const fb = document.getElementById('boss-feedback');
    const q = state.currentBossQ;
    const boss = state.activeBoss || pickBossForSubject(state.studySubject || 'TOAN').boss;
    const diffMult = state.bossDifficulty || 1.0;
    if (isCorrect) {
      playSfx('skill_hit.wav');
      let baseDmg = 28;
      let armorGain = 0;
      let hitStopMs = 65;
      if (state.selectedSkillSlot === 'skill1' && state.playerQi >= 1) {
        state.playerQi -= 1;
        baseDmg = 36;
        armorGain = 12;
      } else if (state.selectedSkillSlot === 'skill2' && state.playerQi >= 2) {
        state.playerQi -= 2;
        baseDmg = 52;
        hitStopMs = 85;
      } else {
        state.playerQi = Math.min(3, state.playerQi + 1);
      }
      state.playerArmor = Math.min(50, state.playerArmor + armorGain);
      const dmg = baseDmg + state.activeBuffAtk;
      state.activeBuffAtk = 0;
      state.selectedSkillSlot = 'basic';
      state.bossHp = Math.max(0, state.bossHp - dmg);
      state.playerAnim = { pose: 'cast', until: performance.now() + 560 };
      state.hitStopUntil = performance.now() + hitStopMs;
      state.bossHitFlashUntil = performance.now() + 145;
      state.projectile = { t: 0, fromX: state.x, fromY: state.y - 24, toX: 480, toY: 220 };
      state.impact = { x: 480, y: 195, label: `-${dmg}`, life: 1.0 };
      spawnParticles(480, 210, '#f4b95f', 24, 150);
      playFxBurst(hitStopMs >= 85 ? 'victory_burst' : 'slash_teal', 480, 212, 144, 11);
      triggerBossPanelShake(0.24);
      const stepNote = q?.steps?.length ? ` · Giải thích: ${q.steps.join(' -> ')}` : '';
      fb.textContent = `Chuẩn xác! Gây -${dmg} ST${armorGain ? ` (+${armorGain} Giáp)` : ''} · Qi: ${state.playerQi}/3.${stepNote}`;
      saveEcoState();
      updateBossSkillButtons();
      document.getElementById('boss-hp-text').textContent =
        `Boss: ${state.bossHp}/${state.bossMaxHp} HP · Bạn: ${state.playerHp} HP · Giáp: ${state.playerArmor}/50 · Qi: ${state.playerQi}/3`;
      if (state.bossHp <= 0) {
        playSfx('victory_fanfare.wav');
        const diffRewardScale = diffMult >= 1.5 ? 1.5 : (diffMult >= 1.25 ? 1.25 : 1.0);
        const bonus = Math.round((18 + (state.stageLevel - 1) * 4) * diffRewardScale) + state.activeBuffCoin;
        state.activeBuffCoin = 0;
        state.coins += bonus;
        state.clearedStages += 1;
        saveEcoState();
        state.playerAnim = { pose: 'cheer', until: performance.now() + 1200 };
        state.npcAnim = { pose: 'cheer', until: performance.now() + 1200 };
        spawnParticles(480, 200, '#14b8a6', 36, 220);
        playFxBurst('victory_burst', 480, 200, 168, 9);
        playFxBurst('victory_burst', state.x, state.y - 24, 128, 9);
        completeStoryChapter('c4');
        const stars = state.playerHp >= 75 ? 3 : (state.playerHp >= 45 ? 2 : 1);
        pushToast(`🏆 Vượt Ải ${state.stageLevel} (+${bonus} Xu Cafe)!`);
        setTimeout(() => showStageResult({ won: true, boss, coinsEarned: bonus, stars }), 680);
        return;
      }
      setTimeout(() => loadBossQuestion({ showLoading: false }), 780);
    } else {
      playSfx('defeat_warn.wav');
      const rawBossHit = Math.round((20 + Math.min(10, (state.stageLevel - 1) * 2)) * diffMult);
      const absorbedArmor = Math.min(state.playerArmor, rawBossHit);
      state.playerArmor -= absorbedArmor;
      const hpLoss = rawBossHit - absorbedArmor;
      state.playerHp = Math.max(0, state.playerHp - hpLoss);
      state.npcAnim = { pose: 'cast', until: performance.now() + 650 };
      spawnParticles(state.x, state.y - 24, '#e86a7d', 14, 110);
      playFxBurst('counter_amber', state.x, state.y - 24, 138, 10);
      triggerBossPanelShake(0.20);
      fb.textContent = `Chưa chính xác! ${boss.bossName} phản đòn ${rawBossHit} ST (Giáp đỡ ${absorbedArmor}, HP -${hpLoss}). Gợi ý: ${q?.hintVi || boss.tip}`;
      saveEcoState();
      document.getElementById('boss-hp-text').textContent =
        `Boss: ${state.bossHp}/${state.bossMaxHp} HP · Bạn: ${state.playerHp} HP · Giáp: ${state.playerArmor}/50 · Qi: ${state.playerQi}/3`;
      if (state.playerHp <= 0) {
        setTimeout(() => showStageResult({ won: false, boss, coinsEarned: 0, stars: 0 }), 540);
      }
    }
  }

  const prefersReducedMotion = () =>
    Boolean(window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches);

  function playFxBurst(fxId, x, y, size = 128, fps = 10) {
    if (prefersReducedMotion()) return;
    state.fxBursts.push({ fxId, x, y, size, elapsed: 0, duration: 4 / fps });
    if (state.fxBursts.length > 24) state.fxBursts.splice(0, state.fxBursts.length - 24);
  }

  function spawnParticles(x, y, color, count = 12, spread = 110) {
    if (prefersReducedMotion()) return;
    for (let i = 0; i < count; i++) {
      const angle = Math.random() * Math.PI * 2;
      const spd = (0.35 + Math.random() * 0.65) * spread;
      state.particles.push({
        x,
        y,
        vx: Math.cos(angle) * spd,
        vy: Math.sin(angle) * spd - 24,
        life: 0.45 + Math.random() * 0.35,
        maxLife: 0.8,
        size: 2.5 + Math.random() * 3.5,
        color,
      });
    }
    if (state.particles.length > 140) state.particles.splice(0, state.particles.length - 140);
  }

  function triggerBossPanelShake(sec = 0.24) {
    if (prefersReducedMotion()) return;
    state.shakeTime = Math.max(state.shakeTime, sec);
    const panel = document.getElementById('boss-panel');
    if (panel) {
      panel.classList.remove('is-hit-shake');
      void panel.offsetWidth;
      panel.classList.add('is-hit-shake');
    }
  }

  // Shop & Inventory (Buy / Use / Sell for 60%)
  function renderShop() {
    saveEcoState();
    const grid = document.getElementById('shop-items-grid');
    if (!grid) return;
    document.querySelectorAll('[data-shop-tab]').forEach((btn) => {
      const active = btn.getAttribute('data-shop-tab') === (state.shopFilter || 'all');
      btn.classList.toggle('btn--sunrise', active);
      btn.classList.toggle('btn--outline', !active);
    });
    grid.replaceChildren();
    const visibleItems = SHOP_ITEMS.filter((item) => {
      if (!state.shopFilter || state.shopFilter === 'all') return true;
      return item.category === state.shopFilter;
    });
    for (const item of visibleItems) {
      const qty = state.inventory[item.id] || 0;
      const sellVal = Math.round(item.buy * 0.6);
      const card = document.createElement('div');
      card.className = `shop-card${item.category === 'order' ? ' shop-card--order' : ''}`;
      const top = document.createElement('div');
      top.className = 'shop-card__top';
      const img = document.createElement('img');
      img.src = `/cafe-assets/items/${item.id}.png`;
      img.alt = item.name;
      const meta = document.createElement('div');
      const h4 = document.createElement('h4');
      h4.textContent = `${item.name} (${qty > 0 ? `Có: ${qty}` : 'Chưa có'})`;
      const p = document.createElement('p');
      p.textContent = item.desc;
      meta.append(h4, p);
      top.append(img, meta);

      const btns = document.createElement('div');
      btns.className = 'shop-card__btns';
      const buyBtn = document.createElement('button');
      buyBtn.type = 'button';
      buyBtn.className = 'btn btn--xs btn--sunrise';
      buyBtn.textContent = `Mua (${item.buy} Xu)`;
      buyBtn.addEventListener('click', () => {
        if (state.coins < item.buy) {
          pushToast(`Cần ${item.buy} Xu Cafe (bạn có ${state.coins} Xu). Học hoặc đánh Boss để kiếm thêm!`);
          return;
        }
        state.coins -= item.buy;
        state.inventory[item.id] = (state.inventory[item.id] || 0) + 1;
        playSfx('order_drink.wav');
        saveEcoState();
        completeStoryChapter('c1');
        pushToast(`Đã mua ${item.name} (-${item.buy} Xu)`);
        renderShop();
      });
      btns.appendChild(buyBtn);

      if (qty > 0) {
        const useBtn = document.createElement('button');
        useBtn.type = 'button';
        useBtn.className = 'btn btn--xs btn--teal';
        useBtn.textContent = 'Dùng';
        useBtn.addEventListener('click', () => {
          useInventoryItem(item.id);
          renderShop();
        });
        const sellBtn = document.createElement('button');
        sellBtn.type = 'button';
        sellBtn.className = 'btn btn--xs btn--outline';
        sellBtn.textContent = `Bán (+${sellVal} Xu)`;
        sellBtn.addEventListener('click', () => {
          state.inventory[item.id] -= 1;
          state.coins += sellVal;
          playSfx('chat_pop.wav');
          saveEcoState();
          pushToast(`Đã bán ${item.name} (+${sellVal} Xu Cafe)`);
          renderShop();
        });
        btns.append(useBtn, sellBtn);
      }

      card.append(top, btns);
      grid.appendChild(card);
    }
  }

  function useInventoryItem(itemId) {
    if ((state.inventory[itemId] || 0) <= 0) return;
    const item = SHOP_ITEMS.find((x) => x.id === itemId);
    if (!item) return;
    state.inventory[itemId] -= 1;
    if (item.kind === 'atk') state.activeBuffAtk += item.power;
    if (item.kind === 'heal') state.playerHp = Math.min(100, state.playerHp + item.power);
    if (item.kind === 'coin') state.activeBuffCoin += item.power;
    state.servedDrinkId = itemId;
    playSfx('order_drink.wav');
    playFxBurst('heal_emerald', state.x, state.y - 22, 128, 10);
    saveEcoState();
    pushToast(`Đã kích hoạt ${item.name}!`);
    if (state.bossActive) renderBossPanel();
  }

  // Render Loop with 2.5D Follow-Cam, Y-Sorted Props/Actors, A* Navigation, NPC FSM & Boss Hazards
  let lastTs = 0;
  function frame(ts) {
    const rawDt = lastTs ? Math.min(0.05, (ts - lastTs) / 1000) : 0.016;
    lastTs = ts;
    const nowPerf = performance.now();
    const dt = (nowPerf < state.hitStopUntil && !prefersReducedMotion()) ? 0 : rawDt;

    let kx = 0;
    let ky = 0;
    if (state.keys.has('KeyA') || state.keys.has('ArrowLeft') || state.keys.has('dpad-left')) kx -= 1;
    if (state.keys.has('KeyD') || state.keys.has('ArrowRight') || state.keys.has('dpad-right')) kx += 1;
    if (state.keys.has('KeyW') || state.keys.has('ArrowUp') || state.keys.has('dpad-up')) ky -= 1;
    if (state.keys.has('KeyS') || state.keys.has('ArrowDown') || state.keys.has('dpad-down')) ky += 1;

    let wishX = 0;
    let wishY = 0;
    if (kx !== 0 || ky !== 0) {
      state.autoTarget = null;
      state.autoPath = [];
      const len = Math.hypot(kx, ky);
      wishX = kx / len;
      wishY = ky / len;
    } else if (state.autoTarget) {
      const wp = state.autoPath.length ? state.autoPath[0] : state.autoTarget;
      const dx = wp.x - state.x;
      const dy = wp.y - state.y;
      const dist = Math.hypot(dx, dy);
      if (dist <= 12) {
        if (state.autoPath.length > 1) {
          state.autoPath.shift();
        } else {
          state.autoTarget = null;
          state.autoPath = [];
          if (state.pendingNpc) {
            openNpc(state.pendingNpc);
            state.pendingNpc = null;
          }
        }
      } else {
        wishX = dx / dist;
        wishY = dy / dist;
      }
    }

    // Smooth acceleration & friction velocity (units/sec normalized into moveBy)
    const accelAlpha = 1 - Math.exp(-16 * dt);
    state.vx += (wishX - state.vx) * accelAlpha;
    state.vy += (wishY - state.vy) * accelAlpha;
    const isMoving = Math.hypot(state.vx, state.vy) > 0.08 && !state.seated;
    if (Math.hypot(state.vx, state.vy) > 0.04 && dt > 0) {
      const beforeX = state.x;
      const beforeY = state.y;
      moveBy(state.vx * dt, state.vy * dt);
      if (state.autoTarget && wishX === 0 && wishY === 0) {
        // idle deceleration
      } else if (state.autoTarget && Math.hypot(state.x - beforeX, state.y - beforeY) < 0.2) {
        state.autoTarget = null;
        state.autoPath = [];
        if (state.pendingNpc && nearestNpc()?.id === state.pendingNpc.id) {
          openNpc(state.pendingNpc);
        }
        state.pendingNpc = null;
      }
      if (isMoving) {
        state.walkTimer += dt;
        if (state.walkTimer > 0.14) {
          state.walkFrame = (state.walkFrame + 1) % 4;
          state.walkTimer = 0;
        }
        state.dustCooldown -= dt;
        if (state.dustCooldown <= 0) {
          state.dustCooldown = state.sprint ? 0.18 : 0.28;
          playFxBurst('walk_dust', state.x, state.y + 2, 48, 11);
        }
      }
    } else {
      state.walkFrame = 0;
      if (wishX === 0 && wishY === 0) { state.vx = 0; state.vy = 0; }
    }

    if (state.projectile) {
      state.projectile.t += dt * 2.2;
      if (!prefersReducedMotion() && Math.random() < 0.65) {
        const pt = state.projectile.t;
        const px = state.projectile.fromX + (state.projectile.toX - state.projectile.fromX) * pt;
        const py = state.projectile.fromY + (state.projectile.toY - state.projectile.fromY) * pt - Math.sin(Math.PI * pt) * 44;
        spawnParticles(px, py, '#14b8a6', 1, 28);
      }
      if (state.projectile.t >= 1) state.projectile = null;
    }
    if (state.shakeTime > 0) state.shakeTime = Math.max(0, state.shakeTime - rawDt);
    state.dustCooldown = Math.max(0, state.dustCooldown - dt);
    if (isMoving && state.dustCooldown === 0) {
      spawnParticles(state.x, state.y + 4, state.sprint ? 'rgba(244, 185, 95, 0.55)' : 'rgba(246, 248, 252, 0.35)', 1, 22);
      state.dustCooldown = state.sprint ? 0.08 : 0.16;
    }
    for (let i = state.particles.length - 1; i >= 0; i--) {
      const pt = state.particles[i];
      pt.x += pt.vx * dt;
      pt.y += pt.vy * dt;
      pt.vy += 90 * dt;
      pt.life -= dt;
      if (pt.life <= 0) state.particles.splice(i, 1);
    }
    if (state.impact) {
      state.impact.life -= dt * 1.1;
      if (state.impact.life <= 0) state.impact = null;
    }

    // Boss Arena active hazard zones (dodge with WASD / D-pad for +5 ATK counter!)
    if (state.mapId === 'boss-arena' && state.bossActive && dt > 0) {
      state.hazardSpawnTimer -= dt;
      if (state.hazardSpawnTimer <= 0 && state.hazardZones.length < 2) {
        state.hazardSpawnTimer = Math.max(2.6, 4.6 - (state.stageLevel - 1) * 0.25);
        state.hazardZones.push({
          x: Math.max(110, Math.min(850, state.x + (Math.random() - 0.5) * 48)),
          y: Math.max(230, Math.min(470, state.y + (Math.random() - 0.5) * 36)),
          r: 46,
          ttl: 1.85,
          maxTtl: 1.85,
        });
      }
      for (let i = state.hazardZones.length - 1; i >= 0; i--) {
        const hz = state.hazardZones[i];
        hz.ttl -= dt;
        if (hz.ttl <= 0) {
          state.hazardZones.splice(i, 1);
          const d = Math.hypot(state.x - hz.x, state.y - hz.y);
          if (d <= hz.r) {
            state.playerHp = Math.max(0, state.playerHp - 12);
            playFxBurst('counter_amber', state.x, state.y - 18, 128, 10);
            playSfx('defeat_warn.wav');
            triggerBossPanelShake(0.18);
            state.impact = { x: state.x, y: state.y - 34, label: '-12 HP', life: 1.0 };
            saveEcoState();
            const hpTxt = document.getElementById('boss-hp-text');
            if (hpTxt) hpTxt.textContent = `HP Boss: ${state.bossHp}/${state.bossMaxHp} · Bạn: ${state.playerHp} HP`;
            if (state.playerHp <= 0) {
              const boss = state.activeBoss || pickBossForSubject(state.studySubject || 'TOAN').boss;
              setTimeout(() => showStageResult({ won: false, boss, coinsEarned: 0, stars: 0 }), 480);
            }
          } else {
            state.activeBuffAtk += 5;
            state.impact = { x: state.x, y: state.y - 36, label: 'Né chuẩn +5 ATK!', life: 1.0 };
            spawnParticles(state.x, state.y - 20, '#14b8a6', 10, 80);
          }
        }
      }
    }

    // Update Follow-Cam target (1.22x RPG zoom or 1.0x Full-Map)
    const targetZoom = state.camRpgMode ? 1.22 : 1.0;
    const camAlpha = prefersReducedMotion() ? 1 : (1 - Math.exp(-9 * rawDt));
    state.camZoom += (targetZoom - state.camZoom) * camAlpha;
    const halfViewW = 480 / state.camZoom;
    const halfViewH = 270 / state.camZoom;
    const clampedTargetX = Math.max(halfViewW, Math.min(960 - halfViewW, state.x));
    const clampedTargetY = Math.max(halfViewH, Math.min(540 - halfViewH, state.y));
    state.camX += (clampedTargetX - state.camX) * camAlpha;
    state.camY += (clampedTargetY - state.camY) * camAlpha;

    if (ctx) {
      const map = MAPS[state.mapId];
      // Update NPC 4-state FSM
      for (let i = 0; i < map.npcs.length; i++) {
        updateNpcAi(map.npcs[i], i, state.mapId, map, dt);
      }

      ctx.imageSmoothingEnabled = false;
      ctx.clearRect(0, 0, 960, 540);
      ctx.save();
      ctx.translate(480, 270);
      ctx.scale(state.camZoom, state.camZoom);
      ctx.translate(-state.camX, -state.camY);
      if (state.shakeTime > 0 && !prefersReducedMotion()) {
        const amp = state.shakeTime * 18;
        ctx.translate((Math.random() - 0.5) * amp, (Math.random() - 0.5) * amp);
      }
      const mapImg = WebAssetCache.getImage(`map:${state.mapId}`, `/cafe-assets/maps/${state.mapId}.png`);
      if (mapImg.complete && mapImg.naturalWidth > 0) {
        ctx.drawImage(mapImg, 0, 0, 960, 540);
      } else {
        ctx.fillStyle = '#18223d';
        ctx.fillRect(0, 0, 960, 540);
      }

      // Seats visual hint when nearby
      const nearSeat = nearestSeat();
      if (nearSeat && !state.seated) {
        ctx.beginPath();
        ctx.arc(nearSeat.x, nearSeat.y, 16, 0, Math.PI * 2);
        ctx.strokeStyle = 'rgba(20, 184, 166, 0.9)';
        ctx.lineWidth = 2;
        ctx.stroke();
      }

      // Subtle RPG floor glow markers for portals (raw rect only in Hitbox Debug [B])
      for (const p of map.portals) {
        const cx = p.x + p.w / 2;
        const cy = p.y + p.h / 2;
        const pulse = prefersReducedMotion() ? 1 : (0.85 + Math.sin(ts / 360) * 0.15);
        const distToPlayer = Math.hypot(state.x - cx, state.y - cy);
        ctx.save();
        ctx.beginPath();
        ctx.ellipse(cx, cy + 4, (p.w * 0.42) * pulse, (p.h * 0.28) * pulse, 0, 0, Math.PI * 2);
        ctx.fillStyle = distToPlayer < 130 ? 'rgba(244, 185, 95, 0.26)' : 'rgba(244, 185, 95, 0.12)';
        ctx.fill();
        ctx.strokeStyle = distToPlayer < 130 ? 'rgba(244, 185, 95, 0.85)' : 'rgba(244, 185, 95, 0.36)';
        ctx.lineWidth = 1.5;
        ctx.stroke();

        // Compact floating pill label (luôn kẹp gọn trong khung 960px để không bao giờ bị cắt chữ 2 mép)
        ctx.font = 'bold 11px system-ui';
        const tw = ctx.measureText(p.label).width + 16;
        const clampedCx = Math.max(tw / 2 + 8, Math.min(960 - tw / 2 - 8, cx));
        ctx.fillStyle = distToPlayer < 130 ? 'rgba(244, 185, 95, 0.92)' : 'rgba(16, 26, 48, 0.86)';
        ctx.beginPath();
        ctx.roundRect(clampedCx - tw / 2, cy - 26, tw, 20, 10);
        ctx.fill();
        ctx.fillStyle = distToPlayer < 130 ? '#101a30' : '#f7faff';
        ctx.textAlign = 'center';
        ctx.fillText(p.label, clampedCx, cy - 12);
        ctx.restore();
      }

      // Hitbox Debug Layer ([B])
      if (state.showHitboxes) {
        for (const c of map.colliders) {
          ctx.fillStyle = 'rgba(232, 106, 125, 0.28)';
          ctx.strokeStyle = '#e86a7d';
          ctx.lineWidth = 1.5;
          ctx.fillRect(c.x, c.y, c.w, c.h);
          ctx.strokeRect(c.x, c.y, c.w, c.h);
        }
        ctx.strokeStyle = '#f4b95f';
        ctx.strokeRect(state.x - 14, state.y - 8, 28, 16);
      }

      if (state.autoTarget) {
        ctx.beginPath();
        ctx.arc(state.autoTarget.x, state.autoTarget.y, 10, 0, Math.PI * 2);
        ctx.strokeStyle = '#f4b95f';
        ctx.stroke();
      }

      // Boss arena crimson hazard telegraphs (layer 2.5 above floor)
      for (const hz of state.hazardZones) {
        const progress = 1 - Math.max(0, hz.ttl / hz.maxTtl);
        ctx.save();
        ctx.beginPath();
        ctx.arc(hz.x, hz.y, hz.r, 0, Math.PI * 2);
        ctx.fillStyle = `rgba(232, 106, 125, ${0.14 + progress * 0.24})`;
        ctx.fill();
        ctx.strokeStyle = '#e86a7d';
        ctx.lineWidth = 2;
        ctx.stroke();
        ctx.beginPath();
        ctx.arc(hz.x, hz.y, Math.max(4, hz.r * progress), 0, Math.PI * 2);
        ctx.strokeStyle = 'rgba(244, 185, 95, 0.9)';
        ctx.lineWidth = 1.5;
        ctx.stroke();
        ctx.restore();
      }

      // Y-sorted depth rendering (Foreground Props + NPCs + Player)
      const near = nearestNpc();
      const reduceMotion = prefersReducedMotion();
      const propsList = MAP_PROPS[state.mapId] || [];
      const renderables = [
        ...propsList.map((pr, idx) => ({ kind: 'prop', y: pr.y, prop: pr, idx })),
        ...map.npcs.map((n, idx) => ({ kind: 'npc', y: n.ry ?? n.y, npc: n, idx })),
        { kind: 'player', y: state.y, idx: 999 },
      ].sort((a, b) => a.y - b.y);

      for (const actor of renderables) {
        if (actor.kind === 'prop') {
          const pr = actor.prop;
          const pImg = WebAssetCache.getImage(`prop:${pr.id}`, pr.src);
          if (pImg.complete && pImg.naturalWidth > 0) {
            ctx.drawImage(pImg, pr.x - pr.w / 2, pr.y - pr.h, pr.w, pr.h);
          }
          continue;
        }
        if (actor.kind === 'npc') {
          const npc = actor.npc;
          const nx = npc.rx ?? npc.x;
          const ny = npc.ry ?? npc.y;
          const isNear = near && near.id === npc.id;
          const bob = (reduceMotion || npc.isMoving) ? 0 : Math.sin(ts / 340 + actor.idx) * 1.4;
          ctx.beginPath();
          ctx.ellipse(nx, ny + 4, 18, 6, 0, 0, Math.PI * 2);
          ctx.fillStyle = 'rgba(0, 0, 0, 0.34)';
          ctx.fill();
          if (isNear) {
            ctx.beginPath();
            ctx.arc(nx, ny - 6, 40, 0, Math.PI * 2);
            ctx.strokeStyle = 'rgba(244, 185, 95, 0.8)';
            ctx.lineWidth = 2;
            ctx.stroke();
          }
          const nowMs = performance.now();
          let npcPose;
          if (state.npcAnim.pose && state.npcAnim.until > nowMs) {
            const subIdx = Math.floor(ts / 180) % 2;
            if (npc.id.startsWith('boss-') && state.npcAnim.pose === 'cast') {
              npcPose = `cast-${subIdx}`;
            } else if (!npc.id.startsWith('boss-') && state.npcAnim.pose === 'cheer') {
              npcPose = `cheer-${subIdx}`;
            }
          }
          const isTalking = state.activeNpc && state.activeNpc.id === npc.id &&
            !document.getElementById('vietsub-box')?.classList.contains('hidden');
          if (!npcPose) {
            if (isTalking) {
              npcPose = `talk-${Math.floor(ts / 220) % 2}`;
            } else if (npc.isMoving) {
              npcPose = `walk-${Math.floor((ts / 160) + actor.idx) % 4}`;
            } else if (npc.fsmState === 'sit_study') {
              npcPose = `sit-${Math.floor(ts / 450) % 2}`;
            } else {
              npcPose = `idle-${Math.floor((ts / 260) + actor.idx) % 4}`;
            }
          }
          const nImg = WebAssetCache.getImage(`npc:${npc.id}:${npcPose}`, `/cafe-assets/characters/${npc.id}/${npcPose}.png`);
          const nFallback = WebAssetCache.getImage(`npc:${npc.id}:idle-0`, `/cafe-assets/characters/${npc.id}/idle-0.png`);
          const nDraw = (nImg.complete && nImg.naturalWidth > 0) ? nImg : nFallback;
          if (nDraw.complete && nDraw.naturalWidth > 0) {
            ctx.save();
            ctx.translate(nx, ny - 28 + bob);
            if (npc.facingRight === false) ctx.scale(-1, 1);
            if (npc.id.startsWith('boss-') && state.bossHitFlashUntil > nowMs && !reduceMotion) {
              drawWhiteTintedSprite(ctx, nDraw, -32, -32, 64, 64);
            } else {
              ctx.drawImage(nDraw, -32, -32, 64, 64);
            }
            ctx.restore();
          }
          if (npc.fsmState === 'greet' && !npc.id.startsWith('boss-')) {
            ctx.fillStyle = '#f4b95f';
            ctx.beginPath();
            ctx.roundRect(nx - 9, ny - 78 + bob, 18, 18, 9);
            ctx.fill();
            ctx.fillStyle = '#0d1426';
            ctx.font = 'bold 12px system-ui';
            ctx.textAlign = 'center';
            ctx.fillText('!', nx, ny - 65 + bob);
          }
          ctx.fillStyle = isNear ? '#f4b95f' : 'rgba(13, 20, 38, 0.88)';
          ctx.fillRect(nx - 50, ny + 6, 100, 18);
          ctx.fillStyle = isNear ? '#0d1426' : '#f6f8fc';
          ctx.font = 'bold 11px system-ui';
          ctx.textAlign = 'center';
          ctx.fillText(npc.name, nx, ny + 19);
        } else {
          const moving = isMoving;
          const bob = (reduceMotion || moving || state.seated) ? 0 : Math.sin(ts / 320) * 1.5;
          ctx.beginPath();
          ctx.ellipse(state.x, state.y + 4, 18, 6, 0, 0, Math.PI * 2);
          ctx.fillStyle = 'rgba(0, 0, 0, 0.38)';
          ctx.fill();
          const nowHeroMs = performance.now();
          let spriteName;
          if (state.playerAnim.pose && state.playerAnim.until > nowHeroMs) {
            spriteName = `${state.playerAnim.pose}-${Math.floor(ts / 160) % 2}`;
          } else if (state.seated) {
            spriteName = `sit-${Math.floor(ts / 450) % 2}`;
          } else if (moving) {
            spriteName = `walk-${state.walkFrame}`;
          } else {
            spriteName = `idle-${Math.floor(ts / 260) % 4}`;
          }
          const pImg = WebAssetCache.getImage(
            `hero:${state.heroId}:${spriteName}`,
            `/cafe-assets/characters/${state.heroId}/${spriteName}.png`
          );
          const fallbackImg = WebAssetCache.getImage(
            `hero:${state.heroId}:idle-0`,
            `/cafe-assets/characters/${state.heroId}/idle-0.png`
          );
          const drawImg = (pImg.complete && pImg.naturalWidth > 0) ? pImg : fallbackImg;
          if (drawImg.complete && drawImg.naturalWidth > 0) {
            ctx.save();
            ctx.translate(state.x, state.y - 26 + bob);
            if (!state.facingRight) ctx.scale(-1, 1);
            ctx.drawImage(drawImg, -36, -36, 72, 72);
            ctx.restore();
          }
          if (state.seated && state.servedDrinkId) {
            const dImg = WebAssetCache.getImage(`item:${state.servedDrinkId}`, `/cafe-assets/items/${state.servedDrinkId}.png`);
            if (dImg.complete && dImg.naturalWidth > 0) {
              ctx.drawImage(dImg, state.x + 18, state.y - 28, 22, 22);
            }
          }
          ctx.fillStyle = 'rgba(13, 20, 38, 0.88)';
          ctx.fillRect(state.x - 28, state.y + 6, 56, 16);
          ctx.fillStyle = '#f4b95f';
          ctx.font = 'bold 11px system-ui';
          ctx.textAlign = 'center';
          ctx.fillText(state.seated ? 'Đang ngồi' : 'Bạn', state.x, state.y + 18);
        }
      }

      for (let i = state.fxBursts.length - 1; i >= 0; i--) {
        const fx = state.fxBursts[i];
        fx.elapsed += dt;
        if (fx.elapsed >= fx.duration) {
          state.fxBursts.splice(i, 1);
          continue;
        }
        const fIdx = Math.min(3, Math.floor((fx.elapsed / fx.duration) * 4));
        const fxImg = WebAssetCache.getImage(`fx:${fx.fxId}:${fIdx}`, `/cafe-assets/fx/${fx.fxId}/fx-${fIdx}.png`);
        if (fxImg.complete && fxImg.naturalWidth > 0) {
          ctx.drawImage(fxImg, fx.x - fx.size / 2, fx.y - fx.size / 2, fx.size, fx.size);
        }
      }

      if (state.seated && state.timerRunning) {
        const hIdx = Math.floor(ts / 220) % 4;
        const hImg = WebAssetCache.getImage(`fx:focus_halo:${hIdx}`, `/cafe-assets/fx/focus_halo/fx-${hIdx}.png`);
        if (hImg.complete && hImg.naturalWidth > 0) {
          ctx.drawImage(hImg, state.x - 42, state.y - 64, 84, 84);
        }
      }

      for (const pt of state.particles) {
        ctx.save();
        ctx.globalAlpha = Math.max(0, pt.life / pt.maxLife);
        ctx.beginPath();
        ctx.arc(pt.x, pt.y, pt.size, 0, Math.PI * 2);
        ctx.fillStyle = pt.color;
        ctx.fill();
        ctx.restore();
      }

      if (state.projectile) {
        const t = state.projectile.t;
        const px = state.projectile.fromX + (state.projectile.toX - state.projectile.fromX) * t;
        const py = state.projectile.fromY + (state.projectile.toY - state.projectile.fromY) * t - Math.sin(Math.PI * t) * 44;
        ctx.beginPath();
        ctx.arc(px, py, 16, 0, Math.PI * 2);
        ctx.fillStyle = 'rgba(244, 185, 95, 0.25)';
        ctx.fill();
        ctx.beginPath();
        ctx.arc(px, py, 10, 0, Math.PI * 2);
        ctx.fillStyle = '#f4b95f';
        ctx.fill();
      }
      if (state.impact) {
        ctx.fillStyle = '#e86a7d';
        ctx.font = 'bold 22px system-ui';
        ctx.fillText(state.impact.label, state.impact.x, state.impact.y - (1 - state.impact.life) * 28);
      }

      // Desk Study Clock Item rendered live directly on top of Solo/Group study desk
      if (state.mapId === 'solo-study-room' || state.mapId === 'group-study-room') {
        const deskPos = state.mapId === 'solo-study-room' ? { x: 480, y: 196 } : { x: 486, y: 298 };
        const theme = state.clockStyle || 'alarm_teal';
        const cFrame = (state.timerRunning && state.timerSec <= 10)
          ? (Math.floor(ts / 220) % 2 === 0 ? 'ring-l' : 'ring-r')
          : (state.timerRunning ? (Math.floor(ts / 1000) % 2 === 0 ? 'tick-12' : 'tick-3') : 'tick-12');
        const cImg = WebAssetCache.getImage(`clock:${theme}:${cFrame}`, `/cafe-assets/clocks/${theme}/${cFrame}.png`);
        if (state.timerRunning && !reduceMotion) {
          ctx.beginPath();
          ctx.arc(deskPos.x, deskPos.y, 24 + Math.sin(ts / 320) * 3, 0, Math.PI * 2);
          ctx.fillStyle = 'rgba(20, 184, 166, 0.22)';
          ctx.fill();
        }
        if (cImg.complete && cImg.naturalWidth > 0) {
          ctx.drawImage(cImg, deskPos.x - 18, deskPos.y - 22, 36, 36);
        }
        const mm = String(Math.floor(state.timerSec / 60)).padStart(2, '0');
        const ss = String(state.timerSec % 60).padStart(2, '0');
        ctx.fillStyle = state.timerRunning ? '#14b8a6' : 'rgba(13, 20, 38, 0.90)';
        ctx.beginPath();
        ctx.roundRect(deskPos.x - 24, deskPos.y - 38, 48, 16, 8);
        ctx.fill();
        ctx.fillStyle = state.timerRunning ? '#0d1426' : '#f4b95f';
        ctx.font = 'bold 11px system-ui';
        ctx.textAlign = 'center';
        ctx.fillText(`${mm}:${ss}`, deskPos.x, deskPos.y - 26);
      }
      ctx.restore();

      const hudPos = document.getElementById('hud-position');
      if (hudPos) {
        const titleTag = state.meProfile?.equippedTitleVi ? ` · 🏅 ${state.meProfile.equippedTitleVi}` : '';
        if (state.seated) {
          hudPos.textContent = `Đang ngồi ${state.seated.label} · [F] Đứng dậy${titleTag}`;
        } else if (near) {
          hudPos.textContent = `Gần ${near.name} · Bấm [E] để hỏi${titleTag}`;
        } else if (nearSeat) {
          hudPos.textContent = `Gần ${nearSeat.label} · Bấm [F] để ngồi${titleTag}`;
        } else {
          hudPos.textContent = `${map.title} · Bấm [E] trò chuyện · [F] ngồi bàn${titleTag}`;
        }
      }
    }
    requestAnimationFrame(frame);
  }

  // Keyboard & Canvas controls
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
    if (e.code === 'KeyF') toggleSitNearest();
    if (e.code === 'KeyB' && new URLSearchParams(window.location.search).get('debug') === '1') {
      state.showHitboxes = !state.showHitboxes;
    }
    if (e.code === 'KeyM') {
      state.muted = !state.muted;
      applyAudioVolumes();
    }
    if (state.bossActive && e.code === 'Digit1') selectBossSkillSlot('basic');
    if (state.bossActive && e.code === 'Digit2') selectBossSkillSlot('skill1');
    if (state.bossActive && e.code === 'Digit3') selectBossSkillSlot('skill2');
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
  document.getElementById('btn-sit-toggle')?.addEventListener('click', toggleSitNearest);
  document.getElementById('btn-sprint-toggle')?.addEventListener('click', (e) => {
    state.sprint = !state.sprint;
    e.currentTarget.setAttribute('aria-pressed', String(state.sprint));
  });
  document.getElementById('btn-cam-toggle')?.addEventListener('click', (e) => {
    state.camRpgMode = !state.camRpgMode;
    e.currentTarget.setAttribute('aria-pressed', String(state.camRpgMode));
    e.currentTarget.textContent = state.camRpgMode ? 'Cam RPG' : 'Toàn cảnh';
    pushToast(state.camRpgMode ? 'Camera bám nhân vật (RPG 1.22x)' : 'Camera toàn cảnh (1.0x)');
  });
  document.getElementById('btn-fullscreen-game')?.addEventListener('click', async () => {
    const vp = document.getElementById('game-viewport') || canvas;
    if (!vp) return;
    try {
      if (document.fullscreenElement) {
        await document.exitFullscreen();
      } else {
        await vp.requestFullscreen();
      }
    } catch (_) {
      pushToast('Trình duyệt không hỗ trợ phóng toàn màn hình trực tiếp.');
    }
  });

  canvas?.addEventListener('click', (e) => {
    ensureBgm();
    const rect = canvas.getBoundingClientRect();
    const sx = ((e.clientX - rect.left) / rect.width) * 960;
    const sy = ((e.clientY - rect.top) / rect.height) * 540;
    const wx = state.camX + (sx - 480) / (state.camZoom || 1);
    const wy = state.camY + (sy - 270) / (state.camZoom || 1);
    const map = MAPS[state.mapId];
    let pickedNpc = null;
    for (const n of map.npcs) {
      const nx = n.rx ?? n.x;
      const ny = n.ry ?? n.y;
      if (Math.hypot(nx - wx, ny - wy) <= 44) {
        pickedNpc = n;
        break;
      }
    }
    state.autoTarget = { x: Math.max(24, Math.min(936, wx)), y: Math.max(60, Math.min(510, wy)) };
    state.autoPath = findPathAStar(state.x, state.y, state.autoTarget.x, state.autoTarget.y, state.mapId, map);
    state.pendingNpc = pickedNpc;
  });

  document.getElementById('select-hero')?.addEventListener('change', (e) => {
    state.heroId = e.target.value;
    playSfx('order_drink.wav');
  });
  document.getElementById('select-map')?.addEventListener('change', (e) => switchMap(e.target.value));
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
      if (heroImg) heroImg.src = customSrc || `/cafe-assets/maps/${m}.png`;
      document.querySelectorAll('[data-hero-map], [data-hero-src]').forEach((b) => {
        b.classList.remove('is-active');
        b.setAttribute('aria-selected', 'false');
      });
      btn.classList.add('is-active');
      btn.setAttribute('aria-selected', 'true');
    });
  });

  document.getElementById('btn-boss-toggle')?.addEventListener('click', () => startBossMode({ randomize: true }));
  document.getElementById('btn-random-boss')?.addEventListener('click', () => {
    const subj = document.getElementById('boss-subject-select')?.value || state.studySubject || 'TOAN';
    const picked = pickBossForSubject(subj, state.activeBoss?.bossName || '');
    pushToast(`Triệu hồi Boss: ${picked.boss.bossName} (Trọng tài: ${picked.mentor.name})`);
    startBossMode({ randomize: false });
  });
  document.getElementById('btn-boss-ai-regen')?.addEventListener('click', () => loadBossQuestion({ showLoading: false }));
  document.getElementById('boss-subject-select')?.addEventListener('change', (e) => {
    pickBossForSubject(e.target.value, '');
    loadBossQuestion({ showLoading: true });
  });
  document.getElementById('btn-result-next-stage')?.addEventListener('click', () => {
    const won = !document.getElementById('stage-result-panel')?.classList.contains('is-defeat');
    startBossMode({ advanceStage: won, randomize: true });
  });
  document.getElementById('btn-result-random-boss')?.addEventListener('click', () => {
    const keys = Object.keys(SUBJECT_BOSS_POOLS);
    const randSubj = keys[Math.floor(Math.random() * keys.length)];
    const bSel = document.getElementById('boss-subject-select');
    if (bSel) bSel.value = randSubj;
    pickBossForSubject(randSubj, state.activeBoss?.bossName || '');
    startBossMode({ advanceStage: false, randomize: false });
  });
  document.getElementById('btn-result-exit-cafe')?.addEventListener('click', () => {
    document.getElementById('stage-result-overlay')?.classList.add('hidden');
    switchMap('cafe-main');
  });
  document.getElementById('btn-skill-0')?.addEventListener('click', () => selectBossSkillSlot('basic'));
  document.getElementById('btn-skill-1')?.addEventListener('click', () => selectBossSkillSlot('skill1'));
  document.getElementById('btn-skill-2')?.addEventListener('click', () => selectBossSkillSlot('skill2'));
  document.getElementById('boss-difficulty-select')?.addEventListener('change', (e) => {
    state.bossDifficulty = Number(e.target.value || 1.0);
    if (state.bossActive) startBossMode({ randomize: false });
  });
  document.getElementById('btn-boss-exit')?.addEventListener('click', () => {
    state.bossActive = false;
    document.getElementById('boss-panel').classList.add('hidden');
  });
  document.getElementById('boss-free-answer-form')?.addEventListener('submit', (e) => {
    e.preventDefault();
    const inp = document.getElementById('boss-free-input');
    const val = inp.value.trim().toLowerCase();
    if (!val || !state.currentBossQ) return;
    inp.value = '';
    const accepted = (state.currentBossQ.accepted || []).map((x) => String(x).toLowerCase());
    const ok = accepted.some((a) => val === a || val.includes(a) || a.includes(val));
    resolveBossAttempt(ok);
  });

  document.getElementById('btn-close-dialogue')?.addEventListener('click', () => {
    document.getElementById('vietsub-box').classList.add('hidden');
  });
  document.getElementById('btn-npc-refresh-line')?.addEventListener('click', () => {
    if (!state.activeNpc) return;
    showVietsub(state.activeNpc.name, buildContextualNpcReply(state.activeNpc, '', true));
  });

  // Modals: Shop, Story, Leaderboard
  document.getElementById('btn-open-shop')?.addEventListener('click', () => {
    renderShop();
    document.getElementById('shop-dialog')?.showModal();
  });
  document.querySelectorAll('[data-shop-tab]').forEach((btn) => {
    btn.addEventListener('click', () => {
      state.shopFilter = btn.getAttribute('data-shop-tab') || 'all';
      renderShop();
    });
  });

  document.getElementById('btn-open-story')?.addEventListener('click', () => {
    const list = document.getElementById('story-chapters-list');
    if (list) {
      list.replaceChildren();
      getStoryChapters().forEach((c) => {
        const done = Boolean(state.storyDone[c.id]);
        const row = document.createElement('div');
        row.className = `story-row${done ? ' is-done' : ''}`;
        const info = document.createElement('div');
        const h4 = document.createElement('h4');
        h4.textContent = `${done ? '✅' : '⏳'} ${c.title}`;
        const p = document.createElement('p');
        p.textContent = `${c.desc} · Thưởng +${c.rewardCoins} Xu`;
        info.append(h4, p);
        row.appendChild(info);
        list.appendChild(row);
      });
    }
    document.getElementById('story-dialog')?.showModal();
  });

  async function loadWeeklyLeaderboard() {
    const subj = document.getElementById('lb-subject-select')?.value || 'TOAN';
    const list = document.getElementById('lb-entries-list');
    if (!list) return;
    list.replaceChildren();
    if (!state.auth?.idToken) {
      const p = document.createElement('p');
      p.className = 'muted-small';
      p.textContent = 'Đăng nhập tài khoản App để xem Bảng Xếp Hạng Học bá tuần theo môn.';
      list.appendChild(p);
      return;
    }
    try {
      const res = await fetchWithAuth(`/v1/leaderboard/weekly?subject=${encodeURIComponent(subj)}`);
      if (!res.ok) throw new Error();
      const data = await res.json();
      completeStoryChapter('c3');
      const entries = Array.isArray(data.entries) ? data.entries : [];
      if (!entries.length) {
        const p = document.createElement('p');
        p.className = 'muted-small';
        p.textContent = 'Chưa có học sinh nào bật công khai BXH môn này trong 7 ngày qua.';
        list.appendChild(p);
        return;
      }
      for (const e of entries) {
        const row = document.createElement('div');
        row.className = 'story-row';
        const d = document.createElement('div');
        const h4 = document.createElement('h4');
        h4.textContent = `#${e.rank} ${e.alias} · ${e.equippedTitleVi || 'Học sinh MindClock'}`;
        const p = document.createElement('p');
        p.textContent = `${e.gradeLevel} · ${e.weeklyScore} điểm · Đúng ${e.accuracyPct}% (${e.attemptsCount} câu)`;
        d.append(h4, p);
        row.appendChild(d);
        list.appendChild(row);
      }
    } catch (_) {
      const p = document.createElement('p');
      p.className = 'muted-small';
      p.textContent = 'Không tải được BXH lúc này.';
      list.appendChild(p);
    }
  }
  document.getElementById('btn-open-leaderboard')?.addEventListener('click', () => {
    loadWeeklyLeaderboard();
    document.getElementById('leaderboard-dialog')?.showModal();
  });
  document.getElementById('btn-lb-refresh')?.addEventListener('click', loadWeeklyLeaderboard);
  document.getElementById('lb-subject-select')?.addEventListener('change', loadWeeklyLeaderboard);

  // Focus 25p Timer + DB Study Session sync
  function formatTimer(sec) {
    const mm = String(Math.floor(sec / 60)).padStart(2, '0');
    const ss = String(sec % 60).padStart(2, '0');
    const str = `${mm}:${ss}`;
    const el = document.getElementById('hud-timer');
    if (el) el.textContent = str;
    const mini = document.getElementById('hud-timer-mini');
    if (mini) mini.textContent = str;
    const inRoomTime = document.getElementById('inroom-clock-time');
    if (inRoomTime) inRoomTime.textContent = str;
    const inRoomImg = document.getElementById('inroom-clock-img');
    if (inRoomImg) {
      const theme = state.clockStyle || 'alarm_teal';
      const frameName = state.timerRunning ? (sec % 2 === 0 ? 'tick-12' : 'tick-3') : 'tick-12';
      inRoomImg.src = `/cafe-assets/clocks/${theme}/${frameName}.png`;
    }
  }

  function syncInRoomClockUi() {
    const box = document.getElementById('inroom-clock-widget');
    const inStudy = state.mapId === 'solo-study-room' || state.mapId === 'group-study-room';
    const hudTimerMini = document.getElementById('hud-timer-mini');
    // Trong phòng học đã có Đồng hồ Pixel ngay trên bàn -> ẩn pill giờ trùng ở góc trên phải
    if (hudTimerMini) hudTimerMini.classList.toggle('hidden', inStudy);
    if (state.mapId === 'solo-study-room') syncSoloRoomSubjectNpc();
    if (!box) return;
    box.classList.toggle('hidden', !inStudy);
    if (!inStudy) return;
    const subjEl = document.getElementById('inroom-clock-subj');
    if (subjEl) subjEl.textContent = SUBJECT_LABELS_VI[state.studySubject] || state.studySubject || 'Toán';
    const goalEl = document.getElementById('inroom-clock-goal');
    if (goalEl) goalEl.textContent = `Mục tiêu: ${state.studyGoal || 'Tập trung trọn phiên'}`;
    const toggleBtn = document.getElementById('btn-inroom-timer-toggle');
    if (toggleBtn) toggleBtn.textContent = state.timerRunning ? 'Tạm dừng' : 'Bắt đầu';
    const grpBtn = document.getElementById('btn-group-event');
    if (grpBtn) grpBtn.classList.toggle('hidden', state.mapId !== 'group-study-room');
    formatTimer(state.timerSec);
  }

  function openGroupMiniEventDialog() {
    const dlg = document.getElementById('group-event-dialog');
    if (!dlg) return;
    const progEl = document.getElementById('group-event-progress');
    const promptEl = document.getElementById('group-event-prompt');
    const optsEl = document.getElementById('group-event-options');
    const fbEl = document.getElementById('group-event-feedback');
    const subjName = SUBJECT_LABELS_VI[state.studySubject] || state.studySubject || 'Toán';
    if (progEl) progEl.textContent = `Sóng đồng đội: ${state.groupEventWave} / 3`;
    if (promptEl) {
      promptEl.textContent = state.groupEventWave >= 3
        ? `Nhóm đã đạt 3/3 Sóng Đồng Đội môn ${subjName}! Có thể cổ vũ tiếp hoặc tiếp tục tập trung.`
        : `Câu đồng đội (${subjName}): Quy tắc nào giúp bạn & nhóm giảm sai sót khi giải đề nhất?`;
    }
    if (fbEl) fbEl.textContent = '';
    if (optsEl) {
      optsEl.replaceChildren();
      const choices = [
        ['Kiểm tra điều kiện, đơn vị & từ khóa đề trước khi chọn', true],
        ['Chọn đại cho nhanh rồi tính sau', false],
      ];
      choices.forEach(([label, ok]) => {
        const b = document.createElement('button');
        b.type = 'button';
        b.className = 'btn btn--sm btn--outline';
        b.textContent = label;
        b.addEventListener('click', () => advanceGroupEventWave(ok, fbEl, progEl));
        optsEl.appendChild(b);
      });
    }
    dlg.showModal();
  }

  function advanceGroupEventWave(bonusClear, fbEl, progEl) {
    state.groupEventWave = Math.min(3, (state.groupEventWave || 0) + (bonusClear ? 1 : 1));
    state.npcAnim = { pose: 'cheer', until: performance.now() + 1100 };
    state.playerAnim = { pose: 'cheer', until: performance.now() + 900 };
    playFxBurst('heal_emerald', state.x, state.y - 24, 128, 10);
    playSfx('chat_pop.wav');
    if (progEl) progEl.textContent = `Sóng đồng đội: ${state.groupEventWave} / 3`;
    if (state.groupEventWave >= 3) {
      state.coins += 12;
      state.inventory['milk-tea-group-pot'] = (state.inventory['milk-tea-group-pot'] || 0) + 1;
      saveEcoState();
      playFxBurst('victory_burst', 480, 300, 150, 9);
      playSfx('victory_fanfare.wav');
      if (fbEl) fbEl.textContent = '🎉 Đạt 3/3 Sóng Đồng Đội! +12 Xu Cafe & +1 Ấm Trà Sữa Nhóm!';
      pushToast('🎉 Mini-Event Phòng Nhóm hoàn tất: +12 Xu & Ấm Trà Sữa Nhóm!');
    } else if (fbEl) {
      fbEl.textContent = `Đã đẩy Sóng Đồng Đội lên ${state.groupEventWave}/3!`;
    }
  }

  document.getElementById('btn-group-event')?.addEventListener('click', openGroupMiniEventDialog);
  document.getElementById('btn-group-cheer')?.addEventListener('click', () => {
    const fbEl = document.getElementById('group-event-feedback');
    const progEl = document.getElementById('group-event-progress');
    advanceGroupEventWave(true, fbEl, progEl);
  });

  function updateEntryGuideMeta(roomMode) {
    const isGroup = roomMode === 'group-study-room';
    const npcId = isGroup ? 'anh-khoa-it' : 'linh-ban-hoc';
    const img = document.getElementById('entry-npc-avatar');
    const name = document.getElementById('entry-npc-name');
    const prompt = document.getElementById('entry-npc-prompt');
    if (img) img.src = `/cafe-assets/characters/${npcId}/talk-0.png`;
    if (name) name.textContent = isGroup ? 'Anh Khoa IT · Chủ bàn Phòng Nhóm' : 'Linh Bạn Học · Đồng hành Phòng Solo';
    if (prompt) {
      prompt.textContent = isGroup
        ? 'Trước khi vào Phòng Nhóm, bạn chốt môn học, mục tiêu, mẫu Đồng hồ trên bàn và hỏi mình bất kỳ điều gì trước nhé!'
        : 'Trước khi vào bàn Tự học, cậu chọn môn, mục tiêu, thời lượng & mẫu Đồng hồ đặt bàn rồi bấm Vào Phòng nhé!';
    }
  }

  function openRoomEntrySetup(targetMapId = 'solo-study-room') {
    const dlg = document.getElementById('room-entry-dialog');
    if (!dlg) {
      switchMap(targetMapId, { confirmed: true });
      return;
    }
    state.pendingRoomTarget = targetMapId;
    const modeSel = document.getElementById('entry-room-mode');
    if (modeSel) modeSel.value = targetMapId === 'group-study-room' ? 'group-study-room' : 'solo-study-room';
    const subjSel = document.getElementById('entry-subject-select');
    if (subjSel) subjSel.value = state.studySubject || 'TOAN';
    const minSel = document.getElementById('entry-minutes-select');
    const mainMins = document.getElementById('study-minutes-select')?.value || '25';
    if (minSel) minSel.value = mainMins;
    const goalInput = document.getElementById('entry-goal-input');
    if (goalInput && state.studyGoal) goalInput.value = state.studyGoal;
    document.querySelectorAll('[data-pick-clock]').forEach((btn) => {
      const ok = btn.getAttribute('data-pick-clock') === (state.clockStyle || 'alarm_teal');
      btn.classList.toggle('is-active', ok);
      btn.setAttribute('aria-checked', String(ok));
    });
    const replyEl = document.getElementById('entry-chat-reply');
    if (replyEl) { replyEl.classList.add('hidden'); replyEl.textContent = ''; }
    updateEntryGuideMeta(modeSel?.value || targetMapId);
    if (!dlg.open) dlg.showModal();
  }

  async function applyRoomEntryAndEnter({ autoStartTimer }) {
    const modeSel = document.getElementById('entry-room-mode');
    const subjSel = document.getElementById('entry-subject-select');
    const minSel = document.getElementById('entry-minutes-select');
    const goalInput = document.getElementById('entry-goal-input');
    const targetMap = modeSel?.value || state.pendingRoomTarget || 'solo-study-room';
    const subj = subjSel?.value || 'TOAN';
    const mins = Number(minSel?.value || 25);
    const goal = (goalInput?.value || '').trim() || 'Tập trung trọn phiên học';

    state.studySubject = subj;
    state.studyGoal = goal;
    const mainSubj = document.getElementById('study-subject-select');
    if (mainSubj) mainSubj.value = subj;
    const mainMin = document.getElementById('study-minutes-select');
    if (mainMin) mainMin.value = String(mins);
    const npcSubj = document.getElementById('npc-subject-select');
    if (npcSubj) npcSubj.value = subj;
    state.timerRunning = false;
    state.studyStartSec = mins * 60;
    state.timerSec = mins * 60;
    formatTimer(state.timerSec);

    document.getElementById('room-entry-dialog')?.close();
    await switchMap(targetMap, { confirmed: true });

    if (autoStartTimer) {
      ensureBgm();
      state.timerRunning = true;
      const tBtn = document.getElementById('btn-timer-toggle');
      if (tBtn) tBtn.textContent = 'Tạm dừng học';
      if (state.mapId === 'solo-study-room') completeStoryChapter('c2');
      if (state.auth?.idToken) ensureWebStudySessionStarted();
    }
    syncInRoomClockUi();
  }

  document.getElementById('entry-room-mode')?.addEventListener('change', (e) => {
    updateEntryGuideMeta(e.target.value);
  });
  document.querySelectorAll('[data-pick-clock]').forEach((btn) => {
    btn.addEventListener('click', () => {
      state.clockStyle = btn.getAttribute('data-pick-clock') || 'alarm_teal';
      document.querySelectorAll('[data-pick-clock]').forEach((b) => {
        const ok = b === btn;
        b.classList.toggle('is-active', ok);
        b.setAttribute('aria-checked', String(ok));
      });
      syncInRoomClockUi();
      playSfx('chat_pop.wav');
    });
  });
  document.getElementById('btn-entry-chat-ask')?.addEventListener('click', async () => {
    const inp = document.getElementById('entry-chat-input');
    const replyEl = document.getElementById('entry-chat-reply');
    const q = inp?.value.trim() || '';
    if (!q || !replyEl) return;
    inp.value = '';
    const isGroup = document.getElementById('entry-room-mode')?.value === 'group-study-room';
    const npcStub = {
      id: isGroup ? 'anh-khoa-it' : 'linh-ban-hoc',
      name: isGroup ? 'Anh Khoa IT' : 'Linh Bạn Học',
    };
    const subj = document.getElementById('entry-subject-select')?.value || state.studySubject || 'TOAN';
    replyEl.classList.remove('hidden');
    if (!state.auth || !state.auth.idToken) {
      replyEl.textContent = 'Vui lòng Đăng nhập tài khoản (Google 1 chạm hoặc Email) trước khi hỏi Cố vấn Gemini AI trực tuyến.';
      dialog?.showModal();
      initGoogleSignInOnModal();
      return;
    }
    try {
      const res = await fetchWithAuth('/v1/cafe/npc/ask', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          npcId: npcStub.id,
          questionText: q,
          gradeLevel: state.meProfile?.gradeLevel || 'Lớp 11',
          subjectCode: subj,
          recentTurns: [],
          playerContext: {
            winStreak: Number(state.combatWinStreak || 0),
            studyStreakDays: Number(state.meProfile?.streakDays || 0),
            consecutiveWrong: Number(state.consecutiveWrongAnswers || 0),
            justDefeatedBossLevel: Number(state.justDefeatedBossLevel || 0),
          },
        }),
      });
      if (res.ok) {
        const data = await res.json();
        const line = data.replyTextVi || (Array.isArray(data.vietsubLines) ? data.vietsubLines.join(' ') : '');
        const aiTag = data.isFallback ? '[Dự phòng]' : `[Gemini AI · ${data.modelVersion || 'live'}]`;
        replyEl.textContent = `${npcStub.name} ${aiTag}: ${[line, data.followUpHintVi].filter(Boolean).join(' ')}`;
        return;
      }
      replyEl.textContent = `Máy chủ AI trả lỗi HTTP ${res.status} — vui lòng đăng nhập lại hoặc thử lại sau ít giây.`;
    } catch (_) {
      replyEl.textContent = 'Chưa kết nối được tới máy chủ FastAPI (api.ieltsoasis.site / localhost:8000) để gọi Gemini AI.';
    }
  });
  document.getElementById('room-entry-form')?.addEventListener('submit', async (e) => {
    e.preventDefault();
    await applyRoomEntryAndEnter({ autoStartTimer: true });
  });
  document.getElementById('btn-entry-prep-room')?.addEventListener('click', async () => {
    await applyRoomEntryAndEnter({ autoStartTimer: false });
  });
  document.getElementById('btn-inroom-timer-toggle')?.addEventListener('click', () => {
    document.getElementById('btn-timer-toggle')?.click();
  });
  document.getElementById('btn-inroom-setup')?.addEventListener('click', () => {
    openRoomEntrySetup(state.mapId === 'group-study-room' ? 'group-study-room' : 'solo-study-room');
  });
  document.getElementById('btn-inroom-chat')?.addEventListener('click', () => {
    const guide = MAPS[state.mapId]?.npcs?.[0];
    if (guide) openNpc(guide);
  });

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
        taskTitle: `Ôn ${state.studySubject || 'TOAN'} (${MAPS[state.mapId]?.title || 'Sảnh Cafe'})`,
        subjectCode: state.studySubject || 'TOAN',
        targetMinutes: Math.max(5, Math.round((state.studyStartSec || 1500) / 60)),
        focusLevel: 'standard',
        roomMode: state.activeRoomCode ? 'with_friends' : 'with_ai',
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
      const mins = Number(document.getElementById('study-minutes-select')?.value || 25);
      state.studyStartSec = mins * 60;
      state.timerSec = mins * 60;
      formatTimer(state.timerSec);
      const tBtn = document.getElementById('btn-timer-toggle');
      if (tBtn) tBtn.textContent = 'Bắt đầu học';
      state.coins += 10 + state.activeBuffCoin;
      state.activeBuffCoin = 0;
      saveEcoState();
      playSfx('victory_fanfare.wav');
      await syncProfileAndProgress();
      pushToast(`Đã chốt phiên ${state.studySubject || 'TOAN'} lên App (+10 Xu Cafe)!`);
    }
  }

  function applyStudyTimerSelection() {
    const mins = Number(document.getElementById('study-minutes-select')?.value || 25);
    const subj = document.getElementById('study-subject-select')?.value || 'TOAN';
    state.studySubject = subj;
    if (!state.timerRunning) {
      state.studyStartSec = mins * 60;
      state.timerSec = mins * 60;
      formatTimer(state.timerSec);
    }
  }

  document.getElementById('study-minutes-select')?.addEventListener('change', () => {
    applyStudyTimerSelection();
    pushToast(`Đã đặt bộ đếm ${document.getElementById('study-minutes-select')?.value} phút.`);
  });
  document.getElementById('study-subject-select')?.addEventListener('change', () => {
    applyStudyTimerSelection();
    const npcSubj = document.getElementById('npc-subject-select');
    if (npcSubj) npcSubj.value = state.studySubject;
    updateStoryBanner();
    pushToast(`Đã đổi môn học bộ đếm sang ${SUBJECT_LABELS_VI[state.studySubject] || state.studySubject}.`);
  });
  document.getElementById('npc-subject-select')?.addEventListener('change', (e) => {
    state.studySubject = e.target.value;
    const studySubj = document.getElementById('study-subject-select');
    if (studySubj) studySubj.value = state.studySubject;
    applyStudyTimerSelection();
    updateStoryBanner();
  });
  document.getElementById('btn-timer-reset')?.addEventListener('click', () => {
    state.timerRunning = false;
    const tBtn = document.getElementById('btn-timer-toggle');
    if (tBtn) tBtn.textContent = 'Bắt đầu học';
    applyStudyTimerSelection();
    pushToast('Đã đặt lại đồng hồ học tập.');
  });

  // Visual Hero Picker sync with #select-hero
  function selectHeroId(heroId) {
    state.heroId = heroId;
    const sel = document.getElementById('select-hero');
    if (sel) sel.value = heroId;
    document.querySelectorAll('[data-pick-hero]').forEach((btn) => {
      const active = btn.getAttribute('data-pick-hero') === heroId;
      btn.classList.toggle('is-active', active);
      btn.setAttribute('aria-checked', String(active));
    });
    saveEcoState();
    playSfx('chat_pop.wav');
  }
  document.querySelectorAll('[data-pick-hero]').forEach((btn) => {
    btn.addEventListener('click', () => selectHeroId(btn.getAttribute('data-pick-hero')));
  });
  document.getElementById('select-hero')?.addEventListener('change', (e) => selectHeroId(e.target.value));

  // Study Room Hub Dialog (Create / Join Public or by Room Code)
  async function openRoomHubDialog() {
    const dlg = document.getElementById('room-hub-dialog');
    const statusEl = document.getElementById('room-hub-status');
    const listEl = document.getElementById('room-hub-list');
    if (!dlg) return;
    dlg.showModal();
    if (!state.auth?.idToken) {
      if (statusEl) statusEl.textContent = 'Hãy Đăng nhập đồng bộ (góc trên bên phải) để tạo hoặc tham gia phòng học thật cùng bạn bè!';
      if (listEl) listEl.replaceChildren();
      return;
    }
    if (statusEl) statusEl.textContent = 'Đang tải phòng học công khai...';
    try {
      const res = await fetchWithAuth('/v1/study-rooms/public');
      if (!res.ok) throw new Error('HTTP ' + res.status);
      const data = await res.json();
      const rooms = Array.isArray(data.rooms) ? data.rooms : [];
      if (statusEl) statusEl.textContent = `Có ${rooms.length} phòng công khai đang mở trên MindClock.`;
      if (listEl) {
        listEl.replaceChildren();
        if (!rooms.length) {
          const p = document.createElement('p');
          p.className = 'muted-small';
          p.textContent = 'Chưa có phòng nào đang mở. Tạo phòng mới ngay ở khung trên!';
          listEl.appendChild(p);
        } else {
          for (const r of rooms) {
            const row = document.createElement('div');
            row.className = 'story-row';
            const info = document.createElement('div');
            const h4 = document.createElement('h4');
            h4.textContent = `${r.title} (${r.roomCode})`;
            const p = document.createElement('p');
            p.textContent = `${r.subjectCode || 'TOAN'} · ${r.gradeLevel} · ${r.memberCount}/${r.maxMembers} bạn · Chủ phòng: ${r.ownerAlias}`;
            info.append(h4, p);
            const joinBtn = document.createElement('button');
            joinBtn.type = 'button';
            joinBtn.className = 'btn btn--xs btn--teal';
            joinBtn.textContent = 'Vào phòng';
            joinBtn.addEventListener('click', () => joinStudyRoomById(r.id, r.title, r.roomCode));
            row.append(info, joinBtn);
            listEl.appendChild(row);
          }
        }
      }
    } catch (_) {
      if (statusEl) statusEl.textContent = 'Không tải được danh sách phòng lúc này.';
    }
  }

  async function joinStudyRoomById(roomId, title, code) {
    if (!state.auth?.idToken) return;
    try {
      const res = await fetchWithAuth(`/v1/study-rooms/${encodeURIComponent(roomId)}/join`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ roomCode: code || null, micEnabled: false }),
      });
      if (res.ok) {
        state.activeRoomCode = code || roomId;
        completeStoryChapter('c3');
        document.getElementById('room-hub-dialog')?.close();
        pushToast(`Đã vào phòng "${title}" (${code || ''})!`);
        await switchMap('group-study-room');
      } else {
        const d = await res.json().catch(() => ({}));
        pushToast(d?.error?.message || 'Không thể vào phòng học này.');
      }
    } catch (_) {
      pushToast('Lỗi kết nối khi tham gia phòng.');
    }
  }

  document.getElementById('btn-open-rooms-hub')?.addEventListener('click', openRoomHubDialog);

  document.getElementById('room-create-form')?.addEventListener('submit', async (e) => {
    e.preventDefault();
    if (!state.auth?.idToken) {
      pushToast('Vui lòng đăng nhập tài khoản trước khi tạo phòng học.');
      document.getElementById('auth-dialog')?.showModal();
      return;
    }
    const title = document.getElementById('room-title-input').value.trim();
    if (!title) return;
    const subjectCode = document.getElementById('room-subject-select')?.value || 'TOAN';
    const gradeLevel = document.getElementById('room-grade-select')?.value || 'Lớp 11';
    const maxMembers = Number(document.getElementById('room-max-select')?.value || 4);
    try {
      const res = await fetchWithAuth('/v1/study-rooms', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          title,
          subjectCode,
          gradeLevel,
          visibility: 'public',
          maxMembers,
        }),
      });
      const data = await res.json().catch(() => ({}));
      if (res.ok) {
        state.activeRoomCode = data.roomCode || data.id;
        document.getElementById('room-title-input').value = '';
        completeStoryChapter('c3');
        document.getElementById('room-hub-dialog')?.close();
        pushToast(`Đã tạo & vào phòng "${data.title || title}" (Mã: ${data.roomCode || ''})!`);
        loadPublicRooms();
        await switchMap('group-study-room');
      } else {
        pushToast(data?.error?.message || 'Không tạo được phòng học.');
      }
    } catch (_) {
      pushToast('Lỗi mạng khi tạo phòng.');
    }
  });

  document.getElementById('room-join-code-form')?.addEventListener('submit', async (e) => {
    e.preventDefault();
    if (!state.auth?.idToken) {
      pushToast('Vui lòng đăng nhập trước khi vào phòng bằng mã.');
      return;
    }
    const code = document.getElementById('room-code-input').value.trim().toUpperCase();
    if (!code) return;
    try {
      const res = await fetchWithAuth('/v1/study-rooms/public');
      if (res.ok) {
        const data = await res.json();
        const found = (data.rooms || []).find((r) => String(r.roomCode || '').toUpperCase() === code);
        if (found) {
          await joinStudyRoomById(found.id, found.title, found.roomCode);
          return;
        }
      }
      pushToast(`Không tìm thấy phòng công khai có mã "${code}".`);
    } catch (_) {}
  });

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
    if (state.timerRunning) {
      if (state.mapId === 'solo-study-room') completeStoryChapter('c2');
      if (state.auth?.idToken) ensureWebStudySessionStarted();
    }
    syncInRoomClockUi();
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

  // Proactive NPC Gemini Ask (fixes replyTextVi + multi-turn history + contextual offline)
  document.getElementById('npc-ask-form')?.addEventListener('submit', async (e) => {
    e.preventDefault();
    const input = document.getElementById('npc-ask-input');
    const q = input.value.trim();
    if (!q || !state.activeNpc) return;
    input.value = '';
    const npcId = state.activeNpc.id;
    const hist = npcHistories[npcId] || [];
    const askSubject = document.getElementById('npc-subject-select')?.value || state.studySubject || 'TOAN';
    if (!state.auth || !state.auth.idToken) {
      showVietsub(
        state.activeNpc.name,
        'Bạn hãy bấm Đăng nhập (Google 1 chạm hoặc Email) để trò chuyện trực tiếp với Gemini AI nhé!'
      );
      dialog?.showModal();
      initGoogleSignInOnModal();
      return;
    }
    showVietsub(state.activeNpc.name, `Đang gọi Gemini AI môn ${SUBJECT_LABELS_VI[askSubject] || askSubject}...`);
    try {
      const res = await fetchWithAuth('/v1/cafe/npc/ask', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          npcId,
          questionText: q,
          gradeLevel: state.meProfile?.gradeLevel || 'Lớp 11',
          subjectCode: askSubject,
          recentTurns: hist.slice(-3),
          playerContext: {
            winStreak: Number(state.combatWinStreak || 0),
            studyStreakDays: Number(state.meProfile?.streakDays || 0),
            consecutiveWrong: Number(state.consecutiveWrongAnswers || 0),
            justDefeatedBossLevel: Number(state.justDefeatedBossLevel || 0),
          },
        }),
      });
      if (res.ok) {
        const data = await res.json();
        const line = data.replyTextVi || (Array.isArray(data.vietsubLines) ? data.vietsubLines.join(' ') : '');
        const reply = [line, data.followUpHintVi].filter(Boolean).join(' ');
        hist.push(
          { role: 'user', contentVi: q.slice(0, 390) },
          { role: 'assistant', contentVi: (line || reply).slice(0, 390) }
        );
        npcHistories[npcId] = hist.slice(-6);
        const personaTag = data.personaArchetypeLabelVi ? ` [${data.personaArchetypeLabelVi}]` : '';
        const speakerLabel = data.isFallback
          ? `${state.activeNpc.name}${personaTag} (Dự phòng)`
          : `${state.activeNpc.name}${personaTag} · Gemini AI`;
        showVietsub(speakerLabel, reply);
        return;
      }
      showVietsub(
        state.activeNpc.name,
        `Máy chủ AI trả mã HTTP ${res.status}. Vui lòng kiểm tra phiên đăng nhập hoặc thử lại sau ít giây.`
      );
    } catch (_) {
      showVietsub(
        state.activeNpc.name,
        'Không kết nối được tới máy chủ FastAPI để gọi Gemini AI. Hãy kiểm tra backend hoặc mạng internet.'
      );
    }
  });

  // Auth Sync with App
  let authMode = 'login';
  const dialog = document.getElementById('auth-dialog');
  const errEl = document.getElementById('auth-error');

  function setAuthMode(mode) {
    authMode = mode;
    document.getElementById('auth-alias-wrap')?.classList.toggle('hidden', mode !== 'register');
    document.getElementById('auth-confirm-wrap')?.classList.toggle('hidden', mode !== 'register');
    const confirmInput = document.getElementById('auth-password-confirm');
    if (confirmInput) confirmInput.required = mode === 'register';
    document.getElementById('auth-submit-btn').textContent =
      mode === 'register' ? 'Tạo tài khoản & Đồng bộ App' : 'Đăng nhập & Đồng bộ';
    errEl?.classList.add('hidden');
  }

  const DISPOSABLE_DOMAINS_WEB = new Set([
    'mailinator.com', 'tempmail.com', 'temp-mail.org', 'temp-mail.io',
    '10minutemail.com', '10minutemail.net', 'guerrillamail.com', 'guerrillamail.org',
    'yopmail.com', 'yopmail.fr', 'sharklasers.com', 'trashmail.com',
    'throwawaymail.com', 'getnada.com', 'mohmal.com', 'fakeinbox.com',
    'dispostable.com', 'maildrop.cc', 'emailondeck.com', 'mytemp.email',
    'example.com', 'example.org', 'example.net', 'test.com',
  ]);
  const EMAIL_TYPO_MAP = {
    'gmai.com': 'gmail.com',
    'gmial.com': 'gmail.com',
    'gmail.con': 'gmail.com',
    'gmail.cm': 'gmail.com',
    'gnail.com': 'gmail.com',
    'yaho.com': 'yahoo.com',
    'yahoo.con': 'yahoo.com',
    'hotmai.com': 'hotmail.com',
    'hotmail.con': 'hotmail.com',
    'outlok.com': 'outlook.com',
    'outlook.con': 'outlook.com',
  };

  function validateRealEmailClient(rawEmail) {
    const email = String(rawEmail || '').trim().toLowerCase();
    if (!email || email.includes('..') || !/^[a-z0-9][a-z0-9._+-]*@[a-z0-9.-]+\.[a-z]{2,24}$/.test(email)) {
      return 'Vui lòng nhập địa chỉ email hợp lệ (VD: ten@gmail.com).';
    }
    const domain = email.split('@')[1];
    if (EMAIL_TYPO_MAP[domain]) {
      return `Tên miền "@${domain}" có vẻ bị gõ nhầm. Ý bạn là "@${EMAIL_TYPO_MAP[domain]}"?`;
    }
    if (DISPOSABLE_DOMAINS_WEB.has(domain) || domain.endsWith('.invalid') || domain.endsWith('.local')) {
      return 'Vui lòng dùng địa chỉ email cá nhân đang hoạt động.';
    }
    return '';
  }

  let authProvidersInfo = null;
  let authProvidersPromise = null;
  let gsiInitialized = false;

  async function preloadAuthProviders() {
    if (authProvidersInfo) return authProvidersInfo;
    if (!authProvidersPromise) {
      authProvidersPromise = fetch('/v1/auth/providers')
        .then((res) => (res.ok ? res.json() : null))
        .then((data) => {
          if (data) authProvidersInfo = data;
          return authProvidersInfo;
        })
        .catch(() => null);
    }
    return authProvidersPromise;
  }

  async function exchangeGoogleCredential(credential) {
    errEl?.classList.add('hidden');
    try {
      const res = await fetch('/v1/auth/google', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ idToken: credential }),
      });
      const body = await res.json();
      if (!res.ok) {
        errEl.textContent = body?.error?.message || 'Đăng nhập Google không thành công.';
        errEl.classList.remove('hidden');
        return;
      }
      state.auth = body;
      localStorage.setItem('mindclock_web_auth_v1', JSON.stringify(body));
      dialog?.close();
      applyAuthUi();
      pushToast(`Đã đăng nhập Google (${body.email})!`);
      if (body.isNewUser) {
        openOnboardingWizard(body);
      }
    } catch (_) {
      errEl.textContent = 'Không kết nối được máy chủ khi xác thực Google.';
      errEl.classList.remove('hidden');
    }
  }

  function renderGoogleButtonIfReady(clientId) {
    if (!clientId || !window.google?.accounts?.id) return false;
    if (!gsiInitialized) {
      window.google.accounts.id.initialize({
        client_id: clientId,
        callback: (resp) => resp?.credential && exchangeGoogleCredential(resp.credential),
        use_fedcm_for_prompt: true,
      });
      gsiInitialized = true;
    }
    const slot = document.getElementById('google-gsi-btn');
    if (slot) {
      slot.classList.remove('hidden');
      if (!slot.hasChildNodes()) {
        window.google.accounts.id.renderButton(slot, { theme: 'filled_blue', size: 'large', width: 320, text: 'continue_with' });
      }
      document.getElementById('btn-google-signin')?.classList.add('hidden');
    }
    return true;
  }

  const DEFAULT_GOOGLE_WEB_CLIENT_ID =
    '357973416738-f7tjs798n28il77ach29n84jjqqpj2nc.apps.googleusercontent.com';

  function initGoogleOAuthTokenClient(scope, callback, clientIdOverride) {
    const clientId = clientIdOverride || authProvidersInfo?.googleClientId || DEFAULT_GOOGLE_WEB_CLIENT_ID;
    if (!clientId || !window.google?.accounts?.oauth2?.initTokenClient) return null;
    return window.google.accounts.oauth2.initTokenClient({
      client_id: clientId,
      scope: scope || 'openid email profile',
      callback,
    });
  }

  async function initGoogleSignInOnModal() {
    const info = await preloadAuthProviders();
    const clientId = info?.googleClientId || DEFAULT_GOOGLE_WEB_CLIENT_ID;
    if (!clientId) return false;
    if (renderGoogleButtonIfReady(clientId)) return true;
    const existingScript = document.getElementById('gsi-client-script');
    if (existingScript) {
      existingScript.addEventListener('load', () => renderGoogleButtonIfReady(clientId), { once: true });
      return false;
    }
    const s = document.createElement('script');
    s.id = 'gsi-client-script';
    s.src = 'https://accounts.google.com/gsi/client';
    s.async = true;
    s.onload = () => renderGoogleButtonIfReady(clientId);
    document.head.appendChild(s);
    return false;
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
        if (badgeImg) badgeImg.src = `/cafe-assets/badges/${state.pickedBadgeId}.png?v=t119`;
        const titleEl = document.getElementById('metric-title');
        if (titleEl) titleEl.textContent = `Danh hiệu: ${me.equippedTitleVi || 'Tân binh'}`;

        // Sync study/NPC/boss/room subjects & gradeLevel to logged-in user's profile
        const firstSubj = Array.isArray(me.selectedSubjects) && me.selectedSubjects.length ? me.selectedSubjects[0] : null;
        if (firstSubj) {
          state.studySubject = firstSubj;
          for (const selId of ['study-subject-select', 'npc-subject-select', 'boss-subject-select', 'room-subject-select']) {
            const sEl = document.getElementById(selId);
            if (sEl && Array.from(sEl.options).some((o) => o.value === firstSubj)) sEl.value = firstSubj;
          }
        }
        const roomGrade = document.getElementById('room-grade-select');
        if (roomGrade && me.gradeLevel) roomGrade.value = me.gradeLevel;
        updateStoryBanner();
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
    const onboardingBtn = document.getElementById('btn-open-onboarding');
    const createRoomBtn = document.getElementById('btn-create-web-room');
    if (state.auth && state.auth.idToken) {
      reloadEcoForCurrentUser();
      if (status) status.textContent = `Đã đồng bộ tài khoản: ${state.auth.alias || state.auth.email}`;
      if (btn) btn.textContent = `${state.auth.alias || 'Tài khoản'} · Đăng xuất`;
      saveStudyBtn?.classList.remove('hidden');
      customizerBtn?.classList.remove('hidden');
      onboardingBtn?.classList.remove('hidden');
      createRoomBtn?.classList.remove('hidden');
      syncProfileAndProgress();
      loadPublicRooms();
    } else {
      state.meProfile = null;
      reloadEcoForCurrentUser();
      if (status) status.textContent = 'Đăng nhập để đồng bộ XP, chuỗi ngày học và phòng học cùng điện thoại';
      if (meta) meta.textContent = 'Tài khoản đăng ký trên Web dùng chung trực tiếp trên iOS TestFlight và Android APK.';
      if (btn) btn.textContent = 'Đăng nhập đồng bộ';
      saveStudyBtn?.classList.add('hidden');
      customizerBtn?.classList.add('hidden');
      onboardingBtn?.classList.add('hidden');
      createRoomBtn?.classList.add('hidden');
      const badgeImg = document.getElementById('web-equipped-badge-img');
      if (badgeImg) badgeImg.src = '/cafe-assets/badges/tan_binh.png?v=t119';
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

  // Showcase Tabs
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
      img.src = `${b.assetPath || `/cafe-assets/badges/${b.id}.png`}?v=t119`;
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
      pushToast(`Đã gắn danh hiệu "${data.equippedTitleVi}"!`);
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
          empty.textContent = 'Hiện chưa có phòng công khai nào đang mở. Bấm "+ Tạo Phòng học" để mở bàn mới!';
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

  document.getElementById('btn-create-web-room')?.addEventListener('click', async () => {
    if (!state.auth?.idToken) return;
    try {
      const res = await fetchWithAuth('/v1/study-rooms', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          title: `Phòng Cafe ${state.meProfile?.alias || 'Web'}`,
          subjectCode: 'TOAN',
          gradeLevel: state.meProfile?.gradeLevel || 'Lớp 11',
          visibility: 'public',
          maxMembers: 4,
        }),
      });
      if (res.ok) {
        completeStoryChapter('c3');
        pushToast('Đã tạo phòng học mới đồng bộ lên App!');
        loadPublicRooms();
        switchMap('group-study-room');
      }
    } catch (_) {}
  });

  document.getElementById('btn-open-auth')?.addEventListener('click', () => {
    if (state.auth && state.auth.idToken) {
      state.auth = null;
      localStorage.removeItem('mindclock_web_auth_v1');
      applyAuthUi();
      return;
    }
    dialog?.showModal();
    initGoogleSignInOnModal();
  });
  document.getElementById('btn-google-signin')?.addEventListener('click', async () => {
    errEl?.classList.add('hidden');
    await initGoogleSignInOnModal();
    if (authProvidersInfo?.googleEnabled && window.google?.accounts?.id) {
      renderGoogleButtonIfReady(authProvidersInfo.googleClientId);
      window.google.accounts.id.prompt((notification) => {
        if (notification?.isNotDisplayed?.() || notification?.isSkippedMoment?.()) {
          errEl.textContent = 'Trình duyệt chặn bật nhanh One-Tap. Hãy bấm nút "Continue with Google" phía trên hoặc kiểm tra Google Cloud Console đã thêm origin hiện tại.';
          errEl.classList.remove('hidden');
        }
      });
      return;
    }
    errEl.textContent = 'Đăng nhập Google chưa bật hoặc đang tải (kiểm tra GOOGLE_OAUTH_CLIENT_ID & Authorized JavaScript Origins). Bạn vẫn có thể đăng ký bằng email thật ngay ở trên.';
    errEl.classList.remove('hidden');
  });

  // Web Onboarding & Subject Setup 3-Step Wizard
  const obDialog = document.getElementById('onboarding-dialog');
  const obErrEl = document.getElementById('ob-error');
  let obSelectedSubjects = ['TOAN', 'NGU_VAN', 'TIENG_ANH'];

  function syncObSubjectButtons() {
    document.querySelectorAll('[data-ob-subj]').forEach((chip) => {
      const code = chip.getAttribute('data-ob-subj');
      const active = obSelectedSubjects.includes(code);
      chip.classList.toggle('is-active', active);
      chip.setAttribute('aria-pressed', String(active));
    });
  }

  function setOnboardingStep(stepNum) {
    document.querySelectorAll('[data-ob-panel]').forEach((p) => {
      p.classList.toggle('hidden', Number(p.getAttribute('data-ob-panel')) !== stepNum);
    });
    document.querySelectorAll('[data-ob-pill]').forEach((pill) => {
      pill.classList.toggle('is-active', Number(pill.getAttribute('data-ob-pill')) <= stepNum);
    });
    if (stepNum === 3) {
      const alias = document.getElementById('ob-alias-input')?.value.trim() || 'Học viên';
      const grade = document.getElementById('ob-grade-select')?.value || 'Lớp 11';
      const goal = document.getElementById('ob-goal-input')?.value.trim() || 'Vững kiến thức THPT';
      const wake = document.getElementById('ob-wake-input')?.value || '06:00';
      const summary = document.getElementById('ob-summary-box');
      if (summary) {
        const subjLabels = obSelectedSubjects.map((c) => SUBJECT_LABELS_VI[c] || c).join(', ');
        summary.innerHTML = '';
        const rows = [
          `Học viên: ${alias} · ${grade}`,
          `Môn trọng tâm (${obSelectedSubjects.length}): ${subjLabels}`,
          `Mục tiêu: ${goal}`,
          `Giờ dậy tham chiếu: ${wake} (cài chuông báo thức chính thức trên app Android/iOS để reo màn hình khóa)`,
        ];
        rows.forEach((txt) => {
          const p = document.createElement('p');
          p.style.margin = '4px 0';
          p.textContent = txt;
          summary.appendChild(p);
        });
      }
    }
  }

  function openOnboardingWizard(prefill) {
    if (!obDialog) return;
    obErrEl?.classList.add('hidden');
    const prof = state.meProfile || prefill || {};
    const aliasInput = document.getElementById('ob-alias-input');
    if (aliasInput) aliasInput.value = prof.alias || state.auth?.alias || '';
    const gradeSelect = document.getElementById('ob-grade-select');
    if (gradeSelect && prof.gradeLevel) gradeSelect.value = prof.gradeLevel;
    const goalInput = document.getElementById('ob-goal-input');
    if (goalInput && prof.goalLabel) goalInput.value = prof.goalLabel;
    if (Array.isArray(prof.selectedSubjects) && prof.selectedSubjects.length) {
      obSelectedSubjects = prof.selectedSubjects.slice();
    } else {
      obSelectedSubjects = ['TOAN', 'NGU_VAN', 'TIENG_ANH'];
    }
    syncObSubjectButtons();
    setOnboardingStep(1);
    obDialog.showModal();
  }

  document.querySelectorAll('[data-ob-subj]').forEach((chip) => {
    chip.addEventListener('click', () => {
      const code = chip.getAttribute('data-ob-subj');
      if (!code) return;
      if (obSelectedSubjects.includes(code)) {
        if (obSelectedSubjects.length > 1) {
          obSelectedSubjects = obSelectedSubjects.filter((x) => x !== code);
        }
      } else {
        obSelectedSubjects = [...obSelectedSubjects, code];
      }
      syncObSubjectButtons();
    });
  });
  document.getElementById('btn-ob-next-1')?.addEventListener('click', () => setOnboardingStep(2));
  document.getElementById('btn-ob-back-2')?.addEventListener('click', () => setOnboardingStep(1));
  document.getElementById('btn-ob-next-2')?.addEventListener('click', () => setOnboardingStep(3));
  document.getElementById('btn-ob-back-3')?.addEventListener('click', () => setOnboardingStep(2));
  document.getElementById('btn-open-onboarding')?.addEventListener('click', () => openOnboardingWizard());

  document.getElementById('onboarding-form')?.addEventListener('submit', async (e) => {
    e.preventDefault();
    obErrEl?.classList.add('hidden');
    const alias = document.getElementById('ob-alias-input')?.value.trim() || '';
    const gradeLevel = document.getElementById('ob-grade-select')?.value || 'Lớp 11';
    const heroId = document.getElementById('ob-hero-select')?.value || 'an-nhien';
    const goalLabel = document.getElementById('ob-goal-input')?.value.trim() || '';
    if (!alias) {
      obErrEl.textContent = 'Vui lòng nhập biệt danh học tập.';
      obErrEl.classList.remove('hidden');
      setOnboardingStep(1);
      return;
    }
    selectHero(heroId);
    try {
      const res = await fetchWithAuth('/v1/me', {
        method: 'PATCH',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          alias,
          gradeLevel,
          selectedSubjects: obSelectedSubjects,
          goalLabel,
        }),
      });
      const updated = await res.json();
      if (!res.ok) {
        obErrEl.textContent = updated?.error?.message || 'Không lưu được lộ trình lên máy chủ.';
        obErrEl.classList.remove('hidden');
        return;
      }
      state.meProfile = updated;
      state.auth = { ...state.auth, alias: updated.alias || alias };
      localStorage.setItem('mindclock_web_auth_v1', JSON.stringify(state.auth));
      obDialog?.close();
      applyAuthUi();
      pushToast(`Đã lưu lộ trình ${gradeLevel} (${obSelectedSubjects.length} môn) & đồng bộ sang App!`);
      document.getElementById('play-cafe')?.scrollIntoView({ behavior: 'smooth', block: 'start' });
    } catch (_) {
      obErrEl.textContent = 'Không kết nối được máy chủ MindClock.';
      obErrEl.classList.remove('hidden');
    }
  });
  document.getElementById('auth-email')?.addEventListener('blur', (e) => {
    const hint = document.getElementById('auth-email-hint');
    if (!hint) return;
    const msg = e.target.value.trim() ? validateRealEmailClient(e.target.value) : '';
    hint.textContent = msg;
    hint.style.color = msg ? '#e86a7d' : '';
  });
  document.getElementById('tab-login')?.addEventListener('click', () => setAuthMode('login'));
  document.getElementById('tab-register')?.addEventListener('click', () => setAuthMode('register'));
  document.getElementById('btn-refresh-rooms')?.addEventListener('click', loadPublicRooms);

  document.getElementById('auth-form')?.addEventListener('submit', async (e) => {
    e.preventDefault();
    errEl?.classList.add('hidden');
    const email = document.getElementById('auth-email').value.trim();
    const password = document.getElementById('auth-password').value;
    const confirmPw = document.getElementById('auth-password-confirm')?.value || '';
    const alias = document.getElementById('auth-alias').value.trim();
    if (authMode === 'register') {
      const emailErr = validateRealEmailClient(email);
      if (emailErr) {
        errEl.textContent = emailErr;
        errEl.classList.remove('hidden');
        return;
      }
      if (password !== confirmPw) {
        errEl.textContent = 'Mật khẩu xác nhận không khớp.';
        errEl.classList.remove('hidden');
        return;
      }
    }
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
      if (authMode === 'register' || body.isNewUser) {
        pushToast(`Chào mừng ${body.alias || body.email}! Hãy chọn Lớp & Môn học của bạn.`);
        openOnboardingWizard(body);
      } else {
        pushToast(`Chào mừng ${body.alias || body.email}! Đã bật NPC AI & đồng bộ hồ sơ.`);
      }
    } catch (_) {
      errEl.textContent = 'Không kết nối được máy chủ MindClock.';
      errEl.classList.remove('hidden');
    }
  });

  try {
    const saved = localStorage.getItem('mindclock_web_auth_v1');
    if (saved) state.auth = JSON.parse(saved);
  } catch (_) {}
  preloadAuthProviders();
  pickBossForSubject(state.studySubject || 'TOAN');
  saveEcoState();
  updateStoryBanner();
  applyAuthUi();
  runEngineBootSequence();
  requestAnimationFrame(frame);
})();
