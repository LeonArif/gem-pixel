# Game Design Document (GDD) — Project 2D Turn-Based Gacha RPG

> **Status:** **Pass 5A Pixel UI Overhaul COMPLETE di Studio** (27 Aset 16-bit Pixel UI 9-Slice + Ikon di `Shared.UITheme`, Combat HUD & 5 Modal terrombak, Exclusive Modal Manager + Responsif Mobile) — Next: **Pass 5B (Audio SFX Audacity) & Pass 5C (Map Baru + Pre-Launch Switches)**\
> **Target Platform:** Roblox (Dioptimalkan untuk Mobile & PC)\
> **Alat Produksi:** Antigravity (Luau Code), Google Flow / Nano Banana 3 (HD Pixel, Chibi Pixel Sprite, & 2D Pixel Art Background/Map), Audacity (SFX & Audio Layering).

---

## 0. Visi Inti & Strategi Pasar (Anti-Slop)

* **Konsep Utama:** Game **2D Turn-Based Gacha RPG** dengan sistem **Auto-Battle & Auto-Retry** untuk *grinding* santai, dipadukan dengan ekonomi **Reroll Gear ala Riven Mod (Warframe)** serta perdagangan antar pemain (*Global Listing* & *Direct Trade*).
* **Strategi Kualitas (Vertical Slice):** Tidak mengejar kuantitas aset murahan, melainkan memoles **1 fitur dan 1 karakter demi 1 karakter** sampai kualitasnya terasa seperti game indie berbayar.
* **Strategi Pemasaran (0 Modal / Organik TikTok):** Mengandalkan visual **100% 2D Layered Pixel Art** (karakter + panggung map pixel art senada) yang kontras dari game Roblox biasa, *Ultimate* sinematik dengan *cut-in* HD Pixel + *sound design* tajam, serta konten komunitas seputar perburuan *God Roll* di *Marketplace*.

---

## 1. Tema Dunia, Art Direction & Format Presentasi

* **Tema Dunia:** **Urban Occult / Modern Anomaly** (nuansa *Persona*, *Limbus Company*, *Jujutsu Kaisen*). Kota modern malam hari yang disusupi anomali mistis—memungkinkan karakter menggunakan senjata unik dan kontras (katana bersegel, payung transparan, tongkat bisbol membara, arloji saku, gunting pangkas taman).
* **Gaya Visual (100% Pixel Art — Dual-Scale ala *Octopath Traveler*):**
  1. **Versi Chibi Pixel Art / "Pixel Bocil" (In-Game Combat & Stage):** Karakter di panggung pertarungan 2D menggunakan **Chibi Pixel Art** (proporsi \~2 kepala khas *Octopath Traveler* / JRPG 16-bit, tajam tanpa blur, *nearest-neighbor*, menghadap kanan).
  2. **Versi HD Pixel Art (UI, Hero Profile, Gacha Splash, & Ultimate Cut-in):** Pixel art proporsi tinggi (\~6 kepala) dan detail ditampilkan saat melihat detail hero, layar hasil Gacha, dan momen *cut-in* sinematik *Ultimate*.
* **Pipeline Konsistensi Aset (Google Flow — Nano Banana 3):**
  * **Tahap 1 (HD Pixel):** Menggunakan karakter referensi awal di `../sprite model/` (`kagehd.png`, `sorahd.png`, `aureliahd.jpg`, dll.) sebagai *style reference* di Google Flow.
  * **Tahap 2 (Chibi Pixel):** Menggunakan HD Pixel karakter baru (kunci desain) + Chibi Pixel referensi (`../sprite model/kagechibi.png`) sebagai kunci proporsi & grid pixel.
* **Format Presentasi:** **Pure Click 2D Layered Pixel Art** (100% kontrol klik UI tanpa *movement* avatar Roblox; avatar standar Roblox disembunyikan).
  * **Sidebar Kiri (Ala *Anime Pixel Legend*):** Sisi kiri layar dikhususkan untuk tombol navigasi menu utama (`Units`, `Relics/Bag`, `Gacha`, `Market`, `Stages`) agar pemain bisa membuka menu sambil AFK Auto-Battle tetap berjalan. *Turn Order* diletakkan di strip horizontal tengah-atas di bawah banner stage.
  * **Hub Utama ("Markas Tengah Malam"):** Latar 2D Pixel Art suasana markas tengah malam; perpindahan menu (Gacha, Reforge, Market, Battle) menggunakan transisi UI/kamera 2D yang mulus.
  * **Panggung Combat:** Sprite Chibi Pixel Art berdiri di atas **Background Map 2D Pixel Art** (peron kereta bawah tanah, gang neon basah, atap gedung hujan) yang di-generate dengan gaya pixel senada (`ResamplerMode.Pixelated`), dilengkapi efek *camera shake*, *Ultimate zoom-in*, bayangan pijakan, dan VFX 2D.
* **Terminologi Dunia:**
  * **Relic / Cursed Keepsake:** 4 slot perlengkapan karakter.
  * **Hex / Curse:** Stat negatif merah pada Relic yang mendongkrak stat positif.
  * **Ink / Ether:** Mata uang hasil *grinding* untuk melakukan *Reroll* substat Relic.
  * **Midnight Pawnshop:** Nama fitur *Marketplace* (Global Listing & Direct Trade).

---

## 2. Arsitektur Combat & Elemen

* **Formasi Tim:** **3 Karakter** vs Musuh/Boss.
* **Kontrol Pertarungan:** Mendukung penuh **Manual Play**, **Auto-Battle**, dan **Auto-Retry** (otomatis mengulang *stage* setelah selesai/kalah untuk AFK *grinding*), disertai pengaturan kecepatan battle (`1x` / `2x`).
* **Sistem Elemen (5 Elemen — Gunting Batu Kertas):**
  * **Segitiga Utama:** **Pyro (Merah)** $>$ **Bio (Hijau)** $>$ **Hydro (Biru)** $>$ **Pyro**.
  * **Pasangan Saling Mengalahkan:** **Astral (Emas)** $\leftrightarrow$ **Umbra (Ungu)** (saling memberi *damage* bonus, netral terhadap 3 elemen utama).
  * **Pengali:** Unggul `+30% Damage` | Lemah `-25% Damage` | Netral `100%`.
* **Struktur Kit Karakter (2 Aktif + 1 Pasif):**
  * **Basic Attack:** Serangan cepat untuk *damage* dasar, memicu efek kecil, dan mengisi *Ultimate Gauge*.
  * **Ultimate:** Momen sinematik utama (kamera *zoom*, *cut-in* HD Pixel Art, VFX berat, *hitstop*, dan *SFX* berlapis).
  * **Passive Trait:** Efek otomatis yang menciptakan identitas karakter, sinergi tim, dan variasi kebutuhan *build* Gear.
* **Daftar Stat Karakter & Gear:**
  * `HP` (Flat & `%`), `ATK` (Flat & `%`), `DEF` (Flat & `%`), `SPD` (penentu urutan & kecepatan *Turn Gauge*), `Crit Rate%`, `Crit DMG%`, `Energy Regen%`, `Elemental DMG%`, `Healing Bonus%`, `Effect Hit%`, `Effect Res%`.
* **Rumus Matematis Inti:**
  * **Total Stat:** $\text{Total Stat} = (\text{Base Stat} \times (1 + \text{Stat\%})) + \text{Flat Stat}$
  * **Reduksi DEF:** $\text{DEF Multiplier} = \frac{300}{300 + \text{Enemy DEF}}$
  * **Final Damage:** $\text{Final Damage} = \text{Scaling Stat} \times \text{Skill\%} \times \text{Elem Mod} \times \text{Crit Mod} \times \text{DEF Multiplier}$

---

## 3. Pilar 1: Sistem 4 Slot Relic & Mekanik Reroll (Ala Riven Warframe)

Karena jumlah karakter terbatas (\~15+) dan tidak ada varian *secret* karakter, **Relic adalah mesin utama *endgame* dan ekonomi game**.

### A. Pembagian 4 Slot & Main Stat (Permanen saat Drop)

1. **Slot 1 — Talisman / Charm:** Main Stat tetap `Flat ATK`.
2. **Slot 2 — Vessel / Garment:** Main Stat tetap `Flat HP`.
3. **Slot 3 — Artifact / Tape:** Main Stat acak (`ATK%`, `HP%`, `DEF%`, `Elemental DMG%`, `Healing Bonus%`).
4. **Slot 4 — Anomaly / Core:** Main Stat acak (`Crit Rate%`, `Crit DMG%`, `SPD`, `Energy Regen%`, `Effect Hit%`, `ATK%`, `HP%`, `DEF%`).

### B. Sistem Set Bonus (2-Piece & 4-Piece)

Pemain dapat menggabungkan `4-Piece` atau `2-Piece + 2-Piece`. Pool set awal:

* **Berserker:** 2pc `+12% ATK` | 4pc `+25% Crit DMG`
* **Tempo:** 2pc `+8% SPD` | 4pc `+20% Energy Regen`
* **Bulwark:** 2pc `+15% DEF` | 4pc `+15% HP & -10% Damage Taken`
* **Precision:** 2pc `+10% Crit Rate` | 4pc `+10% Ultimate Gauge saat Crit`

### C. Tingkatan Rarity & Upgrade Level Relic

* **Rare (Biru) & Epic (Ungu):** Stat tetap, tidak bisa di-reroll, tidak bisa masuk Marketplace. Berfungsi untuk progres awal dan bahan lebur (*Salvage*) menjadi Gold & serpihan *Ink/Ether*.
* **Legendary (Emas):** Satu-satunya tier yang dapat di-reroll dan diperjualbelikan.
* **Leveling Relic (Lv. 1 – Lv. 15):** Menggunakan `Gold`. **Hanya menaikkan angka Main Stat**, tidak mengacak substat.

### D. Mekanik Reroll Substat (DNA Riven Warframe)

* **Tanpa Lock Stat:** Pemain tidak bisa mengunci substat tertentu agar *God Roll* sejati tetap super langka dan harga pasar terjaga jangka panjang.
* **Keep Old vs Take New:** Setiap kali *reroll* memakai `Ink/Ether`, layar menampilkan perbandingan stat lama vs baru; pemain bebas memilih mana yang dipertahankan.
* **4 Pola Substat Dinamis & Kutukan (*Hex/Curse*):**
  1. **2 Positif** (2 baris) — Kekuatan per baris tinggi (\~125%).
  2. **2 Positif + 1 Negatif/Curse** (3 baris) — Kekuatan per baris ekstrem (\~155%, cocok untuk spesialis).
  3. **3 Positif** (3 baris) — Kekuatan per baris standar (100%).
  4. **3 Positif + 1 Negatif/Curse** (4 baris) — Kekuatan per baris tinggi (\~125%, potensi total stat tertinggi / *True God Roll*).
* **Grade per Baris:** Setiap baris substat mendapat indikator visual grade (`C`, `B`, `A`, `S`, `S+`) berdasarkan *roll* angkanya.
* **Biaya Reroll Bertingkat (*Roll Counter*):** Biaya `Ink/Ether` naik bertahap dari Roll #1 hingga mentok (*cap*) di Roll ke-10 (misal `100` → `500 Ink/Ether`). Menciptakan nilai pasar tersendiri untuk Relic **Unrolled (0 Rolls)**.

---

## 4. Pilar 2: Loop Grinding, Auto-Play & 5 Mode Permainan

* **Kebijakan AFK:** Game mengizinkan **100% Infinite AFK** (tanpa sistem stamina/energi) untuk farming **EXP, Gold, Relic, dan Currency Reroll**. Keseimbangan dijaga lewat kurva tingkat kesulitan (**Easy, Medium, Hard, Nightmare**).
* **Quality of Life:** Fitur **Auto-Battle**, **Auto-Retry**, kecepatan `2x`, dan filter **Auto-Salvage** (otomatis melebur drop *Rare/Epic* menjadi Gold/Ink).

### Struktur 5 Mode Permainan

1. **Story Mode:** Berbasis Map (tiap Map terdiri dari **5 Stage** dan diakhiri **Boss**). Sumber utama *First-Clear Gems*.
2. **Resource Dungeons (4 Tingkat Kesulitan: *Easy, Medium, Hard, Nightmare*):**
   * **EXP Dungeon:** *Grinding* `EXP Book` (bebas AFK).
   * **Gold Dungeon:** *Grinding* `Gold` (bebas AFK).
   * **Reforge Dungeon:** *Grinding* `Ink/Ether` (bebas AFK).
   * **Gem Dungeon:** *Grinding* `Gems` dengan **batas penyelesaian harian per tingkat kesulitan**.
3. **Relic Domains (4 Tingkat Kesulitan: *Easy – Nightmare*):** Mode khusus berburu Relic *Legendary* sesuai Set.
4. **Infinity Tower:** Panjat lantai tanpa batas untuk *milestone reward* & *flexing*.
5. **Weekly World Boss:** Boss raksasa reset mingguan dengan rotasi elemen; adu **total damage tertinggi** di *Leaderboard*.

---

## 5. Pilar 3: Sistem Gacha, Rarity & Progres Karakter

* **Komposisi Roster Awal:** 21 karakter anime-inspired tanpa 3★ (**8 karakter 5★** & **13 karakter 4★**). Distribusi elemen merata (`4 Pyro`, `4 Hydro`, `4 Bio`, `4 Astral`, `5 Umbra`) agar setiap Dungeon/Boss memiliki opsi tim lengkap.
* **Sistem Pull (Pure Character Pull):** Setiap *pull* langsung menghasilkan karakter **4★** atau **5★**.
* **Banner & Pity:** *Standard Banner* & *Rate-Up Banner* (50/50), jaminan 4★ tiap 10-pull, *Soft/Hard Pity* 5★ (misal *Hard Pity* di 75/80).
* **Sistem Duplikat (*Resonance*):** Hingga C5 memberi bonus stat/pasif (kit utama utuh sejak C0). Duplikat berlebih (>C5) otomatis menjadi **Token/Shard** untuk ditukar `Ink/Ether` atau tiket gacha.
* **Progres Karakter:**
  * **Character Level:** `EXP Book` + `Gold`.
  * **Skill & Stat Upgrade (*Potential Nodes*):** Menggunakan **Gold saja**.

---

## 6. Pilar 4: Marketplace (*Midnight Pawnshop*), Mata Uang & Anti-Inflasi

* **Mata Uang Perdagangan:** **Gems**.
* **Dua Jalur Perdagangan:**
  1. **Global Listing Board (Lintas Server / Offline):** Harga pas dalam Gems, dilengkapi filter lengkap (Slot, Set, Main Stat, Unrolled/Rolled, Substat/Curse), dan **Market Tax (5%–10% Gems)** per transaksi sukses.
  2. **Direct Player-to-Player Trade (Sesama Server):** Barter langsung **Relic ↔ Relic** atau **Relic ↔ Gems**.
* **Keamanan Ekonomi:** **Unique Item UUID**, **Atomic Transaction & Session Locking (`ProfileStore`)**, serta syarat akses minimal (**Story Map 1** / **Account Lv. 10**).

---

## 7. Roster Karakter Anime Pixel (21 Karakter — Kit & Balance Final Draft)

> **Catatan Penting (Anti-DMCA Roblox):** Di dalam game Roblox nanti, seluruh karakter wajib memakai **Codename aman hak cipta** (seperti *Anime Pixel Legends* / *Anime Vanguards*), sementara nama referensi anime di bawah digunakan khusus untuk catatan internal Obsidian. Hindari juga nama jurus berhak cipta langsung di UI game (misal *Jajanken*, *Getsuga*, *Hollow Purple*) — gunakan nama skill generik bernuansa urban/anime di bawah.

### A. Audit Keseimbangan Roster (21 Karakter)
* **Rarity:** **8× 5★** (38%) & **13× 4★** (62%). Setiap elemen memiliki minimal **1× 5★** dan **2–3× 4★**.
* **Distribusi Elemen:** `Pyro (4)` | `Hydro (4)` | `Bio (4)` | `Astral (4)` | `Umbra (5)`.
* **Distribusi Role:** `11 Main DPS / Bruiser / Nuker` | `4 Sustain (Healer / Tank / Utility)` | `3 Buffer / Turn Control` | `3 Debuffer / DoT`.
* **Cakupan Stat Relic (Anti-Stat Sampah):**
  * `ATK% / Crit` → Gojo, Gilgamesh, Sung Jinwoo, Sukuna, Ichigo, Megumin, Sasuke, Mikasa, Gon, Guts, Archer.
  * `HP% / Healing Bonus` → Eren (HP-scaling Bruiser), Rimuru (HP-scaling Healer/Sub-DPS), Ai Hoshino (HP Healer).
  * `DEF% / Effect Res` → Darkness (DEF-scaling Taunt Tank).
  * `Effect Hit%` → Satella (Curse DoT), Makima (Stun/Control/Detonate), Sukuna (Burn/Bleed), Killua (Stun).
  * `SPD / Energy Regen%` → Ado, Griffith, Subaru, Killua, Ai Hoshino.

### B. Tabel Master 21 Karakter

| \# | Referensi Anime | Codename Roblox (Aman DMCA) | Elemen | Rarity | Role | Scaling Utama | Sprite |
| :---: | :--- | :--- | :---: | :---: | :--- | :---: | :---: |
| 01 | **Sung Jinwoo** | *Shadow Monarch* | **Umbra** | **5★** | Snowball Hypercarry (ST/AoE) | ATK / Crit | ✅ Live Studio |
| 02 | **Satoru Gojo** | *Limitless Sorcerer* | **Astral** | **5★** | AoE Hypercarry / Barrier | ATK / Crit | ✅ Live Studio |
| 03 | **Ryomen Sukuna** | *Shrine Sovereign* | **Pyro** | **5★** | AoE DPS / Burn-Bleed | ATK / Eff. Hit | ✅ Live Studio |
| 04 | **Rimuru Tempest** | *Slime Sovereign* | **Hydro** | **5★** | Sustain / Cleanse / Sub-DPS | HP / ATK | ✅ Live Studio |
| 05 | **Gilgamesh** | *Golden King* | **Astral** | **5★** | Multi-Hit Crit AoE Nuker | ATK / Crit DMG | ✅ Live Studio |
| 06 | **Ichigo Kurosaki** | *Hollow Reaper* | **Umbra** | **5★** | Crit Striker / Counter | ATK / SPD | ✅ Live Studio |
| 07 | **Eren Yeager** | *Colossus Scout* | **Bio** | **5★** | HP-Scaling Bruiser / Drain | Max HP / Crit | ✅ Live Studio |
| 08 | **Satella** | *Envy Witch* | **Umbra** | **5★** | AoE DoT Curse / Debuffer | ATK / Eff. Hit | ✅ Live Studio |
| 09 | **Guts** | *Black Swordsman* | **Pyro** | **4★** | Berserk Bruiser (Low-HP Scale) | ATK / HP | ✅ Live Studio |
| 10 | **Archer (EMIYA)** | *Crimson Bowman* | **Pyro** | **4★** | Sub-DPS / DEF Shred / Follow-Up | ATK / Crit | ✅ Live Studio |
| 11 | **Megumin** | *Crimson Explosion* | **Pyro** | **4★** | Extreme AoE Glass-Cannon Nuker | ATK / Crit DMG | ✅ Live Studio |
| 12 | **Sasuke Uchiha** | *Thunder Avenger* | **Hydro** | **4★** | ST Assassin / DEF Ignore | ATK / Crit | ✅ Live Studio |
| 13 | **Killua Zoldyck** | *Volt Assassin* | **Hydro** | **4★** | Speedster / Stun / Turn Advance | SPD / Eff. Hit | ✅ Live Studio |
| 14 | **Ado (Chando)** | *Midnight Vocalist* | **Hydro** | **4★** | Support / Energy & ATK Buffer | SPD / Energy | ✅ Live Studio |
| 15 | **Mikasa Ackerman** | *Crimson Scarf* | **Bio** | **4★** | ST Execute Assassin | ATK / Crit | ✅ Live Studio |
| 16 | **Gon Freecss** | *Stone-Fist Hunter* | **Bio** | **4★** | Stacking ST Nuker | ATK / Crit | ✅ Live Studio |
| 17 | **Darkness** | *Iron Crusader* | **Bio** | **4★** | DEF-Scaling Taunt Tank | DEF / Eff. Res | ✅ Live Studio |
| 18 | **Griffith** | *White Hawk* | **Astral** | **4★** | Tactician / Turn Advance & Crit | SPD / Energy | ✅ Live Studio |
| 19 | **Ai Hoshino** | *Star Idol* | **Astral** | **4★** | Pure Healer / Crit DMG Buffer | HP / Heal Bonus | ✅ Live Studio |
| 20 | **Makima** | *Control Fiend* | **Umbra** | **4★** | Debuffer / Stun / DoT Detonator | ATK / Eff. Hit | ✅ Live Studio |
| 21 | **Subaru Natsuki** | *Time Returner* | **Umbra** | **4★** | Utility Support / Cleanse / Clutch | HP / SPD | ✅ Live Studio |

### C. Desain Kit Detail (2 Aktif + 1 Pasif) — Siap Masuk `CharacterData`

*(Semua angka multiplier adalah baseline Lv.1 / C0 yang kompatibel langsung dengan mekanik `CombatService`: DoT, Detonate, Heal, Cleanse, Shield, Taunt, Stun, Turn Advance, Execute, Counter, Buff/Debuff.)*

#### 🔥 PYRO (4 Karakter)
1. **#03 Ryomen Sukuna — *Shrine Sovereign* (5★ | AoE Burn/Bleed DPS)** — *Set: Berserker / Precision*
   * **Basic (`Cleave Slash`):** `105% ATK` ke 1 musuh + `65%` peluang pasang **Bleed** (`25% ATK` DoT, 2 giliran).
   * **Ultimate (`Malevolent Furnace`):** `175% ATK` AoE ke semua musuh + pasang **Burn** (`35% ATK` DoT, 2 giliran) & **Bleed** (2 giliran). Jika target sudah terkena Burn/Bleed, +`25%` damage.
   * **Passive (`King's Domain`):** Setiap kali musuh terkena damage DoT (Burn/Bleed), *Shrine Sovereign* memulihkan `+5%` Ultimate Gauge dan menumpuk `+6% ATK` (maks 5 stack, permanen di wave).
2. **#09 Guts — *Black Swordsman* (4★ | Berserk Bruiser)** — *Set: Berserker / Bulwark*
   * **Basic (`Dragonslayer Swing`):** `115% ATK` ke 1 musuh; mengorbankan `8%` HP saat ini untuk bonus `+20%` damage.
   * **Ultimate (`Berserk Cleave`):** `240% ATK` ke 1 musuh (+`80%` splash ke musuh lain). Mengabaikan `25% DEF` jika HP sendiri `< 50%`.
   * **Passive (`Iron Will`):** Setiap `1%` HP yang hilang memberi `+0.7% ATK` dan `+0.4% Crit Rate`. Sekali per battle, saat HP turun di bawah `30%`, mendapat **Shield** `25% Max HP` (2 giliran).
3. **#10 Archer (EMIYA) — *Crimson Bowman* (4★ | Sub-DPS / DEF Shred / Follow-Up)** — *Set: Precision / Tempo*
   * **Basic (`Twin-Blade Volley`):** `100% ATK` ke 1 musuh + `70%` peluang pasang **DEF Down (-20%)** selama 2 giliran.
   * **Ultimate (`Blade Horizon`):** `160% ATK` AoE ke semua musuh + memperpanjang durasi debuff **DEF Down** +1 giliran.
   * **Passive (`Projection Follow-Up`):** Saat sekutu lain melancarkan Critical Hit, *Crimson Bowman* menembak panah *Follow-Up* (`60% ATK`, 1× per giliran sendiri) ke target yang sama.
4. **#11 Megumin — *Crimson Explosion* (4★ | Extreme AoE Glass-Cannon Nuker)** — *Set: Berserker / Tempo*
   * **Basic (`Staff Spark`):** `85% ATK` ke 1 musuh + `+15%` bonus Ultimate Gauge (fokus isi Ult cepat).
   * **Ultimate (`Grand Explosion`):** `310% ATK` AoE masif ke semua musuh (multiplier AoE tertinggi di game!). **Trade-off:** Setelah Ult, terkena status **Exhausted** (SPD `-40%` & ATK `-30%` selama 2 giliran, tidak bisa di-cleanse).
   * **Passive (`One-Shot Devotion`):** `+35% Crit DMG` khusus pada Ultimate. Jika Ultimate menghabisi minimal 1 musuh, durasi **Exhausted** berkurang 1 giliran.

#### 💧 HYDRO (4 Karakter)
5. **#04 Rimuru Tempest — *Slime Sovereign* (5★ | All-Rounder Sustain / Cleanse / Sub-DPS)** — *Set: Tempo / Bulwark*
   * **Basic (`Water Blade`):** `95% ATK` ke 1 musuh + menyembuhkan sekutu dengan HP terendah sebesar `8% Max HP` *Slime Sovereign*.
   * **Ultimate (`Predator Tempest`):** `145% ATK` AoE ke semua musuh, **Cleanse 2 debuff** dari seluruh tim, dan **Heal seluruh tim** sebesar `22% Max HP` + **ATK Up (+20%)** 2 giliran.
   * **Passive (`Adaptive Barrier`):** Di awal tiap wave, seluruh tim mendapat **Shield** `12% Max HP`. Setiap kali *Cleanse* berhasil menghapus debuff, tim mendapat `+10%` Ultimate Gauge.
6. **#12 Sasuke Uchiha — *Thunder Avenger* (4★ | Single-Target DEF-Ignore Assassin)** — *Set: Precision / Berserker*
   * **Basic (`Lightning Thrust`):** `110% ATK` ke 1 musuh; `+15% Crit Rate` jika target tidak punya buff.
   * **Ultimate (`Chidori Pierce`):** `275% ATK` ke 1 musuh, **mengabaikan 40% DEF**, dan menghapus 1 buff dari target.
   * **Passive (`Avenger's Eye`):** Saat menyerang musuh dengan HP `> 70%`, *Thunder Avenger* mendapat `+25% Crit DMG` dan `+15% Turn Gauge`.
7. **#13 Killua Zoldyck — *Volt Assassin* (4★ | Speedster / Stun Sub-DPS)** — *Set: Tempo / Precision*
   * **Basic (`Spark Claw`):** `95% ATK` ke 1 musuh + `40%` peluang **Stun** (1 giliran) jika SPD sendiri lebih tinggi dari target.
   * **Ultimate (`Volt Surge`):** `210% ATK` ke 1 musuh, `80%` peluang **Stun** (1 giliran), dan mendorong mundur *Turn Gauge* target `-25%`.
   * **Passive (`Lightning Reflex`):** Base SPD tertinggi di roster. Setiap `10 SPD` di atas 100 memberi `+3% ATK` (maks +30%) dan `+2% Effect Hit`.
8. **#14 Ado (Chando) — *Midnight Vocalist* (4★ | Energy & ATK Support)** — *Set: Tempo / Bulwark*
   * **Basic (`Blue-Rose Note`):** `90% ATK` ke 1 musuh + mengisi `+10%` Ultimate Gauge ke sekutu dengan ATK tertinggi.
   * **Ultimate (`Midnight Encore`):** Tidak menyerang; mengisi **`+35%` Ultimate Gauge** ke seluruh tim + memberi **ATK Up (+28%)** dan **SPD Up (+15%)** selama 2 giliran.
   * **Passive (`Resonant Chorus`):** Selama *Midnight Vocalist* hidup, seluruh tim mendapat pasif `+12% Energy Regen`.

#### 🌿 BIO (4 Karakter)
9. **#07 Eren Yeager — *Colossus Scout* (5★ | HP-Scaling Bruiser / Self-Sustain)** — *Set: Bulwark / Berserker*
   * **Basic (`Titan Strike`):** `14% Max HP` sebagai damage ke 1 musuh + memulihkan `6% Max HP` sendiri.
   * **Ultimate (`Colossus Rampage`):** Mengorbankan `15%` HP saat ini, menghantam semua musuh sebesar `28% Max HP` (+`10% Max HP` ekstra ke target utama) + masuk mode **Frenzy** (`+20% SPD`, `+20% Crit Rate`, 2 giliran).
   * **Passive (`Regenerative Titan`):** Di akhir setiap giliran sendiri, memulihkan `10%` dari HP yang hilang. Saat menerima damage, mengisi `+6%` Ultimate Gauge.
10. **#15 Mikasa Ackerman — *Crimson Scarf* (4★ | Single-Target Execute Assassin)** — *Set: Precision / Berserker*
    * **Basic (`Twin-Blade Slash`):** `105% ATK` ke 1 musuh; damage meningkat `+30%` jika HP target `< 50%`.
    * **Ultimate (`Severing Blitz`):** `255% ATK` ke 1 musuh. Jika HP target `< 35%`, damage menjadi **Execute** (+`45%` bonus damage).
    * **Passive (`Relentless Pursuit`):** Setiap kali *Crimson Scarf* membunuh musuh, langsung mendapat **`+60%` Turn Advance** dan **ATK Up (+20%)** selama 2 giliran.
11. **#16 Gon Freecss — *Stone-Fist Hunter* (4★ | Stacking Single-Target Nuker)** — *Set: Berserker / Precision*
    * **Basic (`Focus Punch`):** `100% ATK` ke 1 musuh + mendapat **1 stack Focus** (maks 3 stack; tiap stack `+12% ATK`).
    * **Ultimate (`Rock Impact`):** Mengonsumsi semua stack **Focus** untuk menghantam 1 musuh sebesar `220% ATK` + **`+55% ATK` per stack Focus** (total hingga `385% ATK` di 3 stack!).
    * **Passive (`Unwavering Resolve`):** Saat melancarkan Critical Hit dengan Basic Attack, mendapat `+1` stack **Focus** tambahan.
12. **#17 Darkness — *Iron Crusader* (4★ | DEF-Scaling Taunt Tank)** — *Set: Bulwark*
    * **Basic (`Heavy Bash`):** `110% DEF` ke 1 musuh + `60%` peluang pasang **ATK Down (-15%)** 2 giliran.
    * **Ultimate (`Unyielding Bastion`):** Mengaktifkan **Taunt** (2 giliran), **DEF Up (+40%)** (2 giliran), dan **Shield seluruh tim** sebesar `160% DEF` *Iron Crusader*.
    * **Passive (`Pleasure in Pain`):** Setiap kali menerima serangan, *Iron Crusader* memulihkan `4% Max HP` dan menaikkan `DEF` tim sebesar `+4%` (maks 5 stack per wave).

#### ✨ ASTRAL (4 Karakter)
13. **#02 Satoru Gojo — *Limitless Sorcerer* (5★ | AoE Hypercarry / Barrier)** — *Set: Berserker / Precision*
    * **Basic (`Repulse Snap`):** `110% ATK` ke 1 musuh + mendorong mundur *Turn Gauge* target `-10%`.
    * **Ultimate (`Void Singularity`):** `225% ATK` AoE ke semua musuh, **mengabaikan 25% DEF**, dan memberi debuff **DEF Down (-15%)** 2 giliran.
    * **Passive (`Infinity Veil`):** Memulai battle dengan **2 lapis Infinity** (mengurangi damage serangan masuk sebesar `-50%` per lapis). Mendapat `+1` lapis setiap kali menggunakan Ultimate (maks 2 lapis), serta pasif `+15% Crit Rate`.
14. **#05 Gilgamesh — *Golden King* (5★ | Multi-Hit Crit AoE Hypercarry)** — *Set: Precision / Berserker*
    * **Basic (`Vault Barrage`):** `3 hit × 38% ATK` (`114%` total) ke 1 musuh; tiap hit dapat Crit terpisah.
    * **Ultimate (`Sovereign Rupture`):** `195% ATK` AoE ke semua musuh; untuk setiap Critical Hit yang terjadi, menghasilkan **`+1` bonus hit `35% ATK`** ke target acak (maks 3 bonus hit).
    * **Passive (`Treasury of Babylon`):** Setiap Critical Hit yang dilakukan *Golden King* menumpuk `+8% Crit DMG` (maks 6 stack = `+48% Crit DMG` per battle).
15. **#18 Griffith — *White Hawk* (4★ | Tactician / Turn Advance & Crit Buffer)** — *Set: Tempo / Bulwark*
    * **Basic (`Saber Feint`):** `100% ATK` ke 1 musuh + `+10%` Turn Advance untuk diri sendiri.
    * **Ultimate (`Hawk's Command`):** Memilih sekutu dengan ATK tertinggi (atau target manual), langsung memberi **`+100%` Turn Advance** (giliran instan!) + **Crit Rate Up (+25%)** & **ATK Up (+20%)** selama 2 giliran.
    * **Passive (`Charisma of the Falcon`):** Seluruh tim mendapat pasif `+8% Crit Rate` di awal pertarungan.
16. **#19 Ai Hoshino — *Star Idol* (4★ | Pure Healer / Crit DMG Buffer)** — *Set: Tempo / Bulwark*
    * **Basic (`Starlight Wink`):** `85% ATK` ke 1 musuh + menyembuhkan sekutu HP terendah sebesar `10% Max HP` *Star Idol*.
    * **Ultimate (`Center Stage`):** **Heal seluruh tim** sebesar `28% Max HP` + **Cleanse 1 debuff** + memberi **Crit DMG Up (+30%)** selama 2 giliran.
    * **Passive (`Idol's Smile`):** Saat menyembuhkan sekutu yang HP-nya `< 50%`, jumlah heal meningkat `+25%` dan target mendapat `+12%` Ultimate Gauge.

#### 🌑 UMBRA (5 Karakter)
17. **#01 Sung Jinwoo — *Shadow Monarch* (5★ | Snowball Hypercarry)** — *Set: Berserker / Precision*
    * **Basic (`Dagger Flurry`):** `2 hit × 58% ATK` (`116%` total) ke 1 musuh; jika Crit, mendapat `+8%` Ultimate Gauge.
    * **Ultimate (`Arise: Shadow Surge`):** `245% ATK` ke 1 musuh + `110% ATK` splash ke semua musuh lain. Mendapat **+1 stack Shadow Army** (maks 5 stack).
    * **Passive (`Monarch's Harvest`):** Setiap kali musuh mati (oleh siapa saja), *Shadow Monarch* otomatis mendapat **+1 stack Shadow Army** (tiap stack: `+10% ATK` & `+5% SPD`, permanen sampai battle selesai).
18. **#06 Ichigo Kurosaki — *Hollow Reaper* (5★ | Crit Striker / Counter)** — *Set: Precision / Berserker*
    * **Basic (`Crescent Fang`):** `115% ATK` ke 1 musuh + `+12%` Turn Advance jika Crit.
    * **Ultimate (`Eclipse Fang`):** `260% ATK` ke 1 musuh + masuk status **Hollow Stance** (2 giliran: `+20% Crit Rate` dan otomatis **Counter `95% ATK`** setiap kali diserang).
    * **Passive (`Reaper's Instinct`):** Damage Counter dihitung sebagai serangan Crit jika HP musuh `> 50%`.
19. **#08 Satella — *Envy Witch* (5★ | AoE Curse DoT & Debuffer)** — *Set: Tempo / Precision*
    * **Basic (`Shadow Hand`):** `95% ATK` ke 1 musuh + `75%` peluang pasang **Curse** (`30% ATK` DoT, 2 giliran).
    * **Ultimate (`Miasma of Envy`):** `150% ATK` AoE ke semua musuh + `100%` pasang **2 lapis Curse** (2 giliran) + **ATK Down (-20%)** & **SPD Down (-15%)** selama 2 giliran.
    * **Passive (`Unseen Embrace`):** Musuh yang terkena **Curse** menerima `+15%` damage lebih besar dari semua sumber DoT. Setiap `10% Effect Hit` memberi `+3%` DoT damage.
20. **#20 Makima — *Control Fiend* (4★ | Debuffer / Stun / DoT Detonator)** — *Set: Tempo / Berserker*
    * **Basic (`Chain Command`):** `100% ATK` ke 1 musuh + `65%` peluang pasang **DEF Down (-20%)** 2 giliran.
    * **Ultimate (`Bang! Dominion`):** `190% ATK` ke 1 musuh, `75%` peluang **Stun** (1 giliran), dan **langsung meledakkan (Detonate) semua DoT** (Burn/Bleed/Curse) di target untuk `100%` sisa damage-nya secara instan!
    * **Passive (`Absolute Contract`):** Jika target terkena debuff apa pun, serangan *Control Fiend* mendapat `+20% Effect Hit` dan mengisi `+10%` Ultimate Gauge.
21. **#21 Subaru Natsuki — *Time Returner* (4★ | Utility Support / Clutch Survival)** — *Set: Tempo / Bulwark*
    * **Basic (`Decoy Distraction`):** `85% ATK` ke 1 musuh + mengurangi *Turn Gauge* target `-15%`.
    * **Ultimate (`Reset Timeline`):** **Cleanse semua debuff** dari seluruh tim, menyembuhkan `15% Max HP` ke seluruh tim, dan memberi **`+25%` Turn Advance** ke semua sekutu.
    * **Passive (`Return by Death`):** Sekali per battle, ketika *Time Returner* (atau sekutu pertama yang seharusnya mati) menerima damage fatal, target bertahan di **`1 HP` (Undying)** + mendapat **Shield `20% Max HP`** dan langsung mengisi **`+50%` Ultimate Gauge** untuk *Time Returner*.

---

## 8. Galeri Visual 21 Sprite Anime (`assets/chars/<slug>/`)

> Preview di bawah memakai file sumber mentah `*_chibi_idle.jpg` di `Pixel/assets/chars/<slug>/`. Versi PNG transparan siap upload (`480×480`, native `160×160 @ 3×`) tersimpan di `Pixel/assets/roblox_ready/<slug>_chibi.png`.

| #01 Sung Jinwoo (`sung_jinwoo`) | #02 Satoru Gojo (`gojo`) | #03 Ryomen Sukuna (`sukuna`) |
| :---: | :---: | :---: |
| ![Sung Jinwoo](assets/chars/sung_jinwoo/sung_jinwoo_chibi_idle.jpg) | ![Gojo](assets/chars/gojo/gojo_chibi_idle.jpg) | ![Sukuna](assets/chars/sukuna/sukuna_chibi_idle.jpg) |

| #04 Rimuru Tempest (`rimuru`) | #05 Gilgamesh (`gilgamesh`) | #06 Archer EMIYA (`archer`) |
| :---: | :---: | :---: |
| ![Rimuru](assets/chars/rimuru/rimuru_chibi_idle.jpg) | ![Gilgamesh](assets/chars/gilgamesh/gilgamesh_chibi_idle.jpg) | ![Archer](assets/chars/archer/archer_chibi_idle.jpg) |

| #07 Ichigo Kurosaki (`ichigo`) | #08 Guts (`guts`) | #09 Griffith (`griffith`) |
| :---: | :---: | :---: |
| ![Ichigo](assets/chars/ichigo/ichigo_chibi_idle.jpg) | ![Guts](assets/chars/guts/guts_chibi_idle.jpg) | ![Griffith](assets/chars/griffith/griffith_chibi_idle.jpg) |

| #10 Sasuke Uchiha (`sasuke`) | #11 Makima (`makima`) | #12 Eren Yeager (`eren`) |
| :---: | :---: | :---: |
| ![Sasuke](assets/chars/sasuke/sasuke_chibi_idle.jpg) | ![Makima](assets/chars/makima/makima_chibi_idle.jpg) | ![Eren](assets/chars/eren/eren_chibi_idle.jpg) |

| #13 Mikasa Ackerman (`mikasa`) | #14 Gon Freecss (`gon`) | #15 Killua Zoldyck (`killua`) |
| :---: | :---: | :---: |
| ![Mikasa](assets/chars/mikasa/mikasa_chibi_idle.jpg) | ![Gon](assets/chars/gon/gon_chibi_idle.jpg) | ![Killua](assets/chars/killua/killua_chibi_idle.jpg) |

| #16 Megumin (`megumin`) | #17 Darkness (`darkness`) | #18 Subaru Natsuki (`subaru`) |
| :---: | :---: | :---: |
| ![Megumin](assets/chars/megumin/megumin_chibi_idle.jpg) | ![Darkness](assets/chars/darkness/darkness_chibi_idle.jpg) | ![Subaru](assets/chars/subaru/subaru_chibi_idle.jpg) |

| #19 Satella (`satella`) | #20 Ai Hoshino (`ai_hoshino`) | #21 Ado (`ado`) |
| :---: | :---: | :---: |
| ![Satella](assets/chars/satella/satella_chibi_idle.jpg) | ![Ai Hoshino](assets/chars/ai_hoshino/ai_hoshino_chibi_idle.jpg) | ![Ado](assets/chars/ado/ado_chibi_idle.jpg) |

---

## 9. Sistem Pixel UI 16-Bit (`Shared.UITheme`) & Arsitektur Roblox Studio

### A. Aset 16-Bit Pixel UI (`assets/ui/` — 27 Aset Uploaded ke Roblox)
Dihasilkan lewat `tools/generate_pixel_ui.ps1` (nearest-neighbor murni, nol blur, nol mixels):
* **9 Aset 9-Slice (`24×24 → 72×72 @ 3×`, `SliceCenter = 18, 18, 54, 54`):** `frame_modal` (sudut paku emas), `frame_panel`, `frame_gold`, dan 6 tombol beveled (`dark`, `purple`, `gold`, `blue`, `green`, `red`).
* **18 Ikon 16-Bit (`16×16 → 64×64 @ 4×`):** 5 Elemen (`Pyro`, `Hydro`, `Bio`, `Astral`, `Umbra`), 4 Currency (`Gold`, `Gems`, `Ink`, `EXP Books`), 4 Slot Relic (`Talisman`, `Vessel`, `Artifact`, `Anomaly`), dan 5 Menu Sidebar (`Units`, `Relics`, `Gacha`, `Stages`, `Market`).

| Contact Sheet 27 Aset 16-Bit Pixel UI (`assets/ui/_contact_sheet.png`) |
| :---: |
| ![Pixel UI Kit](assets/ui/_contact_sheet.png) |

### B. Arsitektur Script Live di Roblox Studio (`Place: Pixel`, ID `109362963712669`)
> *Catatan: Source code Luau di bawah berada di Roblox Studio dan tidak ikut disimpan di repositori git ini.*
* **`ReplicatedStorage.Shared`:** `Elements`, `CombatMath`, `CharacterData` (21 Anime Pixel Heroes + 3 Enemies), `StageData`, `ProfileSchema`, `ProgressionConfig`, `RelicConfig`, `GachaConfig`, `ModeConfig`, `UITheme`.
* **`ReplicatedStorage.Remotes`:** `CombatAction`/`CombatState`, `ProfileState`, `HeroAction`/`HeroState`, `RelicAction`/`RelicState`, `GachaAction`/`GachaState`, `MarketAction`/`MarketState`.
* **`ServerScriptService.Server.Services`:** `DataService`, `HeroService`, `RelicService`, `GachaService`, `MarketService`, `CombatService`.
* **`StarterPlayerScripts.Client.Controllers`:** `StageController`, `VFXController`, `AudioController`, `CombatUIController`, `UnitsUIController`, `RelicUIController`, `GachaUIController`, `ModeUIController`, `MarketUIController`.

---

## 10. Status Map Pixel Art & Musuh (Live di Studio)

* **Map Aktif:** `Midnight Platform 00` (`480×270 @ 3×` → `1440×810` clean cel-shaded, zona berdiri 100% kosong) live di `Shared.StageData`. Tersedia di `assets/maps/` dan `assets/roblox_ready/`.
* **Musuh Aktif (3 Tipe):** `Ticket Phantom` (Astral, floating hover), `Neon Hound` (Bio), dan `Static Conductor` (Pyro Mini-Boss/World Boss, `204×204 @ 3×` → `612×612`, `spriteScale = 1.275`). Preview di bawah memakai file mentah `assets/enemies/*.png` (`448×448` / `1344×756`); hasil terstandardisasi siap upload ada di `assets/roblox_ready/*.png`.

| Map #01: Midnight Platform 00 (`midnight_platform_pixel.png`) |
| :---: |
| ![Midnight Platform 00](assets/maps/midnight_platform_pixel.png) |

| Ticket Phantom (Astral) | Neon Hound (Bio) | Static Conductor (Pyro Boss) |
| :---: | :---: | :---: |
| ![Ticket Phantom](assets/enemies/ticket_phantom_chibi.png) | ![Neon Hound](assets/enemies/neon_hound_chibi.png) | ![Static Conductor](assets/enemies/static_conductor_chibi.png) |

---

## 11. Alur Pengerjaan & Status Produksi (Production Roadmap)

Prinsip utama: **All-in mematangkan 1 fitur demi 1 fitur sampai terasa seperti game indie berbayar**, baru lanjut ke lapisan polish berikutnya.

1. **Fase 1 — Core Combat, 21 Anime Heroes & Stage Feel:** ✅ **COMPLETE**
   * [x] Roster overhaul ke **21 Karakter Anime Pixel** (8× 5★, 13× 4★; Codename aman DMCA) — batch-convert PNG transparan (`160×160 @ 3×`) & upload ke `CharacterData`.
   * [x] Implementasi seluruh **21 Kit & Pasif** di `CombatService` (DoT Burn/Bleed/Curse + Detonate, Heal, Cleanse, Shield, Taunt, Stun, Turn Advance, Execute, Counter Stance, Follow-Up, Undying 1×, Infinity Veil, Shadow Army, Exhausted).
   * [x] **VFX Skill 2D Pixel-Grid (`VFXController`)** (fix `getPx()`), *Hitstop*, *Wind-up → Dash-to-Target → Staggered AoE Impact*, *Idle Breathing/Hover*, indikator dinamis `▲ WEAK +30% / ▼ RES -25%`, pill status warna-warni, Turn Order portrait zoom-in sinkron, tombol skill 3-baris + deskripsi, & Cinematic Ultimate Cut-In.
2. **Fase 2 — Persistence, Hero Progression & Relic Riven Engine:** ✅ **COMPLETE**
   * [x] **DataService:** *Session locking*, `UpdateAsync` retries, auto-save, `BindToClose` parallel flush, migrasi otomatis save lama, Studio Mock Mode.
   * [x] **Hero Barracks & Progression (`ProgressionConfig` + `HeroService` + `UnitsUIController`):** Hero Level `Lv.1–60` (`EXP Books + Gold`), Potential Nodes `0–10` (`Gold` saja), Resonance `C0–C5` pips, filter 5 elemen, 3-slot Team Formation, & shortcut `MANAGE RELICS`.
   * [x] **Relic Riven Engine (`RelicConfig` + `RelicService` + `RelicUIController`):** 4 Slot, 4 Set Bonus (`2pc`/`4pc`), Leveling Gold, Auto-Salvage (Rare/Epic), anti-save-scum **Riven Reroll (*Keep Old vs Take New*)** dengan 4 pola + `[HEX]` merah, RichText warna Grade `C`–`S+`, preview selisih stat hijau/merah sebelum equip, & integrasi penuh ke `CombatService`.
3. **Fase 3 — Loop Progresi (Gacha + 5 Mode Permainan):** ✅ **COMPLETE**
   * [x] **Gacha System (`GachaConfig` + `GachaService` + `GachaUIController`):** *Rate-Up* (50/50 + guarantee) & *Standard Banner*, Soft/Hard Pity `60/75` + Pity Progress Bar, animasi pop-in grid `5×2` + kilau emas 5★, Duplikat *Resonance* `C0–C5` + Overflow Shards Exchange (`Ink`/`Gems`).
   * [x] **5 Mode Permainan (`ModeConfig` + `ModeUIController`):** Story `1-1..1-5` (+ First-Clear Gems), 4 Resource Dungeons (`EXP`/`Gold`/`Reforge`/`Gem` cap harian 3×) × 4 Difficulty, 4 Relic Domains bertarget Set, Infinity Tower, & Weekly World Boss (`worldBossBestDmg`).
4. **Fase 4 — Marketplace (*Midnight Pawnshop*):** ✅ **COMPLETE**
   * [x] **Global Listing Board (`MarketService` + `MarketUIController`):** Lintas server + offline payout, pajak `8%` Gems, filter Set & Unrolled/Rolled, rollback atomik anti-dupe.
   * [x] **Direct P2P Trade:** Barter sesama server (Relic Legendary picker hingga 4 slot + Gems), swap atomik, & anti-scam reset konfirmasi saat offer berubah.
5. **Fase 5 — Visual Polish, Audio Final & Soft Launch:** 🟡 **IN PROGRESS**
   * [x] **Pass 5A — 16-Bit Pixel UI Design System (`Shared.UITheme`):** 27 aset 9-slice + ikon 16-bit uploaded, rombak Combat HUD & 5 Modal, Exclusive Modal Manager + animasi pop-in, & Responsive Viewport Scaler mobile.
   * [ ] **Pass 5B — Audio SFX Layering (Audacity):** Buat & pasang SFX 5 elemen, Crit, Cut-In, Heal/Buff, Click, Gacha, & Riven Reroll ke `AudioController.SFXAssets`.
   * [ ] **Pass 5C — Ekspansi Map, HD Portrait & Pre-Launch:** Tambah 2–3 Map Pixel Art baru untuk Dungeons/Domains/Tower, upgrade HD Portrait Cut-In (opsional), matikan dev-switches (`ProfileSchema.DEV_UNLOCK_ALL_HEROES = false` & `MarketService.DEV_BYPASS_MARKET_GATE = false`), balancing endgame, & stress-test anti-exploit.
