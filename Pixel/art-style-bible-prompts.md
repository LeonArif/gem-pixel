# Art Style Bible & Prompt Templates (Google Flow / Nano Banana)

> Dokumen acuan tunggal agar **100% aset karakter, musuh, dan map** memiliki proporsi, *pixel density*, *outline*, dan palet warna yang seragam.

---

## 1. Aturan Konsistensi Wajib (Anti-Mixels & Anti-Slop)

1. **Master Style & Proportion Reference (lokasi relatif dari root repo):**
   * **HD Portrait Ref:** `../sprite model/kagehd.png` (~6 kepala, detail tinggi, menghadap 3/4 kanan).
   * **Chibi Combat Ref:** `../sprite model/kagechibi.png` (~2.2 kepala, *chunky* 16-bit pixel art, outline gelap tegas 1px, *cel-shading* 3-tone bersih, menghadap 3/4 kanan).
   * **Map Background Ref:** `assets/maps/midnight_platform_pixel.png` (gaya 2D anime/JRPG *clean cel-shaded pixel art*, 16:9, `1440×810`, lantai datar di 35–40% bawah).
   * *(Catatan: File referensi Kage saat ini berada di folder `sprite model/` pada root repositori, bukan di `Pixel/assets/chars/kage/`.)*
2. **Aturan Background Generate:**
   * **Semua Hero & Monster WAJIB background PUTIH POLOS (`#FFFFFF`)** — **JANGAN pakai background hitam**, karena latar hitam memicu *soft glow / airbrush* yang merusak kesan pixel art murni.
3. **Aturan Arah Hadap:**
   * **Hero (Playable):** menghadap **3/4 KANAN**.
   * **Enemy / Boss:** menghadap **3/4 KIRI** (atau di-flip horizontal saat post-process).
4. **Post-Process Map Terkunci (`tools/convert_pixel_map.ps1`):**
   * Preset terkunci aktif: **`480×270`**, **48 warna**, **dither `2.0`**, upscale **3× nearest-neighbor** → **`1440×810` PNG** (sesuai `assets/maps/midnight_platform_pixel.png` & `assets/roblox_ready/midnight_platform_pixel.png`).
   * **Wajib pass argumen eksplisit**, karena default di `tools/convert_pixel_map.ps1` masih `320×180` (`960×540`).

---

## 2. Template Prompt — Hero HD Pixel Portrait
*Upload Reference: `sprite model/kagehd.png`*

```text
Full-body HD pixel art character portrait in the exact same 16-bit anime JRPG pixel art style, line weight, cel-shading, and ~6-head tall proportion as the reference image. [DESKRIPSI KARAKTER: gender, rambut, ekspresi, outfit urban occult, senjata ikonik, warna aksen elemen]. Standing idle pose facing 3/4 right. Clean dark pixel outline, crisp nearest-neighbor pixel art, no blur, no soft airbrush glow, pure solid white (#FFFFFF) background, no shadow, no text.
```

---

## 3. Template Prompt — Hero Chibi Pixel Sprite (In-Game Combat)
*Upload 2 References: (1) `sprite model/kagechibi.png` [Kunci Proporsi & Grid Pixel] + (2) HD Portrait karakter baru [Kunci Desain]*

```text
2D 16-bit pixel art chibi battle sprite matching the EXACT ~2.2-head chibi body proportion, head-to-body ratio, leg length, chunky square pixel grid size, and crisp dark 1px outline of the chibi reference sprite (Kage). Keep the exact hair, outfit, colors, and weapon from the HD portrait reference. Full-body idle combat stance facing 3/4 right. Flat cel-shaded pixel art, no anti-aliasing, no soft glow, pure solid white (#FFFFFF) background, no floor shadow, no text.
```

---

## 4. Template Prompt — Enemy / Boss Chibi Pixel Sprite
*Upload Reference: `sprite model/kagechibi.png` [Kunci Grid Pixel & Cel-Shading]*

```text
2D 16-bit pixel art enemy battle sprite for an urban occult JRPG, matching the EXACT chunky square pixel grid size, clean 1px dark outline, and flat 3-tone cel-shading of the reference chibi sprite (Kage). [DESKRIPSI MONSTER/BOSS: wujud anomali, elemen, senjata/efek pixel tegas]. Facing 3/4 LEFT in combat idle stance. Strictly flat crisp pixel art — NO soft neon glow, NO airbrush gradients, NO overly fine details. Pure solid white (#FFFFFF) background, no floor shadow, no text.
```

---

## 5. Template Prompt — 2D Pixel Art Map / Hub Background (16:9)
*Upload Reference: `Pixel/assets/maps/midnight_platform_pixel.png` [Kunci Gaya Cel-Shaded Anime Pixel]*

* **Aturan Zona Berdiri Map (WAJIB KOSONG):** Area lantai tempat 3 Hero (kiri) dan 3 Musuh (kanan) berdiri **harus 100% kosong dari properti** (tanpa bangku, kotak, tong sampah, pot, atau objek lain yang bisa menabrak siluet/kaki karakter). Properti dekoratif hanya boleh di latar belakang jauh atau pinggir paling luar.

```text
16:9 2D anime JRPG pixel art battle background in the exact same clean cel-shaded pixel art style, crisp dark architectural outlines, and flat color blocks as the reference subway platform image. Side-view perspective with a completely empty, flat, unobstructed floor occupying the bottom 40% of the frame so 3v3 chibi characters can stand cleanly on the left and right sides with ZERO props, benches, crates, or obstacles in the standing zone. [LOKASI URBAN OCCULT: misal gang neon hujan / atap gedung tengah malam / gerbong kereta kosong / markas tengah malam], moody night lighting, subtle occult details (paper talismans, faint pixel reflections). Clean 16-bit JRPG look, NO realistic photo textures, NO muddy noise, no characters, no UI.
```

*Setelah generate, jalankan converter terkunci dari root repo:*
```powershell
.\tools\convert_pixel_map.ps1 -InputPath "path\raw_map.jpg" -OutputPath "Pixel\assets\maps\nama_map_pixel.png" -TargetW 480 -TargetH 270 -ScaleUp 3 -PaletteSize 48 -DitherStrength 2.0
```


---

## 6. Locked 270p / 160px Native Pixel Standard (Zero Mixels & Zoomed-Out UI Space)

Untuk memastikan **seluruh karakter, musuh, boss, dan map memiliki kerapatan piksel seimbang, detail karakter setara musuh, dan framing cukup zoom-out untuk ruang UI sidebar**:

| Tipe Aset | Native Pixel Grid | Export PNG (`Pixel/assets/roblox_ready/`) | Tinggi Tubuh Target | Anchoring / Scale di Roblox `StageController` |
| :--- | :--- | :--- | :--- | :--- |
| **Background Map** | **`480 × 270` px** | `1440 × 810` (`3×`) | Full 16:9 Viewport | `ScaleType = Crop`, `ResampleMode = Pixelated` |
| **Playable Hero (21)** | **`160 × 160` px** | `480 × 480` (`3×`) | Badan `102–108 px` (payung Sora `126 px`) | `Size.Y.Scale = 0.345`, `spriteScale = 1.0`, `FeetY = 148/160` |
| **Regular Enemy (2)** | **`160 × 160` px** | `480 × 480` (`3×`) | `90–114 px` | `Size.Y.Scale = 0.345`, `spriteScale = 1.0` |
| **Mini-Boss / Boss (1)** | **`204 × 204` px** | `612 × 612` (`3×`) | `~142 px` (~1.33× Hero) | `Size.Y.Scale = 0.345 × 1.275`, `spriteScale = 1.275` (`204/160`) |

> **Catatan Folder Aset:** File di `Pixel/assets/chars/` dan `Pixel/assets/enemies/` adalah sprite **mentah** (mis. `neon_hound_chibi.png` `448×448`, `ticket_phantom_chibi.png` & `static_conductor_chibi.png` `1344×756`). Output terstandardisasi siap upload Roblox berada di `Pixel/assets/roblox_ready/` (25 PNG).

### Toolchain Wajib Setiap Aset Baru (jalankan dari root repo)
- **Map:** `.\tools\convert_pixel_map.ps1 -InputPath "<raw>" -OutputPath "Pixel\assets\maps\<nama>_pixel.png" -TargetW 480 -TargetH 270 -ScaleUp 3 -PaletteSize 48 -DitherStrength 2.0`
- **Hero / Enemy Sprite:** `.\tools\standardize_sprite.ps1 -InputPath "<raw>" -OutputPath "Pixel\assets\roblox_ready\<nama>_chibi.png" -CanvasSize 160 -TargetHeight 104 -FeetY 148 -Upscale 3` (tambahkan `-StripInteriorWhite -StripPureWhitePockets` untuk senjata/pita bercahaya; Boss pakai `-CanvasSize 204 -TargetHeight 142 -FeetY 192`).
- **Kunci Proporsi (opsional):** `.\tools\exact_proportion_lock.ps1` (default sudah `CanvasSize = 160`, `FeetY = 148`, `Upscale = 3`, `TargetBodyPx = 62.0`).
- **Larangan Keras:** Jangan pernah memakai `spriteScale` angka desimal acak (`1.06`, `1.26`, `0.80`) di `CharacterData`, dan **wajib double-check** semua sprite berdampingan di kanvas gelap dengan garis dagu/kaki sebelum upload.

---

## 7. Locked 16-Bit Pixel UI Asset Standard (`tools/generate_pixel_ui.ps1` & `Shared.UITheme`)

Seluruh komponen UI menggunakan aset pixel art prosedural nearest-neighbor (0% anti-alias, 1px dark outline):

| Tipe Aset UI | Native Grid | Export PNG | Konfigurasi Roblox (`Shared.UITheme`) |
| :--- | :--- | :--- | :--- |
| **9-Slice Frames & Buttons (9 aset)** | `24 × 24` px | `72 × 72` (`3×`) | `ScaleType = Slice`, `SliceCenter = Rect.new(18, 18, 54, 54)`, `ResampleMode = Pixelated` |
| **Pixel Icons (18 aset)** | `16 × 16` px | `64 × 64` (`4×`) | `ScaleType = Fit`, `ResampleMode = Pixelated` |

* **Aturan Penting Roblox UI:**
  * Untuk tombol 9-slice, wajib pakai **`ImageButton` + child `TextLabel`** (bukan `TextButton` + child `ImageLabel`, karena child selalu dirender di atas teks parent di mode `Sibling`).
  * Untuk `UIStroke` pada `TextButton`/`TextLabel`, selalu set `ApplyStrokeMode = Enum.ApplyStrokeMode.Border` agar tidak menggaris teks.
  * Gunakan **`_ThemeScale` tunggal** per modal (gabungan Responsive Viewport Scaler + pop-in tween) dan **Exclusive Modal Manager** agar modal tidak pernah bertumpuk.
