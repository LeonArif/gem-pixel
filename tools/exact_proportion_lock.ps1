param(
    [Parameter(Mandatory=$true)][string]$InputPath,
    [Parameter(Mandatory=$true)][string]$OutputPath,
    [double]$ChinPct = 0.42,          # Exact chin Y fraction of tight bbox height (0..1)
    [double]$HeadRelScale = 1.0,      # Relative head scale vs body (e.g. 0.76 to shrink oversized head)
    [double]$HeadXMinPct = 0.0,       # Left X fraction of bbox belonging to head (protects side weapons!)
    [double]$HeadXMaxPct = 1.0,       # Right X fraction of bbox belonging to head (protects side weapons!)
    [double]$NeckXPct = 0.50,         # Horizontal anchor of neck center (fraction of bbox width)
    [double]$TargetBodyPx = 62.0,     # Exact native pixels from ChinY (86) to FeetY (148) -> ALWAYS 62.0!
    [int]$CanvasSize = 160,
    [int]$FeetY = 148,
    [int]$Upscale = 3,
    [switch]$StripInteriorWhite,
    [switch]$StripPureWhitePockets
)

Add-Type -AssemblyName System.Drawing

$code = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

public static class ExactProportionLocker
{
    static Color[,] KeyWhiteBackground(Bitmap orig, bool stripInteriorWhite, bool stripPureWhitePockets)
    {
        int w = orig.Width, h = orig.Height;
        Color[,] px = new Color[w, h];
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
                px[x, y] = orig.GetPixel(x, y);

        bool hasTrans = (px[0, 0].A < 10 && px[w - 1, 0].A < 10 && px[0, h - 1].A < 10 && px[w - 1, h - 1].A < 10);
        if (!hasTrans)
        {
            bool[,] bg = new bool[w, h];
            Queue<int> q = new Queue<int>();
            Action<int, int> push = (sx, sy) =>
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
            for (int x = 0; x < w; x++) { push(x, 0); push(x, h - 1); }
            for (int y = 0; y < h; y++) { push(0, y); push(w - 1, y); }
            while (q.Count > 0)
            {
                int idx = q.Dequeue();
                int cx = idx % w, cy = idx / w;
                push(cx + 1, cy); push(cx - 1, cy); push(cx, cy + 1); push(cx, cy - 1);
            }
            for (int y = 0; y < h; y++)
                for (int x = 0; x < w; x++)
                    if (bg[x, y]) px[x, y] = Color.FromArgb(0, 0, 0, 0);

            if (stripInteriorWhite)
            {
                bool[,] vis = new bool[w, h];
                for (int y = 1; y < h - 1; y++)
                {
                    for (int x = 1; x < w - 1; x++)
                    {
                        if (vis[x, y] || px[x, y].A < 20) continue;
                        Color c0 = px[x, y];
                        int max0 = Math.Max(c0.R, Math.Max(c0.G, c0.B));
                        int min0 = Math.Min(c0.R, Math.Min(c0.G, c0.B));
                        if (c0.R >= 250 && c0.G >= 250 && c0.B >= 250 && (max0 - min0) <= 5)
                        {
                            List<int> comp = new List<int>();
                            Queue<int> cq = new Queue<int>();
                            vis[x, y] = true; cq.Enqueue(y * w + x);
                            int darkB = 0, totB = 0;
                            while (cq.Count > 0)
                            {
                                int id = cq.Dequeue(); comp.Add(id);
                                int cx = id % w, cy = id / w;
                                int[] dx = { 1, -1, 0, 0 }; int[] dy = { 0, 0, 1, -1 };
                                for (int k = 0; k < 4; k++)
                                {
                                    int nx = cx + dx[k], ny = cy + dy[k];
                                    if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
                                    Color nc = px[nx, ny];
                                    int nmax = Math.Max(nc.R, Math.Max(nc.G, nc.B));
                                    int nmin = Math.Min(nc.R, Math.Min(nc.G, nc.B));
                                    if (nc.A >= 20 && nc.R >= 248 && nc.G >= 248 && nc.B >= 248 && (nmax - nmin) <= 8)
                                    {
                                        if (!vis[nx, ny]) { vis[nx, ny] = true; cq.Enqueue(ny * w + nx); }
                                    }
                                    else if (nc.A >= 20)
                                    {
                                        totB++;
                                        if ((nc.R * 299 + nc.G * 587 + nc.B * 114) / 1000 < 95) darkB++;
                                    }
                                }
                            }
                            if (comp.Count >= 12 && (stripPureWhitePockets || (totB > 0 && ((double)darkB / totB) >= 0.55)))
                                foreach (int id in comp) px[id % w, id / w] = Color.FromArgb(0, 0, 0, 0);
                        }
                    }
                }
            }
        }

        // Defringe 2 passes
        for (int pass = 0; pass < 2; pass++)
        {
            List<int> clr = new List<int>();
            for (int y = 0; y < h; y++)
                for (int x = 0; x < w; x++)
                {
                    Color c = px[x, y];
                    if (c.A < 20) continue;
                    bool nearT = false;
                    for (int oy = -1; oy <= 1 && !nearT; oy++)
                        for (int ox = -1; ox <= 1 && !nearT; ox++)
                        {
                            int nx = x + ox, ny = y + oy;
                            if (nx < 0 || ny < 0 || nx >= w || ny >= h || px[nx, ny].A < 20) nearT = true;
                        }
                    if (nearT)
                    {
                        int maxC = Math.Max(c.R, Math.Max(c.G, c.B));
                        int minC = Math.Min(c.R, Math.Min(c.G, c.B));
                        if (c.A < 180 || (c.R >= 218 && c.G >= 218 && c.B >= 218 && (maxC - minC) <= 22))
                            clr.Add(y * w + x);
                    }
                }
            foreach (int id in clr) px[id % w, id / w] = Color.FromArgb(0, 0, 0, 0);
        }

        // Strip tiny specks < 16 px
        bool[,] v2 = new bool[w, h];
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                if (v2[x, y] || px[x, y].A < 128) continue;
                List<int> comp = new List<int>(); Queue<int> cq = new Queue<int>();
                v2[x, y] = true; cq.Enqueue(y * w + x);
                while (cq.Count > 0)
                {
                    int id = cq.Dequeue(); comp.Add(id);
                    int cx = id % w, cy = id / w;
                    for (int oy = -1; oy <= 1; oy++)
                        for (int ox = -1; ox <= 1; ox++)
                        {
                            int nx = cx + ox, ny = cy + oy;
                            if (nx >= 0 && ny >= 0 && nx < w && ny < h && !v2[nx, ny] && px[nx, ny].A >= 128)
                            { v2[nx, ny] = true; cq.Enqueue(ny * w + nx); }
                        }
                }
                if (comp.Count < 16)
                    foreach (int id in comp) px[id % w, id / w] = Color.FromArgb(0, 0, 0, 0);
            }

        return px;
    }

    public static void Process(
        string inputPath, string outputPath,
        double chinPct, double headRelScale,
        double headXMinPct, double headXMaxPct, double neckXPct,
        double targetBodyPx, int canvasSize, int feetY, int upscale,
        bool stripInteriorWhite, bool stripPureWhitePockets)
    {
        Color[,] srcPx;
        int w, h;
        using (Bitmap orig = new Bitmap(inputPath))
        {
            w = orig.Width; h = orig.Height;
            srcPx = KeyWhiteBackground(orig, stripInteriorWhite, stripPureWhitePockets);
        }

        // Tight opaque bbox
        int minX = w, minY = h, maxX = -1, maxY = -1;
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
                if (srcPx[x, y].A >= 128)
                {
                    if (x < minX) minX = x; if (x > maxX) maxX = x;
                    if (y < minY) minY = y; if (y > maxY) maxY = y;
                }
        int bw = maxX - minX + 1;
        int bh = maxY - minY + 1;

        int chinY = minY + (int)Math.Round(bh * chinPct);
        int headX0 = minX + (int)Math.Round(bw * headXMinPct);
        int headX1 = minX + (int)Math.Round(bw * headXMaxPct);
        double neckX = minX + bw * neckXPct;

        // Build clean RGBA working bitmap (w x h) with optional surgical head scaling
        Bitmap work = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        if (Math.Abs(headRelScale - 1.0) < 0.015)
        {
            for (int y = minY; y <= maxY; y++)
                for (int x = minX; x <= maxX; x++)
                    if (srcPx[x, y].A >= 128) work.SetPixel(x, y, srcPx[x, y]);
        }
        else
        {
            // Separate BODY (everything below chinY - overlap, PLUS anything outside headX0..headX1 like wrenches/bats/cameras!)
            // and HEAD (strictly inside headX0..headX1 and y <= chinY)
            int overlap = Math.Max(4, (int)Math.Round(bh * 0.012));
            Bitmap bodyBmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
            Bitmap headBmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);

            for (int y = minY; y <= maxY; y++)
            {
                for (int x = minX; x <= maxX; x++)
                {
                    Color c = srcPx[x, y];
                    if (c.A < 128) continue;
                    bool inHeadX = (x >= headX0 && x <= headX1);
                    bool inHeadY = (y <= chinY);
                    if (inHeadX && inHeadY)
                    {
                        headBmp.SetPixel(x, y, c);
                    }
                    else
                    {
                        bodyBmp.SetPixel(x, y, c);
                    }
                }
            }

            // Composite body untouched + head uniformly scaled around (neckX, chinY + overlap)
            using (Graphics gr = Graphics.FromImage(work))
            {
                gr.InterpolationMode = InterpolationMode.NearestNeighbor;
                gr.PixelOffsetMode = PixelOffsetMode.Half;
                gr.DrawImage(bodyBmp, 0, 0, w, h);

                // Scale head around pivot (neckX, chinY)
                int newW = (int)Math.Round(w * headRelScale);
                int newH = (int)Math.Round(h * headRelScale);
                int dx = (int)Math.Round(neckX - neckX * headRelScale);
                int dy = (int)Math.Round((chinY + overlap) - chinY * headRelScale);
                gr.DrawImage(headBmp, new Rectangle(dx, dy, newW, newH), new Rectangle(0, 0, w, h), GraphicsUnit.Pixel);
            }
            bodyBmp.Dispose();
            headBmp.Dispose();
        }

        // Read composed RGBA & recompute exact feet/body horizontal center of mass
        Color[,] compPx = new Color[w, h];
        int cMinX = w, cMinY = h, cMaxX = -1, cMaxY = -1;
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                Color c = work.GetPixel(x, y);
                compPx[x, y] = c;
                if (c.A >= 128)
                {
                    if (x < cMinX) cMinX = x; if (x > cMaxX) cMaxX = x;
                    if (y < cMinY) cMinY = y; if (y > cMaxY) cMaxY = y;
                }
            }
        work.Dispose();

        // EXACT BODY SCALE: locks (cMaxY - chinY) -> targetBodyPx (62.0 native px) so FeetY=148 & ChinY=86 EXACTLY!
        double bodySrcH = Math.Max(1.0, (double)(cMaxY - chinY));
        double scale = targetBodyPx / bodySrcH;

        int cropW = cMaxX - cMinX + 1;
        int cropH = cMaxY - cMinY + 1;
        int natW = Math.Max(1, (int)Math.Round(cropW * scale));
        int natH = Math.Max(1, (int)Math.Round(cropH * scale));

        // Center horizontally on NECK X so EVERY hero's head lands dead-center inside Kage's Blue Head Box!
        double relNeckX = (neckX - cMinX) * scale;
        int dstOffsetX = (canvasSize / 2) - (int)Math.Round(relNeckX);
        if (dstOffsetX < 2) dstOffsetX = 2;
        if (dstOffsetX + natW > canvasSize - 2) dstOffsetX = (canvasSize - 2) - natW;

        int dstOffsetY = feetY - natH + 1;
        if (dstOffsetY < 2) dstOffsetY = 2;

        // Crisp Dominant-Color & Outline-Preserving Resampler onto 160x160 native grid
        Color[,] nativeGrid = new Color[canvasSize, canvasSize];
        for (int y = 0; y < canvasSize; y++)
            for (int x = 0; x < canvasSize; x++)
                nativeGrid[x, y] = Color.FromArgb(0, 0, 0, 0);

        double invScale = 1.0 / scale;
        for (int ny = 0; ny < natH; ny++)
        {
            int iy0 = Math.Max(cMinY, (int)Math.Floor(cMinY + ny * invScale));
            int iy1 = Math.Min(cMaxY, (int)Math.Ceiling(cMinY + (ny + 1) * invScale) - 1);
            if (iy1 < iy0) iy1 = iy0;

            for (int nx = 0; nx < natW; nx++)
            {
                int ix0 = Math.Max(cMinX, (int)Math.Floor(cMinX + nx * invScale));
                int ix1 = Math.Min(cMaxX, (int)Math.Ceiling(cMinX + (nx + 1) * invScale) - 1);
                if (ix1 < ix0) ix1 = ix0;

                int total = 0, opaque = 0, darkCount = 0;
                List<Color> samples = new List<Color>();
                List<Color> darkSamples = new List<Color>();

                for (int sy = iy0; sy <= iy1; sy++)
                    for (int sx = ix0; sx <= ix1; sx++)
                    {
                        total++;
                        Color c = compPx[sx, sy];
                        if (c.A >= 128)
                        {
                            opaque++;
                            samples.Add(c);
                            if ((c.R * 299 + c.G * 587 + c.B * 114) / 1000 < 52)
                            { darkCount++; darkSamples.Add(c); }
                        }
                    }

                if (total == 0 || ((double)opaque / total) < 0.42) continue;
                List<Color> pool = (darkCount > 0 && ((double)darkCount / opaque) >= 0.36) ? darkSamples : samples;

                Dictionary<int, List<Color>> buckets = new Dictionary<int, List<Color>>();
                int bestKey = 0, bestCnt = 0;
                foreach (Color c in pool)
                {
                    int key = ((c.R >> 4) << 8) | ((c.G >> 4) << 4) | (c.B >> 4);
                    List<Color> list;
                    if (!buckets.TryGetValue(key, out list)) { list = new List<Color>(); buckets[key] = list; }
                    list.Add(c);
                    if (list.Count > bestCnt) { bestCnt = list.Count; bestKey = key; }
                }
                List<Color> win = buckets[bestKey];
                int rS = 0, gS = 0, bS = 0;
                foreach (Color c in win) { rS += c.R; gS += c.G; bS += c.B; }
                int tx = dstOffsetX + nx, ty = dstOffsetY + ny;
                if (tx >= 0 && tx < canvasSize && ty >= 0 && ty < canvasSize)
                    nativeGrid[tx, ty] = Color.FromArgb(255, rS / win.Count, gS / win.Count, bS / win.Count);
            }
        }

        // Upscale exact integer Nx Nearest-Neighbor
        int outSz = canvasSize * upscale;
        using (Bitmap outBmp = new Bitmap(outSz, outSz, PixelFormat.Format32bppArgb))
        {
            for (int y = 0; y < canvasSize; y++)
                for (int x = 0; x < canvasSize; x++)
                {
                    Color c = nativeGrid[x, y];
                    if (c.A == 0) continue;
                    int bx = x * upscale, by = y * upscale;
                    for (int oy = 0; oy < upscale; oy++)
                        for (int ox = 0; ox < upscale; ox++)
                            outBmp.SetPixel(bx + ox, by + oy, c);
                }
            outBmp.Save(outputPath, ImageFormat.Png);
        }
    }
}
"@

Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing
[ExactProportionLocker]::Process($InputPath, $OutputPath, $ChinPct, $HeadRelScale, $HeadXMinPct, $HeadXMaxPct, $NeckXPct, $TargetBodyPx, $CanvasSize, $FeetY, $Upscale, [bool]$StripInteriorWhite, [bool]$StripPureWhitePockets)
Write-Output "LOCKED: $OutputPath (chin=$ChinPct headRel=$HeadRelScale)"
