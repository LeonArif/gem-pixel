Add-Type -AssemblyName System.Drawing

$outDir = Join-Path (Get-Location) "Pixel\assets\ui"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$csharp = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class PixelUIGen
{
    static Color Hex(string h)
    {
        h = h.TrimStart('#');
        int r = Convert.ToInt32(h.Substring(0, 2), 16);
        int g = Convert.ToInt32(h.Substring(2, 2), 16);
        int b = Convert.ToInt32(h.Substring(4, 2), 16);
        return Color.FromArgb(255, r, g, b);
    }

    static Bitmap ScaleNearest(Bitmap src, int scale)
    {
        Bitmap dst = new Bitmap(src.Width * scale, src.Height * scale, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(dst))
        {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.SmoothingMode = SmoothingMode.None;
            g.DrawImage(src, 0, 0, dst.Width, dst.Height);
        }
        return dst;
    }

    static Bitmap Make9SliceFrame(string fillH, string outH, string inH, string hiH, string shH, string rivH, string rivHiH)
    {
        int S = 24;
        Bitmap bmp = new Bitmap(S, S, PixelFormat.Format32bppArgb);
        Color fill = Hex(fillH), bOut = Hex(outH), bIn = Hex(inH), hi = Hex(hiH), sh = Hex(shH);
        bool hasRiv = !string.IsNullOrEmpty(rivH);

        for (int y = 0; y < S; y++)
        {
            for (int x = 0; x < S; x++)
            {
                if ((x == 0 || x == S - 1) && (y == 0 || y == S - 1)) continue;
                if (x == 0 || x == S - 1 || y == 0 || y == S - 1) bmp.SetPixel(x, y, bOut);
                else if ((x == 1 || x == S - 2) && (y == 1 || y == S - 2)) bmp.SetPixel(x, y, bOut);
                else if (x == 1 || x == S - 2 || y == 1 || y == S - 2)
                {
                    if (y == 1) bmp.SetPixel(x, y, hi);
                    else if (y == S - 2) bmp.SetPixel(x, y, sh);
                    else bmp.SetPixel(x, y, bIn);
                }
                else if (y == 2 && x >= 2 && x <= S - 3) bmp.SetPixel(x, y, hasRiv ? bIn : hi);
                else if (y == S - 3 && x >= 2 && x <= S - 3) bmp.SetPixel(x, y, sh);
                else bmp.SetPixel(x, y, fill);
            }
        }
        if (hasRiv)
        {
            Color riv = Hex(rivH), rivHi = Hex(rivHiH);
            int[,] hiPts = { {2,2}, {S-3,2}, {2,S-3}, {S-3,S-3} };
            for (int i = 0; i < 4; i++) bmp.SetPixel(hiPts[i,0], hiPts[i,1], rivHi);
            int[,] rPts = { {3,2},{2,3},{S-4,2},{S-3,3},{3,S-3},{2,S-4},{S-4,S-3},{S-3,S-4} };
            for (int i = 0; i < 8; i++) bmp.SetPixel(rPts[i,0], rPts[i,1], riv);
        }
        return bmp;
    }

    static Bitmap Make9SliceBtn(string fillH, string topHiH, string botShH, string outH, string trimH)
    {
        int S = 24;
        Bitmap bmp = new Bitmap(S, S, PixelFormat.Format32bppArgb);
        Color fill = Hex(fillH), hi = Hex(topHiH), sh = Hex(botShH), bOut = Hex(outH), trim = Hex(trimH);
        Color shine = Color.FromArgb(255, Math.Min(255, (int)(fill.R * 1.14)), Math.Min(255, (int)(fill.G * 1.14)), Math.Min(255, (int)(fill.B * 1.14)));

        for (int y = 0; y < S; y++)
        {
            for (int x = 0; x < S; x++)
            {
                if ((x == 0 || x == S - 1) && (y == 0 || y == S - 1)) continue;
                if (x == 0 || x == S - 1 || y == 0 || y == S - 1) bmp.SetPixel(x, y, bOut);
                else if ((x == 1 || x == S - 2) && (y == 1 || y == S - 2)) bmp.SetPixel(x, y, bOut);
                else if (y == 1) bmp.SetPixel(x, y, hi);
                else if (y == S - 2 || y == S - 3) bmp.SetPixel(x, y, sh);
                else if (x == 1 || x == S - 2) bmp.SetPixel(x, y, trim);
                else if (y == 2) bmp.SetPixel(x, y, shine);
                else bmp.SetPixel(x, y, fill);
            }
        }
        return bmp;
    }

    static Bitmap MakeIcon(string[] rows, Dictionary<char, string> pal)
    {
        Bitmap bmp = new Bitmap(16, 16, PixelFormat.Format32bppArgb);
        for (int y = 0; y < rows.Length && y < 16; y++)
            for (int x = 0; x < rows[y].Length && x < 16; x++)
            {
                char ch = rows[y][x];
                if (ch != '.' && pal.ContainsKey(ch))
                    bmp.SetPixel(x, y, Hex(pal[ch]));
            }
        return bmp;
    }

    public static int GenerateAll(string outDir)
    {
        var items = new List<Tuple<string, Bitmap>>();

        // 9-Slice Frames & Buttons (24x24 -> 72x72 @ 3x)
        var frames = new Dictionary<string, Bitmap> {
            { "frame_modal.png", Make9SliceFrame("#121120", "#06050D", "#4A4278", "#7D6EC2", "#272145", "#D69B2E", "#FFE47A") },
            { "frame_panel.png", Make9SliceFrame("#19172B", "#080712", "#38345C", "#524C84", "#110F1E", null, null) },
            { "frame_gold.png",  Make9SliceFrame("#1F1826", "#0A060E", "#D4952A", "#FFE278", "#875210", "#F2B840", "#FFF4B8") },
            { "btn_dark.png",    Make9SliceBtn("#1E1D33", "#5B568A", "#100F1E", "#06050C", "#38355C") },
            { "btn_purple.png",  Make9SliceBtn("#7C3FD6", "#C292FF", "#4A1E8F", "#120724", "#9C63F2") },
            { "btn_gold.png",    Make9SliceBtn("#D9961E", "#FFE57A", "#8C5408", "#1F1003", "#F2BA3D") },
            { "btn_blue.png",    Make9SliceBtn("#2B74C9", "#82C8FF", "#17437D", "#071429", "#4E96E8") },
            { "btn_green.png",   Make9SliceBtn("#2B945E", "#7DF2B2", "#165937", "#061C11", "#45B87B") },
            { "btn_red.png",     Make9SliceBtn("#B83246", "#FF8296", "#6E1624", "#1F050A", "#DB5166") },
        };
        foreach (var kv in frames)
        {
            Bitmap up = ScaleNearest(kv.Value, 3);
            up.Save(Path.Combine(outDir, kv.Key), ImageFormat.Png);
            kv.Value.Dispose();
            items.Add(Tuple.Create(kv.Key, up));
        }

        // 18 Crisp 16x16 Pixel Icons (-> 64x64 @ 4x)
        var icons = new Dictionary<string, Bitmap> {
            { "icon_pyro.png", MakeIcon(new[] {
                ".......O........","......ORO.......",".....ORRO.......",".....ORYRO..O...",
                "....ORRYRROORO..","....ORYYYRRYRO..","...ORRYWWYYRRO..","...ORYWWWWYRRO..",
                "..ORRYWWWWYRRO..","..ORYWWWWWWYRO..","..ORRYWWWWYRRO..","...ORYYYYYYRO...",
                "...ORRRRRRRRO...","....ORRRRRRO....",".....OOOOOO.....","................"
            }, new Dictionary<char,string>{{'O',"#1C0808"},{'R',"#E8432E"},{'Y',"#FFB938"},{'W',"#FFF3B0"}}) },

            { "icon_hydro.png", MakeIcon(new[] {
                ".......O........","......OBO.......",".....OBBBO......",".....OBCBO......",
                "....OBBCBB0.....","....OBWCCBO.....","...OBWCCCBB0....","...OBWCCCCBO....",
                "..OBWWCCCCBBO...","..OBWCCCCCCBO...","..OBBCCCCCCBO...","..OBBCCCCCBB0...",
                "...OBBBBBBB0....","....OBBBBBO.....",".....OOOOO......","................"
            }, new Dictionary<char,string>{{'O',"#071426"},{'0',"#071426"},{'B',"#227CE0"},{'C',"#5CE1FF"},{'W',"#E6FCFF"}}) },

            { "icon_bio.png", MakeIcon(new[] {
                "..........OOOO..","........OOGGGO..",".......OGLLGGO..","......OGLLLGGO..",
                ".....OGLLWLGGO..","....OGLLWLGGGO..","...OGGLWLLGGGO..","...OGGWLLGGGGO..",
                "..OGGLLGGGGGO...","..OGGGGGGGGGO...","...OGGGGGGOO....","...OGGGGOO......",
                "..OGGOOO........","..OGO...........",".OO.............","................"
            }, new Dictionary<char,string>{{'O',"#071F10"},{'G',"#28B860"},{'L',"#6EF28E"},{'W',"#D9FFE0"}}) },

            { "icon_astral.png", MakeIcon(new[] {
                ".......O........","......OYO.......","......OYO.......",".....OYWYO......",
                ".....OYWYO......","...OOYWWYOO.....","..OYYYWWYYYO....",".OYYWWWWWWYYO...",
                "..OYYYWWYYYO....","...OOYWWYOO.....",".....OYWYO......",".....OYWYO......",
                "......OYO.......","......OYO.......",".......O........","................"
            }, new Dictionary<char,string>{{'O',"#241605"},{'Y',"#F5B82E"},{'W',"#FFF8C4"}}) },

            { "icon_umbra.png", MakeIcon(new[] {
                ".....OOOOO......","...OOPPPPPOO....","..OPPLLLPPPO....",".OPPLLLPPOOO....",
                ".OPLLLPO........","OPLLLPO.........","OPLLPPO.........","OPLLPPO.........",
                "OPLLLPO.........","OPLLLPO....O....",".OPLLLPO..OMO...",".OPPLLLPOOO.....",
                "..OPPLLLPPPO....","...OOPPPPPOO....",".....OOOOO......","................"
            }, new Dictionary<char,string>{{'O',"#0E051A"},{'P',"#7C3AED"},{'L',"#C88AFF"},{'M',"#F0D4FF"}}) },

            { "icon_gold.png", MakeIcon(new[] {
                ".....OOOOOO.....","...OOYYYYYYOO...","..OYYWWWWWWYYO..",".OYYWYYYYYYDYYO.",
                ".OYWYDDDDDDYDYO.","OYWYYDYWWYDYDYO.","OYWYYDYWWYDYDYO.","OYWYYDYWWYDYDYO.",
                "OYWYYDYWWYDYDYO.","OYWYYDYWWYDYDYO.",".OYWYDDDDDDYDYO.",".OYYDYYYYYYDYYO.",
                "..OYYDDDDDDYYO..","...OOYYYYYYOO...",".....OOOOOO.....","................"
            }, new Dictionary<char,string>{{'O',"#241404"},{'Y',"#F7BC31"},{'W',"#FFF2A6"},{'D',"#B56E10"}}) },

            { "icon_gems.png", MakeIcon(new[] {
                ".......OO.......","......OCCO......",".....OCWWCO.....","....OCWCCWCO....",
                "...OCWWCCCWCO...","..OCWWCCCCCBCO..",".OCWWCCCCCCBBCO.",".OCWCCCCCCCCBCO.",
                "..OCBCCCCCCBCO..","...OCBCCCCBCO...","....OCBCCBCO....",".....OCBBCO.....",
                "......OCCO......",".......OO.......","................","................"
            }, new Dictionary<char,string>{{'O',"#071A2B"},{'C',"#4EE2FF"},{'W',"#E3FCFF"},{'B',"#1F8AE6"}}) },

            { "icon_ink.png", MakeIcon(new[] {
                "......OOOO......",".....OCCCCO.....","......OSSO......","......OSSO......",
                ".....OSSSSO.....","....OSPPPPSO....","...OSPLLLPPSO...","..OSPLWLLPPPSO..",
                "..OSPLLLLPPPSO..","..OSPLLLLPPPSO..","..OSPPPPPPPPSO..","..OSDDDDDDDDSO..",
                "...OSSDDDDSSO...","....OOOOOOOO....","................","................"
            }, new Dictionary<char,string>{{'O',"#12071F"},{'C',"#C48A47"},{'S',"#9AA4C4"},{'P',"#8F42F5"},{'L',"#CE8FFF"},{'W',"#F5E3FF"},{'D',"#531C9E"}}) },

            { "icon_books.png", MakeIcon(new[] {
                "....OOOOOOOOO...","...OOBBBBBBBBO..","..OBBWWWWWWWBO..","..OBBGGGGGGGBO..",
                "..OBBGBBBBBGBO..","..OBBGBYYYBGBO..","..OBBGBYYYBGBO..","..OBBGBBBBBGBO..",
                "..OBBGGGGGGGBO..","..OBBBBBBBBBBO..","..OBBWWWWWWWBO..","..OBBWWWWWWWBO..",
                "...OOBBBBBBBBO..","....OOOOOOOOO...","................","................"
            }, new Dictionary<char,string>{{'O',"#0E0B1A"},{'B',"#3668C9"},{'W',"#F2EDE1"},{'G',"#69A3FF"},{'Y',"#FFD24C"}}) },

            { "icon_slot1.png", MakeIcon(new[] {
                ".....OOOOOO.....","....OPPPPPPO....","....OPWWWWPO....","....OPWRRWPO....",
                "....OPWRRWPO....","....OPWWRWPO....","....OPWRRWPO....","....OPWRWWPO....",
                "....OPWRRWPO....","....OPWWRWPO....","....OPWRRWPO....","....OPWWWWPO....",
                "....OPPPPPPO....",".....OOOOOO.....","................","................"
            }, new Dictionary<char,string>{{'O',"#1A0D0A"},{'P',"#D9B98B"},{'W',"#F5E8CE"},{'R',"#D93240"}}) },

            { "icon_slot2.png", MakeIcon(new[] {
                "....OOO..OOO....","...OCCC..CCCO...","..OCCWWCCWWCCO..",".OCCWWWWWWWWCCO.",
                ".OCCWWWWWWWWCCO.","..OOCWWWWWWCOO..","...OCWWGGWWCO...","...OCWWGGWWCO...",
                "...OCWWWWWWCO...","...OCWWWWWWCO...","...OCWDDDDWCO...","...OCCCCCCCCO...",
                "....OOOOOOOO....","................","................","................"
            }, new Dictionary<char,string>{{'O',"#0A101E"},{'C',"#4A6294"},{'W',"#7E9ED6"},{'G',"#FFD24C"},{'D',"#2D3D63"}}) },

            { "icon_slot3.png", MakeIcon(new[] {
                "................","..OOOOOOOOOOOO..",".OCCCCCCCCCCCCO.",".OCDDDDDDDDDDCO.",
                ".OCDOOCCCCOODCO.",".OCDOWCGGCOWDCO.",".OCDOOCCCCOODCO.",".OCDDDDDDDDDDCO.",
                ".OCDDWWWWWWDDCO.",".OCDDWWWWWWDDCO.",".OCCCCCCCCCCCCO.","..OOOOOOOOOOOO..",
                "................","................","................","................"
            }, new Dictionary<char,string>{{'O',"#0B0A14"},{'C',"#676094"},{'D',"#26233D"},{'W',"#D6DCFF"},{'G',"#FF5E8A"}}) },

            { "icon_slot4.png", MakeIcon(new[] {
                "......OOOO......","....OOGGGGOO....","...OGGCCCCGGO...","..OGCCWWWWCCGO..",
                ".OGCCWPPPPWCCGO.",".OGCWPPWWPPWCGO.",".OGCWPPWWPPWCGO.",".OGCCWPPPPWCCGO.",
                "..OGCCWWWWCCGO..","...OGGCCCCGGO...","....OOGGGGOO....","......OOOO......",
                "................","................","................","................"
            }, new Dictionary<char,string>{{'O',"#120724"},{'G',"#FFB938"},{'C',"#A65CFF"},{'W',"#F5D9FF"},{'P',"#6826C4"}}) },

            { "icon_units.png", MakeIcon(new[] {
                "...........OOO..","..........OWWO..",".........OWWWO..","........OWWWO...",
                ".......OWWWO....","......OWWWO.....",".....OWWWO......","....OWWWO.......",
                "..OOWWWO........",".OGGGWO.........","..OOGGO.........","..OOBGGO........",
                ".OOBB.OO........",".OBO............","..O.............","................"
            }, new Dictionary<char,string>{{'O',"#0A0D18"},{'W',"#DCEBFF"},{'G',"#FFD24C"},{'B',"#6685C4"}}) },

            { "icon_relics.png", MakeIcon(new[] {
                "......OOOO......",".....OGGGGO.....","....OGYYYYGO....","....OGYWWYGO....",
                "...OOGYWWYGOO...","..OGGYYWWYYGGO..","..OGYWWWWWWYGO..","..OGYWWCCWWYGO..",
                "..OGYWWWWWWYGO..","..OGGYYYYYYGGO..","...OOGGGGGGOO...",".....OOOOOO.....",
                "................","................","................","................"
            }, new Dictionary<char,string>{{'O',"#1F1205"},{'G',"#C7821A"},{'Y',"#FFD447"},{'W',"#FFF4B8"},{'C',"#5CE1FF"}}) },

            { "icon_gacha.png", MakeIcon(new[] {
                ".......OO.......","......OPPO......",".....OPWWPO.....",".....OPWWPO.....",
                "...OOPPWWPPOO...","..OPPPPWWPPPPO..",".OPPWWWWWWWWPPO.",".OPPWWWWWWWWPPO.",
                "..OPPPPWWPPPPO..","...OOPPWWPPOO...",".....OPWWPO.....",".....OPWWPO.....",
                "......OPPO......",".......OO.......","................","................"
            }, new Dictionary<char,string>{{'O',"#170726"},{'P',"#C26BFF"},{'W',"#FFF099"}}) },

            { "icon_stages.png", MakeIcon(new[] {
                "................",".OOOO..OOOOO....","OGGGGOOYYYYYO...","OGGGGGYYYYYYYO..",
                "OGGLLGYYRRYYYO..","OGGLLGYYRRYYYO..","OGGGGGYYYYYYYO..","OGGGGOOYYYYYO...",
                "OGGGGOOYYYYYO...","OGGGGGYYYYYYYO..","OGGGGOOYYYYYO...",".OOOO..OOOOO....",
                "................","................","................","................"
            }, new Dictionary<char,string>{{'O',"#0B1712"},{'G',"#36B87A"},{'L',"#85F5B8"},{'Y',"#E8CE8E"},{'R',"#E84343"}}) },

            { "icon_market.png", MakeIcon(new[] {
                "......OOOO......",".....OGGGGO.....","....OGOOOOOG....","...OYYYYYYYYO...",
                "..OYYWWWWWWYYO..","..OYWYYYYYYWYO..","..OYYYGYYGYYYO..","..OYYYGGGGYYYO..",
                "..OYYYGYYGYYYO..","..OYYYYYYYYYYO..","..OYYDDDDDDYYO..","...OYYYYYYYYO...",
                "....OOOOOOOO....","................","................","................"
            }, new Dictionary<char,string>{{'O',"#1F1105"},{'G',"#B5651D"},{'Y',"#F0A83C"},{'W',"#FFE49E"},{'D',"#A85E14"}}) },
        };

        foreach (var kv in icons)
        {
            Bitmap up = ScaleNearest(kv.Value, 4);
            up.Save(Path.Combine(outDir, kv.Key), ImageFormat.Png);
            kv.Value.Dispose();
            items.Add(Tuple.Create(kv.Key, up));
        }

        // Build Contact Sheet for visual inspection
        int cols = 9, cell = 90;
        int rows = (items.Count + cols - 1) / cols;
        using (Bitmap sheet = new Bitmap(cols * cell, rows * cell, PixelFormat.Format32bppArgb))
        using (Graphics g = Graphics.FromImage(sheet))
        {
            g.Clear(Color.FromArgb(255, 18, 17, 30));
            for (int i = 0; i < items.Count; i++)
            {
                Bitmap b = items[i].Item2;
                int x = (i % cols) * cell + (cell - b.Width) / 2;
                int y = (i / cols) * cell + (cell - b.Height) / 2;
                g.DrawImage(b, x, y);
                b.Dispose();
            }
            sheet.Save(Path.Combine(outDir, "_contact_sheet.png"), ImageFormat.Png);
        }
        return items.Count;
    }
}
"@

Add-Type -TypeDefinition $csharp -ReferencedAssemblies System.Drawing
$count = [PixelUIGen]::GenerateAll($outDir)
Write-Output "Generated $count 16-bit Pixel UI assets in $outDir"
