# Bộ Prompt Tổng Hợp Tạo Đủ Asset Thật MindClock (Nhân Vật · Map · Item · Rank & Danh Hiệu · FX)

> **Quy tắc cắt & đồng bộ tự động:** Khi bạn tạo xong và gửi ảnh vào chat, giữ đúng nền phẳng (`#FFFFFF` trắng tinh khiết cho Nhân vật/Item/Badge; `#000000` đen tuyền cho FX) và **KHÔNG kẻ đường chia ô, KHÔNG viết chữ tên**. Mình sẽ dùng script Python tự động tách nền RGBA, cắt đều ô và đóng gói vào `assets/cafe_v2/` chuẩn khung `112×112` / `16:9`.

---

## NHÓM 1. MAP (Mỗi Map 1 Prompt Riêng, tỉ lệ `16:9` ngang)

### 1.1. Map Phòng Học Một Mình (`solo-study-room`)
```text
Cozy 16-bit SNES/GBA pixel art 2D top-down 3/4 game environment interior map (NO characters, NO text, NO UI), matching warm wooden MindClock Study Cafe pixel art style. Intimate solo study sanctuary room: sunlit arched window at top pouring warm golden sunbeams onto honey-oak floorboards (#c98b54), single solid wood study desk in front of the window with a glowing amber candle, open notebook, desk lamp, tall oak bookshelf filled with books on top-right, vintage mini-jukebox in top-left corner, monstera plant pot, cream oval sun rug in center walk area, wooden doorway on left wall and glowing cyan/teal parallel-world arch portal on right wall. Crisp dark pixel outlines, clear walkable lanes. Aspect ratio 16:9.
```

### 1.2. Map Phòng Học Nhóm & Quỹ Trà Sữa (`group-study-room`)
```text
Cozy 16-bit SNES/GBA pixel art 2D top-down 3/4 game environment interior map (NO characters, NO text, NO UI), matching warm wooden MindClock Study Cafe art style. Collaborative group study room: honey-oak wood floor (#c98b54) with large deep-teal woven center rug (#0d7377), long oak group study table in center with 6 empty wooden chairs and space for milk tea cups & laptops, large rolling whiteboard with geometry curves on north wall, neon jukebox & podcast mic stand on left, milk-tea & snack shelf at bottom corner, open wooden exit doorway at top wall. Warm Edison bulb lighting, crisp dark pixel outlines, generous walkable space around table. Aspect ratio 16:9.
```

### 1.3. Map Sân Thi Đấu PvP & Boss (`boss-arena`)
```text
Cozy-epic 16-bit SNES pixel art 2D top-down 3/4 battle arena interior map (NO characters, NO text, NO UI), matching MindClock pixel art style shifted to twilight study cosmos. Circular academic colosseum courtyard with dark slate-indigo stone tile floor (#1e293b) inlaid with a glowing cyan-teal geometric rune circle (#0d7377) in the center, 4 ancient glowing library study pillars in corners, ornate raised Boss stone pedestal at north end, brass-and-cyan quiz terminal podium at right side, glowing teal cafe portal arch at left edge. Dramatic rim lighting, clean open central duel floor. Aspect ratio 16:9.
```

### 1.4. Map Phòng Thử Thách Dậy Sớm & Chốt Sổ 60% (`challenge-sanctuary`)
```text
Crisp 16-bit SNES pixel art 2D top-down 3/4 trial chamber map (NO characters, NO text, NO UI), matching MindClock Study Cafe pixel art style. Morning Awakening Trial Hall: warm sunrise amber-and-wood floor lit by huge eastern glass skylight casting sunrise beams, giant golden brass mechanical alarm-clock shrine at north wall, 3 challenge podiums (1 Quick MCQ, 1 Mini-Quiz 60% Desk, 1 Rescue Bell Shrine) arranged cleanly with wide walkable stone paths, potted laurel plants, glowing exit arch at south wall. Crisp pixel outlines, bright motivational dawn palette. Aspect ratio 16:9.
```

---

## NHÓM 2. NHÂN VẬT CŨ BỊ ĐƠ & BOSS (Làm lại có chuyển động thật 4×4, tỉ lệ `1:1`)

### 2.1. `an-nhien` (Nhân vật chính Nữ — thay bản đứng đơ cũ)
```text
Cozy 16-bit SNES/GBA pixel art 2D game character sprite sheet on a pure solid white #FFFFFF background, 4x4 uniform grid (16 poses total), NO grid lines, NO text labels, NO circular rings under feet. Character: An Nhien, Vietnamese high school girl, shoulder-length chestnut brown hair, teal-green bomber jacket over cream shirt, navy pleated skirt, white sneakers, headphones around neck, tan notebook.
Row 1 (4 frames): Idle animation (gentle breathing, blinking, hair sway, subtle posture shift).
Row 2 (4 frames): Distinct Walk cycle side-facing right (clear left foot forward, passing, right foot forward, passing with arm swing).
Row 3 (4 frames): 2 frames sitting at desk writing in notebook + 2 frames expressive talking gestures with both hands.
Row 4 (4 frames): 2 frames casting glowing teal study focus tablet + 2 frames happy victory jump cheer with raised arms.
Aspect ratio 1:1.
```

### 2.2. `minh-barista` (Chủ quầy Minh Barista — thay bản đứng đơ cũ)
```text
Cozy 16-bit SNES/GBA pixel art 2D game character sprite sheet on a pure solid white #FFFFFF background, 4x4 uniform grid (16 poses total), NO grid lines, NO text labels, NO rings under feet. Character: Minh Barista, friendly Gen-Z Vietnamese cafe barista guy, messy dark brown hair, cream t-shirt, warm brown barista apron with teal pin, dark trousers, sneakers.
Row 1 (4 frames): Idle breathing shift holding a small espresso cup & cloth.
Row 2 (4 frames): Distinct Walk cycle right (clear stepping legs carrying coffee tray).
Row 3 (4 frames): 2 frames leaning forward pouring latte/espresso + 2 frames friendly waving & talking gestures.
Row 4 (4 frames): 2 frames holding "Quỹ Trà Sữa" clipboard aloft + 2 frames joyful thumbs-up cheer.
Aspect ratio 1:1.
```

### 2.3. `boss-dao-ham` (Boss Toán Đạo Hàm — thay bản đứng đơ cũ)
```text
16-bit SNES pixel art RPG boss sprite sheet on a pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO rings under feet. Character: Boss Dao Ham, imposing golden-teal brass clockwork automaton scholar with glowing cyan visor, floating twin calculus books showing parabola curves, concentric brass rings.
Row 1 (4 frames): Idle hover pulsing core and flapping open floating books.
Row 2 (4 frames): Heavy menacing advance march/glide cycle toward right.
Row 3 (4 frames): 2 frames stunned hit recoil leaning back with amber sparks + 2 frames firing cyan parabola laser beam.
Row 4 (4 frames): 2 frames enraged glowing aura + 2 frames defeated collapse onto knees with books falling flat.
Aspect ratio 1:1.
```

### 2.4. `boss-ngu-phap` (Boss Tiếng Anh & Ngữ Pháp — thay codeart 2-frame)
```text
16-bit SNES pixel art RPG boss sprite sheet on a pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO rings under feet. Character: Boss Ngu Phap, aristocratic midnight-violet & gold phantom librarian wearing a brass monocle, tattered scholar cloak lined with floating golden grammar cards, wielding a giant glowing fountain-pen staff.
Row 1 (4 frames): Idle hover fluttering cloak & orbiting grammar cards.
Row 2 (4 frames): Smooth floating glide cycle toward right.
Row 3 (4 frames): 2 frames hit-flash stagger recoil + 2 frames sweeping fountain-pen staff casting golden ink arc.
Row 4 (4 frames): 2 frames summoning crimson ink storm aura + 2 frames defeated cloak collapsing neatly onto floor.
Aspect ratio 1:1.
```

### 2.5. `boss-phan-ung` (Boss Hóa Học Phản Ứng — thay codeart 2-frame)
```text
16-bit SNES pixel art RPG boss sprite sheet on a pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO rings under feet. Character: Boss Phan Ung, eccentric neon-emerald & amber alchemist crystal golem with glowing Erlenmeyer flask chest core, bubbling test-tube shoulder cannons, brass safety goggles.
Row 1 (4 frames): Idle bubbling chest potion & shifting crystal shoulders.
Row 2 (4 frames): Heavy stomp walk cycle toward right.
Row 3 (4 frames): 2 frames cracked glass hit recoil + 2 frames firing bright emerald chemical beam from chest flask.
Row 4 (4 frames): 2 frames overcharge orange-amber crystal eruption + 2 frames defeated dimmed crystals kneeling down.
Aspect ratio 1:1.
```

---

## NHÓM 3. 11 NPC CÒN THIẾU (Mỗi người 1 Prompt 4×4 độc lập, copy là tạo ngay)

> Tất cả dùng chuẩn **4×4 grid, 1:1 vuông, nền trắng tinh khiết `#FFFFFF`, không lưới, không chữ, không vòng tròn dưới chân**; Hàng 1 Idle 4f, Hàng 2 Walk sang phải 4f (chân bước tay vung rõ), Hàng 3 Sit 2f + Talk vung tay 2f, Hàng 4 Giảng/Thi triển chuyên môn 2f + Ăn mừng 2f.

### 3.1. `thay-kien-toan` (Thầy Kiên — Toán THPT)
```text
Cozy 16-bit SNES pixel art 2D RPG character sprite sheet on pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO foot rings. Character: Thay Kien, calm Vietnamese male math teacher in late 20s, neat parted black hair, thin rectangular glasses, cream rolled-sleeve shirt, dark charcoal vest, dark slacks, holding wooden ruler and white chalk. Row 1: 4-frame idle breathing/blinking. Row 2: 4-frame clear side walk cycle right with stepping legs. Row 3: 2 frames sitting grading paper + 2 frames lecturing with expressive hand gestures. Row 4: 2 frames drawing glowing geometry parabola in air + 2 frames proud encouraging cheer. Aspect ratio 1:1.
```

### 3.2. `ong-hoa-ngu-van` (Ông Hòa Hoài Cổ — Ngữ văn THPT)
```text
Cozy 16-bit SNES pixel art 2D RPG character sprite sheet on pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO foot rings. Character: Ong Hoa, wise elderly Vietnamese literature scholar grandfather, silver-white hair and tidy goatee, round vintage glasses, warm dark brown collared linen tunic, holding classic poetry book & bamboo calligraphy brush. Row 1: 4-frame idle stroking beard/blinking gently. Row 2: 4-frame calm side walk cycle right with stepping feet. Row 3: 2 frames sitting reading open book + 2 frames poetic talking gestures. Row 4: 2 frames brushing glowing golden ink calligraphy + 2 frames warm joyful smile nodding with hands raised. Aspect ratio 1:1.
```

### 3.3. `ms-vy-anh` (Ms. Vy — Tiếng Anh THPT)
```text
Cozy 16-bit SNES pixel art 2D RPG character sprite sheet on pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO foot rings. Character: Ms. Vy, energetic young Vietnamese female English teacher, wavy auburn ponytail, stylish beige blazer over white tee, dark skirt, holding red flashcard deck & clip-on mic. Row 1: 4-frame upbeat idle sway. Row 2: 4-frame brisk side walk cycle right. Row 3: 2 frames sitting checking flashcards + 2 frames lively bilingual talking gestures. Row 4: 2 frames raising glowing English flashcard + 2 frames bright two-hand celebration cheer. Aspect ratio 1:1.
```

### 3.4. `anh-hai-ly` (Anh Hải — Vật lí THPT)
```text
Cozy 16-bit SNES pixel art 2D RPG character sprite sheet on pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO foot rings. Character: Anh Hai, practical young Vietnamese male physics engineer, short spiky dark hair, sky-blue work shirt with rolled sleeves, utility pants, holding brass stopwatch & copper pendulum coil. Row 1: 4-frame idle swinging pocket pendulum gently. Row 2: 4-frame energetic side walk cycle right. Row 3: 2 frames sitting sketching circuit + 2 frames explaining physics wave by hands. Row 4: 2 frames projecting glowing cyan sine-wave holographic + 2 frames fist-pump cheer. Aspect ratio 1:1.
```

### 3.5. `chi-trang-hoa` (Chị Trang — Hóa học THPT)
```text
Cozy 16-bit SNES pixel art 2D RPG character sprite sheet on pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO foot rings. Character: Chi Trang, neat enthusiastic young Vietnamese female chemist, tidy high bun with hairclip, crisp white lab coat over pastel mint blouse, safety goggles on forehead, holding glowing blue glass flask. Row 1: 4-frame idle swirling flask gently. Row 2: 4-frame clear walk cycle right. Row 3: 2 frames sitting recording mol table + 2 frames talking while gesturing balance scale. Row 4: 2 frames mixing harmless sparkling potion glow + 2 frames proud celebratory smile. Aspect ratio 1:1.
```

### 3.6. `anh-nam-sinh` (Anh Nam — Sinh học THPT)
```text
Cozy 16-bit SNES pixel art 2D RPG character sprite sheet on pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO foot rings. Character: Anh Nam, gentle caring young Vietnamese male biology tutor, soft curly black hair, olive-green knit cardigan over cream shirt, holding potted green sprout & magnifying glass. Row 1: 4-frame calm idle breathing. Row 2: 4-frame gentle walk cycle right. Row 3: 2 frames sitting inspecting leaf specimen + 2 frames soft explanatory hand gesture. Row 4: 2 frames projecting glowing green DNA helix icon + 2 frames warm gentle applause cheer. Aspect ratio 1:1.
```

### 3.7. `bac-minh-su` (Bác Minh — Lịch sử THPT)
```text
Cozy 16-bit SNES pixel art 2D RPG character sprite sheet on pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO foot rings. Character: Bac Minh, hearty middle-aged Vietnamese history storyteller, silver-streaked hair, warm khaki safari jacket with chest pockets, holding rolled vintage scroll map. Row 1: 4-frame proud idle stance. Row 2: 4-frame steady walk cycle right. Row 3: 2 frames sitting unrolling timeline scroll + 2 frames animated storytelling arm sweep. Row 4: 2 frames holding glowing amber historical compass + 2 frames hearty triumphant cheer. Aspect ratio 1:1.
```

### 3.8. `co-ha-dia` (Cô Hà — Địa lí THPT)
```text
Cozy 16-bit SNES pixel art 2D RPG character sprite sheet on pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO foot rings. Character: Co Ha, open-minded female Vietnamese geography teacher, braided hair with straw sun-hat slung behind shoulders, coral neck scarf, denim jacket, holding folded world Atlas book. Row 1: 4-frame relaxed idle shift. Row 2: 4-frame traveler walk cycle right. Row 3: 2 frames sitting reading Atlas charts + 2 frames pointing directions warmly while talking. Row 4: 2 frames spinning miniature glowing globe + 2 frames cheerful celebratory wave. Aspect ratio 1:1.
```

### 3.9. `coach-an-dgnl` (Coach An — Chiến lược ĐGNL)
```text
Cozy 16-bit SNES pixel art 2D RPG character sprite sheet on pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO foot rings. Character: Coach An, sharp focused Vietnamese academic speed-coach, sleek dark undercut hair, navy athletic track jacket with gold stripe, digital stopwatch and tactical clipboard. Row 1: 4-frame alert idle stance tapping stopwatch. Row 2: 4-frame brisk athletic walk cycle right. Row 3: 2 frames sitting analyzing rapid notes + 2 frames sharp pointing directive gesture. Row 4: 2 frames projecting neon-gold 30s logic timer + 2 frames victorious clenched-fist cheer. Aspect ratio 1:1.
```

### 3.10. `khoi-chuyen-sinh` (Khôi Chuyển Sinh — Cổng Thế Giới Song Song)
```text
Cozy 16-bit SNES pixel art 2D RPG character sprite sheet on pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO foot rings. Character: Khoi Chuyen Sinh, cool calm Vietnamese young portal keeper wearing slate-teal futuristic trench hoodie with glowing cyan badge, dark boots, holding hovering cyan pixel portal key-cube. Row 1: 4-frame calm idle floating cube beside hand. Row 2: 4-frame confident walk cycle right. Row 3: 2 frames sitting calibrating portal tablet + 2 frames inviting gesture toward portal. Row 4: 2 frames opening glowing cyan portal rift rune + 2 frames cool celebratory salute. Aspect ratio 1:1.
```

### 3.11. `bao-thach-thuc` (Bảo Thách Thức — Trọng tài Đấu trường PvP)
```text
Cozy 16-bit SNES pixel art 2D RPG character sprite sheet on pure solid white #FFFFFF background, 4x4 uniform grid (16 poses), NO grid lines, NO text, NO foot rings. Character: Bao Thach Thuc, energetic Vietnamese academic duel referee wearing crisp black-and-white striped referee vest over crimson hoodie, silver whistle around neck, holding teal duel challenge flag. Row 1: 4-frame ready referee stance. Row 2: 4-frame crisp walk cycle right. Row 3: 2 frames sitting checking match bracket tablet + 2 frames decisive fair-play whistle talk gesture. Row 4: 2 frames waving duel start flag high + 2 frames victorious "KO Fair Play" double-hand cheer. Aspect ratio 1:1.
```

---

## NHÓM 4. ITEM & THẺ BÀI ĐẤU TRƯỜNG / THỬ THÁCH (`16:9`, 4×2 lưới 8 món, nền trắng `#FFFFFF`)

### 4.1. Bộ 8 Item & Thẻ Bài Thử Thách / PvP (`arena-challenge-items-4x2`)
```text
Cozy 16-bit SNES pixel art 2D RPG game icon sheet on pure solid white #FFFFFF background, clean 4x2 uniform grid (8 isolated icons well padded, NO grid lines, NO text, NO boxes around icons).
Top row (4 icons): (1) Golden Mechanical Alarm Clock with wings (Morning Challenge), (2) Glowing Teal Logic Quiz Card (Quick Attack), (3) Cyan Glass Shield Rune (Defense Shield), (4) Double Golden MindCoin Stack.
Bottom row (4 icons): (5) Scarlet & Gold Duel Challenge Ticket, (6) Glowing Emerald Hint Feather Quill, (7) Bronze Challenge Scroll (Mini-Quiz 60%), (8) Crowned Sunrise Coffee Cup (Morning Streak Elixir).
Crisp dark pixel outlines, matching MindClock Study Cafe item style. Aspect ratio 16:9.
```

---

## NHÓM 5. DANH HIỆU & HUY HIỆU RANK (`16:9`, nền trắng `#FFFFFF`)

### 5.1. Bộ 7 Huy hiệu Rank Mùa Đấu Trường (`rank-tiers-4x2`, 7 huy hiệu + 1 khung rỗng / cúp)
```text
Crisp 16-bit SNES pixel art RPG rank tier emblem icon sheet on pure solid white #FFFFFF background, clean 4x2 uniform grid (8 isolated crest medallions, well padded, NO grid lines, NO text labels).
Top row (4 crests ascending power): (1) Novice Wooden Book Crest (Bronze-Wood), (2) Companion Silver Quill Shield, (3) Explorer Teal Compass Crest, (4) Elite Gold Parchment Crest.
Bottom row (4 crests highest prestige): (5) Resilient Emerald Diamond Crest, (6) Wise Sapphire & Platinum Crown Shield, (7) Dawn Sunrise Sunburst Sovereign Crest (Glowing gold & cyan), (8) Grand Seasonal Champion Laurel Trophy.
Clean dark pixel outline, jewel-like glossy pixel shading. Aspect ratio 16:9.
```

### 5.2. Bộ 8 Huy hiệu Danh Hiệu Thành Tựu Hồ Sơ (`profile-achievement-badges-4x2`)
```text
Crisp 16-bit SNES pixel art achievement medal icon sheet on pure solid white #FFFFFF background, clean 4x2 uniform grid (8 isolated circular/shield pixel badges, NO grid lines, NO text labels).
Top row (4 badges): (1) Bright Orange Streak Flame Badge, (2) Golden Sunrise Bell Badge, (3) Dark Roast Espresso Lightning Cup Badge, (4) Teal Guardian Boss-Breaker Shield Badge.
Bottom row (4 badges): (5) Crossed Swords & Gold Book PvP Trophy Badge, (6) Golden Timetable Architect Crown Badge, (7) Twin Star & Milk-Tea Co-op Friendship Badge, (8) Glowing Neon Lo-fi Vinyl Jukebox Disc Badge.
Crisp dark pixel outline, vibrant warm pixel colors. Aspect ratio 16:9.
```

---

## NHÓM 6. HIỆU ỨNG FX (`16:9`, 4×2 = 8 khung, nền đen `#000000`)

### 6.1. FX Quán Cafe, Cảm Xúc & Gánh Đồng Đội (`fx-cafe-emotions-4x2`)
```text
Cozy 16-bit SNES pixel art 2D game VFX sprite sheet on pure solid black #000000 background, clean 4x2 uniform grid (8 isolated glowing frames, well padded, NO grid lines, NO text).
Top row (4 frames): (1) Soft warm rising coffee steam curls, (2) glowing pastel teal & pink floating music notes, (3) cute chibi sparkle heart cheer burst, (4) playful chibi comic sweatdrop & dizzy spiral puff (for friendly nagging).
Bottom row (4 frames): (5-8) 4-frame expanding golden-amber "Heroic Rescue" protective dome shield & milk-tea sparkle explosion sequence.
Aspect ratio 16:9.
```

### 6.2. FX Đấu Trường Boss & Chiêu Thức Kiến Thức (`fx-combat-combo-4x2`)
```text
16-bit SNES pixel art RPG battle VFX sprite sheet on pure solid black #000000 background, clean 4x2 uniform grid (8 isolated crisp frames, NO grid lines, NO text).
Top row (4 frames): Cyan-teal crescent knowledge slash animation (spark gather -> wide glowing arc slash -> star impact flash -> dispersing prism shards).
Bottom row (4 frames): Golden-amber Boss counter & shield-shatter shockwave sequence (charging rune circle -> shockwave burst -> crack flash -> embers).
Aspect ratio 16:9.
```
