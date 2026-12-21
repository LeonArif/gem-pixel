# Project Pixel — 2D Anime Pixel Turn-Based Gacha RPG (Roblox)

> **Place Studio:** `Pixel` (Place ID `109362963712669`)
> **Status Saat Ini:** Fase 1–4 + **Pass 5A (16-Bit Pixel UI Design System)** COMPLETE & Live di Studio.

## Dokumen Utama
* [[game-design-document-gdd-master-plan|Master GDD, 21 Roster Anime, Arsitektur Studio & Roadmap]]
* [[art-style-bible-prompts|Art Style Bible, Standar 270p/160px & Standar 16-Bit Pixel UI]]

## Struktur Repositori
* `Pixel/assets/roblox_ready/` — 25 PNG siap upload Roblox (21 hero `480×480`, 2 enemy `480×480`, 1 boss `612×612`, 1 map `1440×810`).
* `Pixel/assets/ui/` — 27 aset 16-bit Pixel UI (`9` 9-slice + `18` ikon) + `_contact_sheet.png`.
* `Pixel/assets/chars/`, `Pixel/assets/enemies/`, `Pixel/assets/maps/` — sprite sumber mentah & map hasil konversi.
* `../tools/` — script PowerShell pipeline aset (`convert_pixel_map.ps1`, `standardize_sprite.ps1`, `exact_proportion_lock.ps1`, `generate_pixel_ui.ps1`).
* `../blender/` — eksperimen PoC 3D-to-pixel (`build_octopath_base.py`, `build_poc_kage.py`, `pixel_outline_post.ps1`).
* `../sprite model/` & `../sprite anime/` — raw reference generate sprite (termasuk referensi `kagehd.png` & `kagechibi.png`).

## Checklist Sisa Menuju Launch (Fase 5B & 5C)
- [ ] **Pass 5B — Audio SFX (Audacity):** Layering SFX 5 elemen, Crit, Cut-In, Heal/Buff, Click, Gacha, & Riven Reroll → tempel Asset ID di `AudioController.SFXAssets`.
- [ ] **Pass 5C — Map Baru & Pre-Launch Switches:**
  - [ ] Tambah 2–3 Map Pixel Art baru (Dungeons, Relic Domains, Tower).
  - [ ] Set `ProfileSchema.DEV_UNLOCK_ALL_HEROES = false`.
  - [ ] Set `MarketService.DEV_BYPASS_MARKET_GATE = false`.
  - [ ] Balancing endgame & stress-test anti-exploit.
