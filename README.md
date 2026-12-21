# gem-pixel

Repositori aset, dokumentasi desain, dan *toolchain* untuk **Project Pixel** — game **2D Anime Pixel Turn-Based Gacha RPG** di Roblox (`Place: Pixel`, Place ID `109362963712669`).

> **Catatan Ruang Lingkup Repo:** Repositori ini hanya menyimpan **Obsidian vault (`Pixel/`)**, **aset visual**, **script pipeline PowerShell (`tools/`)**, **eksperimen PoC Blender (`blender/`)**, dan **raw reference sprites**. Kode Luau runtime berada langsung di Roblox Studio dan tidak ikut di-commit di sini.

## Struktur Repositori

| Path | Isi |
| :--- | :--- |
| [`Pixel/`](Pixel/) | Obsidian vault utama (dokumentasi + aset siap pakai) |
| [`Pixel/Welcome.md`](Pixel/Welcome.md) | Ringkasan status produksi & checklist Pass 5B–5C |
| [`Pixel/game-design-document-gdd-master-plan.md`](Pixel/game-design-document-gdd-master-plan.md) | Master GDD, 21 roster anime, arsitektur Studio & roadmap |
| [`Pixel/art-style-bible-prompts.md`](Pixel/art-style-bible-prompts.md) | Art style bible, template prompt, standar `270p`/`160px`, & standar 16-bit Pixel UI |
| `Pixel/assets/chars/<slug>/` | 21 sprite chibi mentah (`*_chibi_idle.jpg`) |
| `Pixel/assets/enemies/` | 3 sprite musuh mentah (`neon_hound_chibi.png`, `static_conductor_chibi.png`, `ticket_phantom_chibi.png`) |
| `Pixel/assets/maps/` | 1 map terkonversi (`midnight_platform_pixel.png`, `1440×810`) |
| `Pixel/assets/roblox_ready/` | 25 PNG hasil standardisasi siap upload Roblox (21 hero `480×480`, 2 enemy `480×480`, 1 boss `612×612`, 1 map `1440×810`) |
| `Pixel/assets/ui/` | 27 aset 16-bit Pixel UI (`9` frame/tombol `72×72`, `18` ikon `64×64`) + `_contact_sheet.png` |
| [`tools/`](tools/) | Script PowerShell untuk konversi map, standardisasi sprite, penguncian proporsi, & generate UI pixel |
| [`blender/`](blender/) | Script & file `.blend` PoC rig 3D-to-pixel (`build_octopath_base.py`, `build_poc_kage.py`, `pixel_outline_post.ps1`) |
| `sprite anime/` | Raw reference generate sprite karakter anime |
| `sprite model/` | Raw reference karakter original (`kagehd.png`, `kagechibi.png`, `sora*`, `aurelia*`, `ignis*`, `vespera*`, `streetlighter*`, `vendingoracle*`, dll.) |

## Pipeline Aset (`tools/`)

Jalankan dari root repositori (`c:\kosong\gem-pixel`):

```powershell
# Map -> 480x270 native, 3x nearest-neighbor (1440x810)
.\tools\convert_pixel_map.ps1 -InputPath "path\raw_map.jpg" -OutputPath "Pixel\assets\maps\nama_map_pixel.png" -TargetW 480 -TargetH 270 -ScaleUp 3 -PaletteSize 48 -DitherStrength 2.0

# Hero / Regular Enemy -> 160x160 native, 3x (480x480)
.\tools\standardize_sprite.ps1 -InputPath "path\raw_sprite.jpg" -OutputPath "Pixel\assets\roblox_ready\nama_chibi.png" -CanvasSize 160 -TargetHeight 104 -FeetY 148 -Upscale 3

# Mini-Boss / Boss -> 204x204 native, 3x (612x612)
.\tools\standardize_sprite.ps1 -InputPath "path\raw_boss.png" -OutputPath "Pixel\assets\roblox_ready\nama_boss_chibi.png" -CanvasSize 204 -TargetHeight 142 -FeetY 192 -Upscale 3

# Lock proporsi kepala-ke-badan eksak (opsional untuk sprite yang proporsinya meleset)
.\tools\exact_proportion_lock.ps1 -InputPath "path\raw_sprite.jpg" -OutputPath "Pixel\assets\roblox_ready\nama_chibi.png"

# Regenerate 27 aset 16-bit Pixel UI + _contact_sheet.png
.\tools\generate_pixel_ui.ps1
```

> **Perhatian Parameter Default:** `tools/convert_pixel_map.ps1` saat ini masih memiliki default `TargetW=320, TargetH=180` (`960×540`), dan `tools/standardize_sprite.ps1` memiliki default `CanvasSize=112, TargetHeight=76, FeetY=104, Upscale=4` (`448×448`). Selalu kirim parameter eksplisit sesuai contoh di atas agar output cocok dengan standar terkunci `270p` / `160px` (`204px` untuk boss).

## Status Singkat

* **Fase 1–4 + Pass 5A (16-Bit Pixel UI):** Selesai & live di Roblox Studio.
* **Pass 5B (Audio SFX Audacity):** Belum selesai.
* **Pass 5C (Map baru & pre-launch switches):** Belum selesai.

Detail lengkap lihat [`Pixel/Welcome.md`](Pixel/Welcome.md).
