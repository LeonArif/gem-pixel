param(
    [Parameter(Mandatory=$true)][string]$ColorPath,
    [string]$IdPath = "",
    [Parameter(Mandatory=$true)][string]$OutputPath,
    [int]$Upscale = 4,
    [double]$OuterDarken = 0.20,
    [double]$InnerDarken = 0.42
)

Add-Type -AssemblyName System.Drawing

$code = @"
using System;
using System.Drawing;
using System.Drawing.Imaging;

public static class PixelOutlinePostV2 {
    static int ColorDist(Color a, Color b) {
        return Math.Abs(a.R - b.R) + Math.Abs(a.G - b.G) + Math.Abs(a.B - b.B);
    }

    public static void Process(string colorPath, string idPath, string outPath, int upscale, double outerDarken, double innerDarken) {
        using (Bitmap src = new Bitmap(colorPath)) {
            int w = src.Width;
            int h = src.Height;
            Color[,] px = new Color[w, h];
            for (int y = 0; y < h; y++)
                for (int x = 0; x < w; x++) {
                    Color c = src.GetPixel(x, y);
                    px[x, y] = (c.A >= 128) ? Color.FromArgb(255, c.R, c.G, c.B) : Color.FromArgb(0, 0, 0, 0);
                }

            Color[,] idPx = null;
            if (!string.IsNullOrEmpty(idPath) && System.IO.File.Exists(idPath)) {
                using (Bitmap idBmp = new Bitmap(idPath)) {
                    idPx = new Color[w, h];
                    for (int y = 0; y < h; y++)
                        for (int x = 0; x < w; x++)
                            idPx[x, y] = idBmp.GetPixel(x, y);
                }
            }

            Color[,] outGrid = new Color[w, h];
            for (int y = 0; y < h; y++)
                for (int x = 0; x < w; x++)
                    outGrid[x, y] = px[x, y];

            // 1. Internal 1px part-boundary crease lines (using exact Part-ID pass: right/bottom 1-sided so lines stay crisp 1px, never 2px thick!)
            if (idPx != null) {
                for (int y = 0; y < h - 1; y++) {
                    for (int x = 0; x < w - 1; x++) {
                        if (px[x, y].A < 128) continue;
                        Color id0 = idPx[x, y];
                        // Skip glowing emissive / eye detail parts (marked with pure green channel > 240 in ID pass)
                        if (id0.G > 240 && id0.R < 20 && id0.B < 20) continue;

                        bool diffRight = (px[x + 1, y].A >= 128) && (ColorDist(id0, idPx[x + 1, y]) > 24);
                        bool diffDown  = (px[x, y + 1].A >= 128) && (ColorDist(id0, idPx[x, y + 1]) > 24);
                        if (diffRight || diffDown) {
                            Color c = px[x, y];
                            // Don't darken bright eye pixels or glowing aura pixels
                            int rr = Math.Max(14, (int)(c.R * innerDarken));
                            int gg = Math.Max(12, (int)(c.G * innerDarken));
                            int bb = Math.Max(22, (int)(c.B * innerDarken + 8));
                            outGrid[x, y] = Color.FromArgb(255, Math.Min(255, rr), Math.Min(255, gg), Math.Min(255, bb));
                        }
                    }
                }
            }

            // 2. Deterministic 1px tinted dark OUTER silhouette outline
            int[] dx = { 1, -1, 0, 0 };
            int[] dy = { 0, 0, 1, -1 };
            for (int y = 0; y < h; y++) {
                for (int x = 0; x < w; x++) {
                    if (px[x, y].A >= 128) continue;
                    int rSum = 0, gSum = 0, bSum = 0, cnt = 0;
                    for (int k = 0; k < 4; k++) {
                        int nx = x + dx[k], ny = y + dy[k];
                        if (nx >= 0 && ny >= 0 && nx < w && ny < h && px[nx, ny].A >= 128) {
                            rSum += px[nx, ny].R;
                            gSum += px[nx, ny].G;
                            bSum += px[nx, ny].B;
                            cnt++;
                        }
                    }
                    if (cnt > 0) {
                        int rr = Math.Max(12, (int)((rSum / cnt) * outerDarken));
                        int gg = Math.Max(10, (int)((gSum / cnt) * outerDarken));
                        int bb = Math.Max(18, (int)((bSum / cnt) * outerDarken + 8));
                        outGrid[x, y] = Color.FromArgb(255, Math.Min(255, rr), Math.Min(255, gg), Math.Min(255, bb));
                    }
                }
            }

            // 3. Integer Nx Nearest-Neighbor upscale
            using (Bitmap dst = new Bitmap(w * upscale, h * upscale, PixelFormat.Format32bppArgb)) {
                for (int y = 0; y < h; y++) {
                    for (int x = 0; x < w; x++) {
                        Color c = outGrid[x, y];
                        if (c.A == 0) continue;
                        int bx = x * upscale, by = y * upscale;
                        for (int oy = 0; oy < upscale; oy++)
                            for (int ox = 0; ox < upscale; ox++)
                                dst.SetPixel(bx + ox, by + oy, c);
                    }
                }
                dst.Save(outPath, ImageFormat.Png);
            }
        }
    }
}
"@

Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing
[PixelOutlinePostV2]::Process($ColorPath, $IdPath, $OutputPath, $Upscale, $OuterDarken, $InnerDarken)
Write-Output "OUTLINED_V2: $OutputPath"
