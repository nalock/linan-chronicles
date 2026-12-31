param(
    [Parameter(Mandatory=$true)][string]$FrontPath,
    [Parameter(Mandatory=$true)][string]$BackPath,
    [Parameter(Mandatory=$true)][string]$RightPath,
    [Parameter(Mandatory=$true)][string]$OutputPath,
    [string]$PreviewPath = "",
    [int]$TargetHeight = 222,
    [int]$MaxWidth = 242,
    [int]$BgTolerance = 26,
    [double]$SharpenAmount = 0.28
)

$ErrorActionPreference = "Stop"

$csCode = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class WalkSheetBuilder
{
    private struct FrameCrop
    {
        public Bitmap Bmp;
        public int SrcW;
        public int SrcH;
        public double CenterXRatio; // center of mass X inside crop
    }

    public static void Build(
        string frontPath,
        string backPath,
        string rightPath,
        string outputPath,
        string previewPath,
        int targetHeight,
        int maxWidth,
        int bgTol,
        double sharpenAmount)
    {
        string[] paths = new string[] { frontPath, backPath, rightPath };
        string[] names = new string[] { "Front", "Back", "Right" };

        Bitmap sheet = new Bitmap(1024, 1024, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(sheet))
        {
            g.Clear(Color.Transparent);
            g.CompositingMode = CompositingMode.SourceOver;
            g.CompositingQuality = CompositingQuality.HighQuality;
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.SmoothingMode = SmoothingMode.HighQuality;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;

            Bitmap[] rightCells = new Bitmap[4];

            for (int row = 0; row < 3; row++)
            {
                using (Bitmap raw = new Bitmap(paths[row]))
                using (Bitmap clean = RemoveBackgroundFloodFill(raw, bgTol))
                {
                    List<FrameCrop> frames = ExtractFourFrames(clean, names[row]);

                    // Measure standing height from col 0 and col 2 (fallback to median of all 4)
                    double h0 = frames[0].SrcH;
                    double h2 = frames[2].SrcH;
                    double refH = (h0 + h2) * 0.5;
                    if (Math.Abs(h0 - h2) > Math.Max(h0, h2) * 0.12)
                    {
                        double[] hs = new double[] { frames[0].SrcH, frames[1].SrcH, frames[2].SrcH, frames[3].SrcH };
                        Array.Sort(hs);
                        refH = (hs[1] + hs[2]) * 0.5;
                    }

                    double scale = targetHeight / Math.Max(1.0, refH);

                    // Ensure widest frame fits within maxWidth
                    int maxSrcW = 0;
                    foreach (var f in frames) if (f.SrcW > maxSrcW) maxSrcW = f.SrcW;
                    if (maxSrcW * scale > maxWidth)
                    {
                        scale = maxWidth / (double)maxSrcW;
                    }

                    Console.WriteLine(string.Format("[{0}] refH={1:F1}, scale={2:F4}, maxSrcW={3}", names[row], refH, scale, maxSrcW));

                    for (int col = 0; col < 4; col++)
                    {
                        var f = frames[col];
                        int dstW = Math.Max(1, (int)Math.Round(f.SrcW * scale));
                        int dstH = Math.Max(1, (int)Math.Round(f.SrcH * scale));
                        if (dstW > 252) dstW = 252;
                        if (dstH > 246) dstH = 246;

                        Bitmap cell = new Bitmap(256, 256, PixelFormat.Format32bppArgb);
                        using (Bitmap resized = ResizeBitmap(f.Bmp, dstW, dstH))
                        using (Bitmap sharp = sharpenAmount > 0.01 ? UnsharpMask(resized, sharpenAmount) : (Bitmap)resized.Clone())
                        using (Graphics cg = Graphics.FromImage(cell))
                        {
                            cg.Clear(Color.Transparent);
                            cg.CompositingMode = CompositingMode.SourceOver;
                            // Baseline matches emperor_pixel_sheet.png:
                            // Standing frames (col 0,2): bottom at y=245 (margin 10)
                            // Stride frames (col 1,3): bottom at y=247 (margin 8)
                            int bottomY = (col == 1 || col == 3) ? 247 : 245;
                            int drawY = bottomY - dstH + 1;
                            if (drawY < 4) drawY = 4;

                            // Center horizontally
                            int drawX = (256 - dstW) / 2;
                            cg.DrawImage(sharp, drawX, drawY, dstW, dstH);
                        }

                        g.DrawImageUnscaled(cell, col * 256, row * 256);

                        if (row == 2)
                        {
                            rightCells[col] = cell;
                        }
                        else
                        {
                            cell.Dispose();
                        }
                        f.Bmp.Dispose();
                    }
                }
            }

            // Row 3 = exact horizontal mirror of Row 2 (Right -> Left)
            for (int col = 0; col < 4; col++)
            {
                Bitmap leftCell = (Bitmap)rightCells[col].Clone();
                leftCell.RotateFlip(RotateFlipType.RotateNoneFlipX);
                g.DrawImageUnscaled(leftCell, col * 256, 3 * 256);
                leftCell.Dispose();
                rightCells[col].Dispose();
            }
        }

        string outDir = System.IO.Path.GetDirectoryName(outputPath);
        if (!string.IsNullOrEmpty(outDir)) System.IO.Directory.CreateDirectory(outDir);
        sheet.Save(outputPath, ImageFormat.Png);

        // Print QA metrics per cell
        PrintMetrics(sheet);

        if (!string.IsNullOrEmpty(previewPath))
        {
            string prevDir = System.IO.Path.GetDirectoryName(previewPath);
            if (!string.IsNullOrEmpty(prevDir)) System.IO.Directory.CreateDirectory(prevDir);
            SaveCheckerPreview(sheet, previewPath);
        }

        sheet.Dispose();
    }

    private static Bitmap RemoveBackgroundFloodFill(Bitmap src, int tol)
    {
        int w = src.Width;
        int h = src.Height;
        Bitmap dst = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(dst))
        {
            g.DrawImage(src, 0, 0, w, h);
        }

        BitmapData bd = dst.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
        int bytes = Math.Abs(bd.Stride) * h;
        byte[] buf = new byte[bytes];
        Marshal.Copy(bd.Scan0, buf, 0, bytes);
        int stride = bd.Stride;

        // Estimate background color from the 4 corners (median/average)
        int[] sampleX = new int[] { 2, w - 3, 2, w - 3, w / 2, w / 2 };
        int[] sampleY = new int[] { 2, 2, h - 3, h - 3, 2, h - 3 };
        double bgR = 0, bgG = 0, bgB = 0;
        for (int i = 0; i < sampleX.Length; i++)
        {
            int idx = sampleY[i] * stride + sampleX[i] * 4;
            bgB += buf[idx];
            bgG += buf[idx + 1];
            bgR += buf[idx + 2];
        }
        bgR /= sampleX.Length; bgG /= sampleX.Length; bgB /= sampleX.Length;

        bool[] isBg = new bool[w * h];
        bool[] visited = new bool[w * h];
        Queue<int> q = new Queue<int>();

        Func<int, int, double> distToBg = (x, y) =>
        {
            int idx = y * stride + x * 4;
            byte a = buf[idx + 3];
            if (a < 20) return 0.0;
            double db = buf[idx] - bgB;
            double dg = buf[idx + 1] - bgG;
            double dr = buf[idx + 2] - bgR;
            // Also check low saturation near-white
            double maxC = Math.Max(buf[idx], Math.Max(buf[idx + 1], buf[idx + 2]));
            double minC = Math.Min(buf[idx], Math.Min(buf[idx + 1], buf[idx + 2]));
            double sat = maxC - minC;
            double d = Math.Sqrt(dr * dr + dg * dg + db * db);
            if (bgR > 235 && bgG > 235 && bgB > 235 && maxC > 225 && sat < 24)
            {
                return Math.Min(d, (255.0 - minC) * 0.9);
            }
            return d;
        };

        // Seed border pixels
        for (int x = 0; x < w; x++)
        {
            int[] ys = new int[] { 0, h - 1 };
            foreach (int y in ys)
            {
                int p = y * w + x;
                if (!visited[p] && distToBg(x, y) <= tol * 1.65)
                {
                    visited[p] = true;
                    isBg[p] = true;
                    q.Enqueue(p);
                }
            }
        }
        for (int y = 0; y < h; y++)
        {
            int[] xs = new int[] { 0, w - 1 };
            foreach (int x in xs)
            {
                int p = y * w + x;
                if (!visited[p] && distToBg(x, y) <= tol * 1.65)
                {
                    visited[p] = true;
                    isBg[p] = true;
                    q.Enqueue(p);
                }
            }
        }

        int[] dx4 = new int[] { 1, -1, 0, 0 };
        int[] dy4 = new int[] { 0, 0, 1, -1 };

        while (q.Count > 0)
        {
            int p = q.Dequeue();
            int cx = p % w;
            int cy = p / w;
            for (int k = 0; k < 4; k++)
            {
                int nx = cx + dx4[k];
                int ny = cy + dy4[k];
                if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
                int np = ny * w + nx;
                if (visited[np]) continue;
                visited[np] = true;
                if (distToBg(nx, ny) <= tol * 1.55)
                {
                    isBg[np] = true;
                    q.Enqueue(np);
                }
            }
        }

        // Also check enclosed background holes between legs/arms:
        // Only remove small pure-white pockets surrounded by dark outline & sitting in lower half or between limbs
        // Wait: preserve intentional interior whites (white robe collars/sleeves).
        // Pure exterior flood fill is safest; let's do 2 passes of edge halo softening + defringe on border of isBg.
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                int p = y * w + x;
                int idx = y * stride + x * 4;
                if (isBg[p])
                {
                    buf[idx + 3] = 0;
                    buf[idx] = 0;
                    buf[idx + 1] = 0;
                    buf[idx + 2] = 0;
                }
            }
        }

        // Clean isolated 1-2px bright fringe adjacent to background
        byte[] alphaCopy = new byte[w * h];
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
                alphaCopy[y * w + x] = buf[y * stride + x * 4 + 3];

        for (int pass = 0; pass < 2; pass++)
        {
            for (int y = 1; y < h - 1; y++)
            {
                for (int x = 1; x < w - 1; x++)
                {
                    int p = y * w + x;
                    if (alphaCopy[p] == 0) continue;
                    bool adjBg = (alphaCopy[p - 1] == 0 || alphaCopy[p + 1] == 0 || alphaCopy[p - w] == 0 || alphaCopy[p + w] == 0);
                    if (!adjBg) continue;
                    int idx = y * stride + x * 4;
                    double b = buf[idx], g = buf[idx + 1], r = buf[idx + 2];
                    double lum = 0.299 * r + 0.587 * g + 0.114 * b;
                    double maxC = Math.Max(r, Math.Max(g, b));
                    double minC = Math.Min(r, Math.Min(g, b));
                    double sat = maxC - minC;
                    if (lum > 205 && sat < 28)
                    {
                        // Soft white halo fringe: dissolve
                        if (lum > 225)
                        {
                            buf[idx + 3] = 0;
                        }
                        else
                        {
                            double t = (225.0 - lum) / 20.0;
                            buf[idx + 3] = (byte)Math.Round(buf[idx + 3] * t);
                        }
                    }
                    else if (lum > 155 && sat < 35)
                    {
                        // Slight darkening of anti-aliased light outline fringe against dark outline
                        buf[idx] = (byte)(b * 0.72);
                        buf[idx + 1] = (byte)(g * 0.72);
                        buf[idx + 2] = (byte)(r * 0.72);
                    }
                }
            }
            for (int y = 0; y < h; y++)
                for (int x = 0; x < w; x++)
                    alphaCopy[y * w + x] = buf[y * stride + x * 4 + 3];
        }

        // Remove tiny stray noise islands (< 80 pixels) anywhere in the canvas
        bool[] seen = new bool[w * h];
        List<int> comp = new List<int>();
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                int p = y * w + x;
                if (seen[p] || buf[y * stride + x * 4 + 3] < 30) continue;
                comp.Clear();
                q.Clear();
                seen[p] = true;
                q.Enqueue(p);
                while (q.Count > 0)
                {
                    int cur = q.Dequeue();
                    comp.Add(cur);
                    int cx = cur % w, cy = cur / w;
                    for (int dy = -1; dy <= 1; dy++)
                    {
                        for (int dx = -1; dx <= 1; dx++)
                        {
                            if (dx == 0 && dy == 0) continue;
                            int nx = cx + dx, ny = cy + dy;
                            if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
                            int np = ny * w + nx;
                            if (seen[np]) continue;
                            if (buf[ny * stride + nx * 4 + 3] >= 30)
                            {
                                seen[np] = true;
                                q.Enqueue(np);
                            }
                        }
                    }
                }
                if (comp.Count < 80)
                {
                    foreach (int cp in comp)
                    {
                        int cx = cp % w, cy = cp / w;
                        int idx = cy * stride + cx * 4;
                        buf[idx] = 0; buf[idx + 1] = 0; buf[idx + 2] = 0; buf[idx + 3] = 0;
                    }
                }
            }
        }

        Marshal.Copy(buf, 0, bd.Scan0, bytes);
        dst.UnlockBits(bd);
        return dst;
    }

    private static List<FrameCrop> ExtractFourFrames(Bitmap clean, string label)
    {
        int w = clean.Width;
        int h = clean.Height;
        BitmapData bd = clean.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        int stride = bd.Stride;
        byte[] buf = new byte[Math.Abs(stride) * h];
        Marshal.Copy(bd.Scan0, buf, 0, buf.Length);
        clean.UnlockBits(bd);

        int[] colCount = new int[w];
        for (int x = 0; x < w; x++)
        {
            int cnt = 0;
            for (int y = 0; y < h; y++)
            {
                if (buf[y * stride + x * 4 + 3] > 60) cnt++;
            }
            colCount[x] = cnt;
        }

        // Find contiguous horizontal spans with non-empty columns
        List<int[]> spans = new List<int[]>();
        int xStart = -1;
        for (int x = 0; x < w; x++)
        {
            if (colCount[x] > 2)
            {
                if (xStart < 0) xStart = x;
            }
            else
            {
                if (xStart >= 0)
                {
                    if (x - xStart >= 12) spans.Add(new int[] { xStart, x - 1 });
                    xStart = -1;
                }
            }
        }
        if (xStart >= 0 && w - xStart >= 12) spans.Add(new int[] { xStart, w - 1 });

        // Merge tiny gaps (< 10px) inside a single figure (e.g. disconnected tassel or hat tip)
        List<int[]> merged = new List<int[]>();
        foreach (var sp in spans)
        {
            if (merged.Count > 0 && sp[0] - merged[merged.Count - 1][1] < Math.Max(10, w / 80))
            {
                merged[merged.Count - 1][1] = sp[1];
            }
            else
            {
                merged.Add(new int[] { sp[0], sp[1] });
            }
        }

        int[] splitX = new int[5];
        if (merged.Count == 4)
        {
            splitX[0] = Math.Max(0, merged[0][0] - 2);
            splitX[1] = (merged[0][1] + merged[1][0]) / 2;
            splitX[2] = (merged[1][1] + merged[2][0]) / 2;
            splitX[3] = (merged[2][1] + merged[3][0]) / 2;
            splitX[4] = Math.Min(w, merged[3][1] + 3);
        }
        else
        {
            Console.WriteLine(string.Format("[{0}] Found {1} spans, falling back to valley-guided quarter split", label, merged.Count));
            splitX[0] = 0;
            splitX[4] = w;
            for (int k = 1; k <= 3; k++)
            {
                int center = (w * k) / 4;
                int searchR = w / 12;
                int bestX = center;
                int bestVal = int.MaxValue;
                for (int x = Math.Max(1, center - searchR); x <= Math.Min(w - 2, center + searchR); x++)
                {
                    if (colCount[x] < bestVal)
                    {
                        bestVal = colCount[x];
                        bestX = x;
                    }
                }
                splitX[k] = bestX;
            }
        }

        List<FrameCrop> result = new List<FrameCrop>();
        for (int i = 0; i < 4; i++)
        {
            int sx0 = splitX[i];
            int sx1 = splitX[i + 1];
            int minX = sx1, maxX = sx0, minY = h, maxY = -1;
            double sumX = 0, cnt = 0;

            for (int y = 0; y < h; y++)
            {
                for (int x = sx0; x < sx1; x++)
                {
                    if (buf[y * stride + x * 4 + 3] > 60)
                    {
                        if (x < minX) minX = x;
                        if (x > maxX) maxX = x;
                        if (y < minY) minY = y;
                        if (y > maxY) maxY = y;
                        sumX += x;
                        cnt++;
                    }
                }
            }

            if (maxX < minX || maxY < minY)
            {
                throw new Exception(string.Format("Empty frame {0} in {1}", i, label));
            }

            int cw = maxX - minX + 1;
            int ch = maxY - minY + 1;
            Bitmap crop = new Bitmap(cw, ch, PixelFormat.Format32bppArgb);
            using (Graphics g = Graphics.FromImage(crop))
            {
                g.DrawImage(clean, new Rectangle(0, 0, cw, ch), new Rectangle(minX, minY, cw, ch), GraphicsUnit.Pixel);
            }

            result.Add(new FrameCrop
            {
                Bmp = crop,
                SrcW = cw,
                SrcH = ch,
                CenterXRatio = ((sumX / Math.Max(1.0, cnt)) - minX) / Math.Max(1.0, cw)
            });
        }

        return result;
    }

    private static Bitmap ResizeBitmap(Bitmap src, int dstW, int dstH)
    {
        Bitmap dst = new Bitmap(dstW, dstH, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(dst))
        {
            g.Clear(Color.Transparent);
            g.CompositingMode = CompositingMode.SourceCopy;
            g.CompositingQuality = CompositingQuality.HighQuality;
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.SmoothingMode = SmoothingMode.HighQuality;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            using (ImageAttributes ia = new ImageAttributes())
            {
                ia.SetWrapMode(WrapMode.TileFlipXY);
                g.DrawImage(src, new Rectangle(0, 0, dstW, dstH), 0, 0, src.Width, src.Height, GraphicsUnit.Pixel, ia);
            }
        }
        return dst;
    }

    private static Bitmap UnsharpMask(Bitmap src, double amount)
    {
        int w = src.Width, h = src.Height;
        Bitmap dst = (Bitmap)src.Clone();
        BitmapData sbd = src.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        BitmapData dbd = dst.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
        int stride = sbd.Stride;
        byte[] sb = new byte[Math.Abs(stride) * h];
        byte[] db = new byte[Math.Abs(stride) * h];
        Marshal.Copy(sbd.Scan0, sb, 0, sb.Length);
        Array.Copy(sb, db, sb.Length);

        for (int y = 1; y < h - 1; y++)
        {
            for (int x = 1; x < w - 1; x++)
            {
                int idx = y * stride + x * 4;
                if (sb[idx + 3] < 80) continue;
                for (int c = 0; c < 3; c++)
                {
                    double center = sb[idx + c];
                    double blur = (
                        sb[(y - 1) * stride + (x - 1) * 4 + c] + 2 * sb[(y - 1) * stride + x * 4 + c] + sb[(y - 1) * stride + (x + 1) * 4 + c] +
                        2 * sb[y * stride + (x - 1) * 4 + c] + 4 * center + 2 * sb[y * stride + (x + 1) * 4 + c] +
                        sb[(y + 1) * stride + (x - 1) * 4 + c] + 2 * sb[(y + 1) * stride + x * 4 + c] + sb[(y + 1) * stride + (x + 1) * 4 + c]
                    ) / 16.0;
                    double val = center + (center - blur) * amount * 2.2;
                    if (val < 0) val = 0;
                    if (val > 255) val = 255;
                    db[idx + c] = (byte)Math.Round(val);
                }
            }
        }

        Marshal.Copy(db, 0, dbd.Scan0, db.Length);
        src.UnlockBits(sbd);
        dst.UnlockBits(dbd);
        return dst;
    }

    private static void PrintMetrics(Bitmap sheet)
    {
        for (int row = 0; row < 4; row++)
        {
            string line = string.Format("Row {0}: ", row);
            for (int col = 0; col < 4; col++)
            {
                int minX = 256, maxX = -1, minY = 256, maxY = -1;
                for (int y = 0; y < 256; y++)
                {
                    for (int x = 0; x < 256; x++)
                    {
                        if (sheet.GetPixel(col * 256 + x, row * 256 + y).A > 100)
                        {
                            if (x < minX) minX = x;
                            if (x > maxX) maxX = x;
                            if (y < minY) minY = y;
                            if (y > maxY) maxY = y;
                        }
                    }
                }
                int cw = maxX - minX + 1;
                int ch = maxY - minY + 1;
                int bm = 255 - maxY;
                line += string.Format("C{0}(w={1},h={2},bm={3}) ", col, cw, ch, bm);
            }
            Console.WriteLine(line);
        }
    }

    private static void SaveCheckerPreview(Bitmap sheet, string path)
    {
        Bitmap prev = new Bitmap(1024, 1024, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(prev))
        {
            using (SolidBrush b1 = new SolidBrush(Color.FromArgb(228, 224, 214)))
            using (SolidBrush b2 = new SolidBrush(Color.FromArgb(206, 200, 188)))
            {
                for (int y = 0; y < 1024; y += 16)
                    for (int x = 0; x < 1024; x += 16)
                        g.FillRectangle(((x / 16 + y / 16) % 2 == 0) ? b1 : b2, x, y, 16, 16);
            }
            using (Pen gridPen = new Pen(Color.FromArgb(90, 160, 120, 60), 1))
            {
                for (int i = 1; i < 4; i++)
                {
                    g.DrawLine(gridPen, i * 256, 0, i * 256, 1024);
                    g.DrawLine(gridPen, 0, i * 256, 1024, i * 256);
                }
            }
            g.DrawImageUnscaled(sheet, 0, 0);
        }
        prev.Save(path, ImageFormat.Png);
        prev.Dispose();
    }
}
"@

if (-not ("WalkSheetBuilder" -as [type])) {
    Add-Type -TypeDefinition $csCode -ReferencedAssemblies System.Drawing
}

[WalkSheetBuilder]::Build($FrontPath, $BackPath, $RightPath, $OutputPath, $PreviewPath, $TargetHeight, $MaxWidth, $BgTolerance, $SharpenAmount)
Write-Host "Saved walk sheet to: $OutputPath"
