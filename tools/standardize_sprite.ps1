param(
    [Parameter(Mandatory=$true)][string]$InputPath,
    [Parameter(Mandatory=$true)][string]$OutputPath,
    [int]$CanvasSize = 112,
    [int]$TargetHeight = 76,
    [int]$FeetY = 104,
    [int]$Upscale = 4,
    [int]$CenterShiftX = 0,
    [switch]$SkipWhiteKey,
    [switch]$StripInteriorWhite,
    [switch]$StripPureWhitePockets
)

Add-Type -AssemblyName System.Drawing

$csharp = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;

public static class SpriteStandardizer
{
    public static void Process(
        string inputPath,
        string outputPath,
        int canvasSize,
        int targetHeight,
        int feetY,
        int upscale,
        int centerShiftX,
        bool skipWhiteKey,
        bool stripInteriorWhite,
        bool stripPureWhitePockets)
    {
        using (Bitmap orig = new Bitmap(inputPath))
        {
            int w = orig.Width;
            int h = orig.Height;
            Color[,] px = new Color[w, h];
            for (int y = 0; y < h; y++)
                for (int x = 0; x < w; x++)
                    px[x, y] = orig.GetPixel(x, y);

            // 1. Key pure-white background if image is opaque (or mostly opaque corners)
            bool hasTransparency = (px[0, 0].A < 10 && px[w - 1, 0].A < 10 && px[0, h - 1].A < 10 && px[w - 1, h - 1].A < 10);
            if (!skipWhiteKey && !hasTransparency)
            {
                bool[,] bg = new bool[w, h];
                Queue<int> q = new Queue<int>();

                Action<int, int> tryPush = (sx, sy) =>
                {
                    if (sx < 0 || sy < 0 || sx >= w || sy >= h || bg[sx, sy]) return;
                    Color c = px[sx, sy];
                    int maxC = Math.Max(c.R, Math.Max(c.G, c.B));
                    int minC = Math.Min(c.R, Math.Min(c.G, c.B));
                    if (c.A < 20 || (c.R >= 228 && c.G >= 228 && c.B >= 228 && (maxC - minC) <= 24))
                    {
                        bg[sx, sy] = true;
                        q.Enqueue(sy * w + sx);
                    }
                };

                for (int x = 0; x < w; x++) { tryPush(x, 0); tryPush(x, h - 1); }
                for (int y = 0; y < h; y++) { tryPush(0, y); tryPush(w - 1, y); }

                while (q.Count > 0)
                {
                    int idx = q.Dequeue();
                    int cx = idx % w;
                    int cy = idx / w;
                    tryPush(cx + 1, cy);
                    tryPush(cx - 1, cy);
                    tryPush(cx, cy + 1);
                    tryPush(cx, cy - 1);
                }

                for (int y = 0; y < h; y++)
                    for (int x = 0; x < w; x++)
                        if (bg[x, y]) px[x, y] = Color.FromArgb(0, 0, 0, 0);

                // Optional strict pure-white interior pocket removal (between legs/arms/weapon)
                if (stripInteriorWhite)
                {
                    bool[,] visited = new bool[w, h];
                    for (int y = 1; y < h - 1; y++)
                    {
                        for (int x = 1; x < w - 1; x++)
                        {
                            if (visited[x, y] || px[x, y].A < 20) continue;
                            Color c0 = px[x, y];
                            int max0 = Math.Max(c0.R, Math.Max(c0.G, c0.B));
                            int min0 = Math.Min(c0.R, Math.Min(c0.G, c0.B));
                            if (c0.R >= 250 && c0.G >= 250 && c0.B >= 250 && (max0 - min0) <= 5)
                            {
                                List<int> comp = new List<int>();
                                Queue<int> cq = new Queue<int>();
                                visited[x, y] = true;
                                cq.Enqueue(y * w + x);
                                int darkBorder = 0;
                                int totalBorder = 0;

                                while (cq.Count > 0)
                                {
                                    int id = cq.Dequeue();
                                    comp.Add(id);
                                    int cx = id % w;
                                    int cy = id / w;
                                    int[] dx = { 1, -1, 0, 0 };
                                    int[] dy = { 0, 0, 1, -1 };
                                    for (int k = 0; k < 4; k++)
                                    {
                                        int nx = cx + dx[k];
                                        int ny = cy + dy[k];
                                        if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
                                        Color nc = px[nx, ny];
                                        int nmax = Math.Max(nc.R, Math.Max(nc.G, nc.B));
                                        int nmin = Math.Min(nc.R, Math.Min(nc.G, nc.B));
                                        if (nc.A >= 20 && nc.R >= 248 && nc.G >= 248 && nc.B >= 248 && (nmax - nmin) <= 8)
                                        {
                                            if (!visited[nx, ny])
                                            {
                                                visited[nx, ny] = true;
                                                cq.Enqueue(ny * w + nx);
                                            }
                                        }
                                        else if (nc.A >= 20)
                                        {
                                            totalBorder++;
                                            int luma = (nc.R * 299 + nc.G * 587 + nc.B * 114) / 1000;
                                            if (luma < 95) darkBorder++;
                                        }
                                    }
                                }
                                // Remove pure white pocket if dark-bordered OR if aggressive pure-white pocket mode is enabled (for gold tape / silver needle / green shears)
                                if (comp.Count >= 12 && (stripPureWhitePockets || (totalBorder > 0 && ((double)darkBorder / totalBorder) >= 0.55)))
                                {
                                    foreach (int id in comp) px[id % w, id / w] = Color.FromArgb(0, 0, 0, 0);
                                }
                            }
                        }
                    }
                }
            }

            // 2. Defringe 1px bright neutral-white halo pixels bordering transparency (2 passes)
            for (int pass = 0; pass < 2; pass++)
            {
                List<int> toClear = new List<int>();
                for (int y = 0; y < h; y++)
                {
                    for (int x = 0; x < w; x++)
                    {
                        Color c = px[x, y];
                        if (c.A < 20) continue;
                        bool nearTrans = false;
                        for (int oy = -1; oy <= 1 && !nearTrans; oy++)
                        {
                            for (int ox = -1; ox <= 1 && !nearTrans; ox++)
                            {
                                int nx = x + ox, ny = y + oy;
                                if (nx < 0 || ny < 0 || nx >= w || ny >= h || px[nx, ny].A < 20) nearTrans = true;
                            }
                        }
                        if (nearTrans)
                        {
                            int maxC = Math.Max(c.R, Math.Max(c.G, c.B));
                            int minC = Math.Min(c.R, Math.Min(c.G, c.B));
                            if (c.A < 180 || (c.R >= 218 && c.G >= 218 && c.B >= 218 && (maxC - minC) <= 22))
                            {
                                toClear.Add(y * w + x);
                            }
                        }
                    }
                }
                foreach (int id in toClear) px[id % w, id / w] = Color.FromArgb(0, 0, 0, 0);
            }

            // 3. Remove tiny isolated dust specks (< 16 source pixels)
            {
                bool[,] vis = new bool[w, h];
                for (int y = 0; y < h; y++)
                {
                    for (int x = 0; x < w; x++)
                    {
                        if (vis[x, y] || px[x, y].A < 128) continue;
                        List<int> comp = new List<int>();
                        Queue<int> cq = new Queue<int>();
                        vis[x, y] = true;
                        cq.Enqueue(y * w + x);
                        while (cq.Count > 0)
                        {
                            int id = cq.Dequeue();
                            comp.Add(id);
                            int cx = id % w, cy = id / w;
                            for (int oy = -1; oy <= 1; oy++)
                            {
                                for (int ox = -1; ox <= 1; ox++)
                                {
                                    int nx = cx + ox, ny = cy + oy;
                                    if (nx >= 0 && ny >= 0 && nx < w && ny < h && !vis[nx, ny] && px[nx, ny].A >= 128)
                                    {
                                        vis[nx, ny] = true;
                                        cq.Enqueue(ny * w + nx);
                                    }
                                }
                            }
                        }
                        if (comp.Count < 16)
                        {
                            foreach (int id in comp) px[id % w, id / w] = Color.FromArgb(0, 0, 0, 0);
                        }
                    }
                }
            }

            // 4. Find tight opaque bounding box & horizontal center-of-mass of feet/lower body
            int minX = w, minY = h, maxX = -1, maxY = -1;
            for (int y = 0; y < h; y++)
            {
                for (int x = 0; x < w; x++)
                {
                    if (px[x, y].A >= 128)
                    {
                        if (x < minX) minX = x;
                        if (y < minY) minY = y;
                        if (x > maxX) maxX = x;
                        if (y > maxY) maxY = y;
                    }
                }
            }
            if (maxX < minX || maxY < minY) throw new Exception("Empty image after keying: " + inputPath);

            int cropW = maxX - minX + 1;
            int cropH = maxY - minY + 1;

            // Compute lower-body (bottom 35%) center of mass X so weapons don't pull feet off-center
            double feetSumX = 0;
            int feetCount = 0;
            int lowerStartY = minY + (int)(cropH * 0.65);
            for (int y = lowerStartY; y <= maxY; y++)
            {
                for (int x = minX; x <= maxX; x++)
                {
                    if (px[x, y].A >= 128)
                    {
                        feetSumX += (x - minX);
                        feetCount++;
                    }
                }
            }
            double feetCenterX = feetCount > 0 ? (feetSumX / feetCount) : (cropW / 2.0);

            // 5. Compute exact native pixel scale based on TargetHeight (clamp width to canvasSize - 4)
            double scale = (double)targetHeight / cropH;
            int natW = Math.Max(1, (int)Math.Round(cropW * scale));
            int natH = Math.Max(1, (int)Math.Round(cropH * scale));
            if (natW > canvasSize - 4)
            {
                scale = (double)(canvasSize - 4) / cropW;
                natW = Math.Max(1, (int)Math.Round(cropW * scale));
                natH = Math.Max(1, (int)Math.Round(cropH * scale));
            }

            // Place on fixed native CanvasSize x CanvasSize anchored at FeetY & lower-body center
            int placedFeetX = (int)Math.Round(feetCenterX * scale);
            int dstOffsetX = (canvasSize / 2) - placedFeetX + centerShiftX;
            // Clamp so sprite never clips outside canvas
            if (dstOffsetX < 2) dstOffsetX = 2;
            if (dstOffsetX + natW > canvasSize - 2) dstOffsetX = (canvasSize - 2) - natW;

            int dstOffsetY = feetY - natH + 1;
            if (dstOffsetY < 2) dstOffsetY = 2;

            Color[,] nativeGrid = new Color[canvasSize, canvasSize];
            for (int y = 0; y < canvasSize; y++)
                for (int x = 0; x < canvasSize; x++)
                    nativeGrid[x, y] = Color.FromArgb(0, 0, 0, 0);

            // 6. Crisp Dominant-Color & Outline-Preserving Resampler
            double invScale = 1.0 / scale;
            for (int ny = 0; ny < natH; ny++)
            {
                double sy0 = minY + ny * invScale;
                double sy1 = minY + (ny + 1) * invScale;
                int iy0 = Math.Max(minY, (int)Math.Floor(sy0));
                int iy1 = Math.Min(maxY, (int)Math.Ceiling(sy1) - 1);
                if (iy1 < iy0) iy1 = iy0;

                for (int nx = 0; nx < natW; nx++)
                {
                    double sx0 = minX + nx * invScale;
                    double sx1 = minX + (nx + 1) * invScale;
                    int ix0 = Math.Max(minX, (int)Math.Floor(sx0));
                    int ix1 = Math.Min(maxX, (int)Math.Ceiling(sx1) - 1);
                    if (ix1 < ix0) ix1 = ix0;

                    int total = 0;
                    int opaque = 0;
                    int darkCount = 0;
                    List<Color> samples = new List<Color>();
                    List<Color> darkSamples = new List<Color>();

                    for (int sy = iy0; sy <= iy1; sy++)
                    {
                        for (int sx = ix0; sx <= ix1; sx++)
                        {
                            total++;
                            Color c = px[sx, sy];
                            if (c.A >= 128)
                            {
                                opaque++;
                                samples.Add(c);
                                int luma = (c.R * 299 + c.G * 587 + c.B * 114) / 1000;
                                if (luma < 52)
                                {
                                    darkCount++;
                                    darkSamples.Add(c);
                                }
                            }
                        }
                    }

                    if (total == 0 || ((double)opaque / total) < 0.42) continue;

                    // Pick dominant crisp pixel color (quantized bucket mode -> closest real sample)
                    // Preserve dark outline if it makes up >= 36% of opaque pixels in this cell
                    List<Color> pool = (darkCount > 0 && ((double)darkCount / opaque) >= 0.36) ? darkSamples : samples;

                    Dictionary<int, List<Color>> buckets = new Dictionary<int, List<Color>>();
                    int bestKey = 0;
                    int bestCnt = 0;
                    foreach (Color c in pool)
                    {
                        int key = ((c.R >> 4) << 8) | ((c.G >> 4) << 4) | (c.B >> 4);
                        List<Color> list;
                        if (!buckets.TryGetValue(key, out list))
                        {
                            list = new List<Color>();
                            buckets[key] = list;
                        }
                        list.Add(c);
                        if (list.Count > bestCnt)
                        {
                            bestCnt = list.Count;
                            bestKey = key;
                        }
                    }

                    List<Color> win = buckets[bestKey];
                    int rSum = 0, gSum = 0, bSum = 0;
                    foreach (Color c in win) { rSum += c.R; gSum += c.G; bSum += c.B; }
                    Color chosen = Color.FromArgb(255, rSum / win.Count, gSum / win.Count, bSum / win.Count);

                    int tx = dstOffsetX + nx;
                    int ty = dstOffsetY + ny;
                    if (tx >= 0 && tx < canvasSize && ty >= 0 && ty < canvasSize)
                        nativeGrid[tx, ty] = chosen;
                }
            }

            // 7. Upscale integer Nx Nearest-Neighbor to crisp output PNG
            int outSize = canvasSize * upscale;
            using (Bitmap outBmp = new Bitmap(outSize, outSize, PixelFormat.Format32bppArgb))
            {
                for (int y = 0; y < canvasSize; y++)
                {
                    for (int x = 0; x < canvasSize; x++)
                    {
                        Color c = nativeGrid[x, y];
                        if (c.A == 0) continue;
                        int bx = x * upscale;
                        int by = y * upscale;
                        for (int oy = 0; oy < upscale; oy++)
                            for (int ox = 0; ox < upscale; ox++)
                                outBmp.SetPixel(bx + ox, by + oy, c);
                    }
                }
                outBmp.Save(outputPath, ImageFormat.Png);
            }
        }
    }
}
"@

Add-Type -TypeDefinition $csharp -ReferencedAssemblies System.Drawing
[SpriteStandardizer]::Process($InputPath, $OutputPath, $CanvasSize, $TargetHeight, $FeetY, $Upscale, $CenterShiftX, [bool]$SkipWhiteKey, [bool]$StripInteriorWhite, [bool]$StripPureWhitePockets)
Write-Output "STANDARDIZED: $OutputPath (native ${CanvasSize}x${CanvasSize} @ ${Upscale}x, targetH=$TargetHeight, feetY=$FeetY)"
