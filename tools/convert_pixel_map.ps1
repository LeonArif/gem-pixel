# Pixel Art Map Converter — Locked Template #1 (208x117, 28 colors, crisp 16-bit 1:1 Chibi parity)
# Usage: .\convert_pixel_map.ps1 -InputPath "path\to\raw_map.jpg" -OutputPath "path\to\map_pixel.png"
param(
    [Parameter(Mandatory=$true)][string]$InputPath,
    [Parameter(Mandatory=$true)][string]$OutputPath,
    [int]$TargetW = 320,
    [int]$TargetH = 180,
    [int]$ScaleUp = 3,
    [int]$PaletteSize = 48,
    [double]$DitherStrength = 2.0
)

Add-Type -AssemblyName System.Drawing

if (-not ("CrispPixelMapTool" -as [type])) {
    $code = @"
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

public class CrispPixelMapTool {
    static readonly int[,] Bayer4 = {
        { 0,  8,  2, 10 },
        { 12, 4, 14,  6 },
        { 3, 11,  1,  9 },
        { 15, 7, 13,  5 }
    };

    static byte ClampByte(double v) {
        if (v < 0) return 0;
        if (v > 255) return 255;
        return (byte)Math.Round(v);
    }

    public static void Convert(string srcPath, string outPath, int targetW, int targetH, int scaleUp, int paletteSize, double ditherStrength) {
        using (Bitmap orig = new Bitmap(srcPath))
        using (Bitmap small = new Bitmap(targetW, targetH, PixelFormat.Format24bppRgb)) {
            using (Graphics g = Graphics.FromImage(small)) {
                g.InterpolationMode = InterpolationMode.HighQualityBilinear;
                g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                g.DrawImage(orig, 0, 0, targetW, targetH);
            }

            int n = targetW * targetH;
            double[] rRaw = new double[n];
            double[] gRaw = new double[n];
            double[] bRaw = new double[n];

            for (int y = 0; y < targetH; y++) {
                for (int x = 0; x < targetW; x++) {
                    Color c = small.GetPixel(x, y);
                    int idx = y * targetW + x;
                    rRaw[idx] = c.R; gRaw[idx] = c.G; bRaw[idx] = c.B;
                }
            }

            double[] rArr = new double[n];
            double[] gArr = new double[n];
            double[] bArr = new double[n];

            for (int y = 0; y < targetH; y++) {
                for (int x = 0; x < targetW; x++) {
                    int idx = y * targetW + x;
                    double r = rRaw[idx], g = gRaw[idx], b = bRaw[idx];
                    if (x > 0 && x < targetW - 1 && y > 0 && y < targetH - 1) {
                        double avgR = (rRaw[idx - 1] + rRaw[idx + 1] + rRaw[idx - targetW] + rRaw[idx + targetW]) * 0.25;
                        double avgG = (gRaw[idx - 1] + gRaw[idx + 1] + gRaw[idx - targetW] + gRaw[idx + targetW]) * 0.25;
                        double avgB = (bRaw[idx - 1] + bRaw[idx + 1] + bRaw[idx - targetW] + bRaw[idx + targetW]) * 0.25;
                        r = r + (r - avgR) * 0.65;
                        g = g + (g - avgG) * 0.65;
                        b = b + (b - avgB) * 0.65;
                    }
                    r = ((r / 255.0 - 0.35) * 1.18 + 0.35) * 255.0;
                    g = ((g / 255.0 - 0.35) * 1.18 + 0.35) * 255.0;
                    b = ((b / 255.0 - 0.35) * 1.18 + 0.35) * 255.0;
                    double lum = 0.299 * r + 0.587 * g + 0.114 * b;
                    r = lum + (r - lum) * 1.24;
                    g = lum + (g - lum) * 1.24;
                    b = lum + (b - lum) * 1.24;
                    rArr[idx] = Math.Max(0, Math.Min(255, r));
                    gArr[idx] = Math.Max(0, Math.Min(255, g));
                    bArr[idx] = Math.Max(0, Math.Min(255, b));
                }
            }

            double[,] centers = new double[paletteSize, 3];
            for (int k = 0; k < paletteSize; k++) {
                int pick = (int)((long)k * n / paletteSize);
                centers[k, 0] = rArr[pick];
                centers[k, 1] = gArr[pick];
                centers[k, 2] = bArr[pick];
            }

            for (int iter = 0; iter < 14; iter++) {
                double[,] sum = new double[paletteSize, 3];
                int[] cnt = new int[paletteSize];
                for (int i = 0; i < n; i++) {
                    double r = rArr[i], g = gArr[i], b = bArr[i];
                    int best = 0;
                    double bestDist = double.MaxValue;
                    for (int k = 0; k < paletteSize; k++) {
                        double dr = r - centers[k, 0];
                        double dg = g - centers[k, 1];
                        double db = b - centers[k, 2];
                        double d = dr * dr * 0.30 + dg * dg * 0.59 + db * db * 0.11;
                        if (d < bestDist) { bestDist = d; best = k; }
                    }
                    sum[best, 0] += r; sum[best, 1] += g; sum[best, 2] += b;
                    cnt[best]++;
                }
                for (int k = 0; k < paletteSize; k++) {
                    if (cnt[k] > 0) {
                        centers[k, 0] = sum[k, 0] / cnt[k];
                        centers[k, 1] = sum[k, 1] / cnt[k];
                        centers[k, 2] = sum[k, 2] / cnt[k];
                    }
                }
            }

            for (int y = 0; y < targetH; y++) {
                for (int x = 0; x < targetW; x++) {
                    int idx = y * targetW + x;
                    double bayer = (Bayer4[y & 3, x & 3] / 16.0 - 0.5) * ditherStrength;
                    double r = rArr[idx] + bayer;
                    double g = gArr[idx] + bayer;
                    double b = bArr[idx] + bayer;

                    int best = 0;
                    double bestDist = double.MaxValue;
                    for (int k = 0; k < paletteSize; k++) {
                        double dr = r - centers[k, 0];
                        double dg = g - centers[k, 1];
                        double db = b - centers[k, 2];
                        double d = dr * dr * 0.30 + dg * dg * 0.59 + db * db * 0.11;
                        if (d < bestDist) { bestDist = d; best = k; }
                    }
                    small.SetPixel(x, y, Color.FromArgb(
                        ClampByte(centers[best, 0]),
                        ClampByte(centers[best, 1]),
                        ClampByte(centers[best, 2])
                    ));
                }
            }

            using (Bitmap finalBmp = new Bitmap(targetW * scaleUp, targetH * scaleUp, PixelFormat.Format24bppRgb)) {
                using (Graphics g = Graphics.FromImage(finalBmp)) {
                    g.InterpolationMode = InterpolationMode.NearestNeighbor;
                    g.PixelOffsetMode = PixelOffsetMode.Half;
                    g.DrawImage(small, 0, 0, targetW * scaleUp, targetH * scaleUp);
                }
                finalBmp.Save(outPath, ImageFormat.Png);
            }
        }
    }
}
"@
    Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing
}

[CrispPixelMapTool]::Convert($InputPath, $OutputPath, $TargetW, $TargetH, $ScaleUp, $PaletteSize, $DitherStrength)
Write-Output "Converted to $OutputPath ($($TargetW)x$($TargetH) -> $($TargetW*$ScaleUp)x$($TargetH*$ScaleUp), $PaletteSize colors)"
