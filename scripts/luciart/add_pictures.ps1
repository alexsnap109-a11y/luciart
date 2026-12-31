# Luciart by ekiy : turns a picture into paint for the game.
# Reads every picture of the images folder next to it. Nothing is sent anywhere: it all stays on your PC.
[CmdletBinding(PositionalBinding=$false)]
param([Parameter(Position=0, ValueFromRemainingArguments=$true)][string[]]$Files, [int]$Marks = 1200, [string]$Lib, [switch]$Quiet)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationCore, WindowsBase, System.Windows.Forms
if (-not $Lib) { $Lib = Join-Path (Split-Path $PSScriptRoot -Parent) 'lib' }
$out = Join-Path $Lib 'luciart_images.luau'
Add-Type -TypeDefinition @'
using System; using System.Collections.Generic; using System.Text; using System.Threading.Tasks;
// Paints the picture with flat strokes: each new one is the stroke, among many tried, that brings the wall closest to it.
public static class LuciartPaint {
  const double A = 0.8; // how opaque one mark is in the game
  class S { public double x, y, w, h, an, gain; public double r, g, b; public S Copy() { return (S)MemberwiseClone(); } }
  static float[] t, cur; static bool[] on; static int W, H;
  static void Rows(S s, out int y0, out int y1) { double e = (Math.Abs(Math.Sin(s.an)) * s.w + Math.Abs(Math.Cos(s.an)) * s.h) / 2; y0 = Math.Max(0, (int)Math.Ceiling(s.y - e - 0.5)); y1 = Math.Min(H - 1, (int)Math.Floor(s.y + e - 0.5)); }
  static bool Span(S s, int y, out int x0, out int x1) {
    double c = Math.Cos(s.an), n = Math.Sin(s.an), dy = y + 0.5 - s.y, lo = -1e9, hi = 1e9;
    if (Math.Abs(c) > 1e-6) { double m = -n * dy / c, k = Math.Abs(s.w / 2 / c); lo = Math.Max(lo, m - k); hi = Math.Min(hi, m + k); } else if (Math.Abs(n * dy) > s.w / 2) { x0 = 0; x1 = -1; return false; }
    if (Math.Abs(n) > 1e-6) { double m = c * dy / n, k = Math.Abs(s.h / 2 / n); lo = Math.Max(lo, m - k); hi = Math.Min(hi, m + k); } else if (Math.Abs(c * dy) > s.h / 2) { x0 = 0; x1 = -1; return false; }
    x0 = Math.Max(0, (int)Math.Ceiling(s.x + lo - 0.5)); x1 = Math.Min(W - 1, (int)Math.Floor(s.x + hi - 0.5)); return x1 >= x0;
  }
  static void Try(S s) {
    double ur = 0, ug = 0, ub = 0, uu = 0, dd = 0; int n = 0, off = 0, y0, y1, x0, x1; Rows(s, out y0, out y1);
    for (int y = y0; y <= y1; y++) if (Span(s, y, out x0, out x1)) for (int x = x0; x <= x1; x++) {
      int p = y * W + x; if (!on[p]) { off++; continue; } int i = p * 3; n++;
      double r = t[i] - (1 - A) * cur[i], g = t[i + 1] - (1 - A) * cur[i + 1], b = t[i + 2] - (1 - A) * cur[i + 2];
      ur += r; ug += g; ub += b; uu += r * r + g * g + b * b;
      double q = t[i] - cur[i], v = t[i + 1] - cur[i + 1], z = t[i + 2] - cur[i + 2]; dd += q * q + v * v + z * z;
    }
    if (n == 0) { s.gain = -1e18; return; }
    s.r = C(ur / n / A); s.g = C(ug / n / A); s.b = C(ub / n / A);
    double e = uu - 2 * A * (s.r * ur + s.g * ug + s.b * ub) + n * A * A * (s.r * s.r + s.g * s.g + s.b * s.b);
    s.gain = dd - e - 9000.0 * (off + Math.Max(0, s.w * s.h - n - off - 0.1 * s.w * s.h - 2));
  }
  static double C(double v) { return Math.Max(0, Math.Min(255, v)); }
  static void Lay(S s) {
    int y0, y1, x0, x1; Rows(s, out y0, out y1);
    for (int y = y0; y <= y1; y++) if (Span(s, y, out x0, out x1)) for (int x = x0; x <= x1; x++) { int i = (y * W + x) * 3; cur[i] += (float)(A * (s.r - cur[i])); cur[i + 1] += (float)(A * (s.g - cur[i + 1])); cur[i + 2] += (float)(A * (s.b - cur[i + 2])); }
  }
  static void Round(S s) { s.x = Math.Max(0, Math.Min(W, Math.Round(s.x))); s.y = Math.Max(0, Math.Min(H, Math.Round(s.y))); s.w = Math.Max(2, Math.Min(250, Math.Round(s.w))); s.h = Math.Max(2, Math.Min(250, Math.Round(s.h))); int d = (int)Math.Round(s.an * 180 / Math.PI) % 180; if (d < 0) d += 180; s.an = d * Math.PI / 180; }
  static bool Touch(S a, S b) { double dx = a.x - b.x, dy = a.y - b.y, r = (Math.Sqrt(a.w * a.w + a.h * a.h) + Math.Sqrt(b.w * b.w + b.h * b.h)) / 2; return dx * dx + dy * dy < r * r; }
  public static string Run(byte[] px, int w, int h, int marks, byte[] seen, out int count) {
    W = w; H = h; t = new float[w * h * 3]; cur = new float[w * h * 3]; on = new bool[w * h]; int solid = 0;
    for (int p = 0; p < w * h; p++) {
      on[p] = px[p * 4 + 3] > 127; if (on[p]) solid++; double r = px[p * 4 + 2], g = px[p * 4 + 1], b = px[p * 4], m = (r + g + b) / 3;
      double[] v = { r, g, b }; for (int c = 0; c < 3; c++) { t[p * 3 + c] = (float)C((m + (v[c] - m) * 1.12 - 128) * 1.1 + 128); cur[p * 3 + c] = 165; }
    }
    var l = new List<S>();
    for (int k = 0; k < 2; k++) { // two plain coats, so the wall does not show through
      int nx = k == 0 ? 4 : 7, ny = Math.Max(1, (int)Math.Round((double)nx * h / w));
      for (int j = 0; j < ny; j++) for (int i = 0; i < nx; i++) { var s = new S { x = (i + 0.5) * w / nx, y = (j + 0.5) * h / ny, w = (double)w / nx + 1, h = (double)h / ny + 1 }; Round(s); Try(s); int y0, y1, x0, x1, n = 0; Rows(s, out y0, out y1); for (int y = y0; y <= y1; y++) if (Span(s, y, out x0, out x1)) for (int x = x0; x <= x1; x++) if (on[y * w + x]) n++; if (n > s.w * s.h * 0.7) { Lay(s); l.Add(s); } }
    }
    int T = Math.Max(2, Math.Min(8, Environment.ProcessorCount / 2)); var rnd = new Random[T]; for (int i = 0; i < T; i++) rnd[i] = new Random(77 + i); var best = new S[T];
    int todo = marks - l.Count, idle = 0;
    for (int k = 0; k < todo && idle < 40; k++) {
      double big = Math.Max(w, h) * (0.5 * Math.Pow(1 - (double)k / todo, 2.2) + 0.07);
      Parallel.For(0, T, z => {
        var R = rnd[z]; S top = null;
        for (int i = 0; i < 160; i++) {
          int p = 0; double worst = -1; for (int q = 0; q < 6; q++) { int o = R.Next(w * h); if (!on[o]) continue; double e = 0; for (int c = 0; c < 3; c++) { double d = t[o * 3 + c] - cur[o * 3 + c]; e += d * d; } if (e > worst) { worst = e; p = o; } }
          var s = new S { x = p % w + 0.5, y = p / w + 0.5, w = 2 + R.NextDouble() * big, h = 2 + R.NextDouble() * R.NextDouble() * big, an = R.Next(3) == 0 ? 0 : R.NextDouble() * Math.PI }; Round(s); Try(s); if (top == null || s.gain > top.gain) top = s;
        }
        int miss = 0; double step = 1;
        while (miss < 70) {
          var s = top.Copy(); double f = step * Math.Max(1.5, Math.Max(s.w, s.h) * 0.25);
          switch (R.Next(4)) { case 0: s.x += (R.NextDouble() - 0.5) * 2 * f; s.y += (R.NextDouble() - 0.5) * 2 * f; break; case 1: s.w += (R.NextDouble() - 0.5) * 2 * f; break; case 2: s.h += (R.NextDouble() - 0.5) * 2 * f; break; default: s.an += (R.NextDouble() - 0.5) * step; break; }
          Round(s); Try(s); if (s.gain > top.gain) { top = s; miss = 0; } else { miss++; if (miss % 12 == 0) step = Math.Max(0.15, step * 0.7); }
        }
        best[z] = top;
      });
      S m = best[0]; for (int i = 1; i < T; i++) if (best[i].gain > m.gain) m = best[i];
      if (m.gain <= 50) { idle++; continue; } idle = 0; Lay(m); l.Add(m);
    }
    for (int p = 0; p < w * h; p++) { for (int c = 0; c < 3; c++) seen[p * 4 + 2 - c] = (byte)C(cur[p * 3 + c]); seen[p * 4 + 3] = 255; }
    // the hand goes from a stroke to a near one, never laying one before a stroke it must cover
    var done = new List<S>(); double hx = 0, hy = 0;
    for (int at = 0; at < l.Count; at += 120) {
      var g = l.GetRange(at, Math.Min(120, l.Count - at));
      while (g.Count > 0) { int pick = 0; double near = 1e18; for (int i = 0; i < g.Count; i++) { double d = (g[i].x - hx) * (g[i].x - hx) + (g[i].y - hy) * (g[i].y - hy); if (d >= near) continue; bool free = true; for (int j = 0; j < i && free; j++) if (Touch(g[i], g[j])) free = false; if (free) { near = d; pick = i; } } var s = g[pick]; g.RemoveAt(pick); hx = s.x; hy = s.y; done.Add(s); }
    }
    var o2 = new StringBuilder(); count = done.Count;
    foreach (var s in done) o2.AppendFormat("{0:x2}{1:x2}{2:x2}{3:x2}{4:x2}{5:x2}{6:x2}{7:x2}", (int)s.x, (int)s.y, (int)s.w, (int)s.h, (int)Math.Round(s.an * 180 / Math.PI), (int)Math.Round(s.r), (int)Math.Round(s.g), (int)Math.Round(s.b));
    return o2.ToString();
  }
}
'@
function Tell($m, $icon = 'Information') { if ($Quiet) { $m } else { [Windows.Forms.MessageBox]::Show($m, 'Luciart', 'OK', $icon) | Out-Null } }
$dir = Join-Path $PSScriptRoot 'images'
$kinds = '.png', '.jpg', '.jpeg', '.bmp', '.gif', '.webp', '.tif', '.tiff'
function Pictures { @(Get-ChildItem -LiteralPath $dir -File | Where-Object { $kinds -contains $_.Extension.ToLower() } | Sort-Object Name) }
function KeyOf($f) { "$($f.Name)|$($f.Length)|$($f.LastWriteTimeUtc.Ticks)" -replace '["\\]', '' }
try {
  New-Item -ItemType Directory -Force $dir, $Lib | Out-Null
  $old = @{}; $loose = @()
  if (Test-Path -LiteralPath $out) {
    foreach ($line in [IO.File]::ReadAllLines($out)) {
      if ($line -match '^\t\{ "([^"]+)".*, 1, "([^"]+)" \},$') { $old[$Matches[2]] = $line } elseif ($line -match '^\t\{ "([^"]+)"') { $loose += , @($Matches[1], $line) }
    }
  }
  # pictures dropped on the .bat go in the folder; so does a copied one, when the folder has nothing new
  foreach ($x in @($Files | Where-Object { $_ })) { $i = Get-Item -LiteralPath $x; if ($i.DirectoryName -ne $dir) { Copy-Item -LiteralPath $i.FullName $dir } }
  $fresh = @(Pictures | Where-Object { -not $old.ContainsKey((KeyOf $_)) })
  $gone = $old.Count -gt @(Pictures | Where-Object { $old.ContainsKey((KeyOf $_)) }).Count
  if (-not $fresh.Count -and -not $gone) {
    if ([Windows.Clipboard]::ContainsImage()) {
      $n = 1; while (Test-Path -LiteralPath (Join-Path $dir "Picture $n.png")) { $n++ }
      $c = New-Object Windows.Media.Imaging.FormatConvertedBitmap ([Windows.Clipboard]::GetImage()), ([Windows.Media.PixelFormats]::Bgra32), $null, 0
      $e = New-Object Windows.Media.Imaging.PngBitmapEncoder; $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($c))
      $fs = [IO.File]::Create((Join-Path $dir "Picture $n.png")); $e.Save($fs); $fs.Close()
    } else {
      Tell "Put your pictures in the 'images' folder, then run this again."
      if (-not $Quiet) { Start-Process explorer.exe "`"$dir`"" }
      return
    }
  }
  $names = @{}; $lines = @(); $said = @(); $bad = @()
  foreach ($l in $loose) { $names[$l[0]] = 1; $lines += $l[1] }
  foreach ($f in (Pictures)) {
    if ($lines.Count -ge 20) { $bad += "$($f.Name): 20 pictures at most"; continue }
    $key = KeyOf $f
    if ($old.ContainsKey($key)) { [void]($old[$key] -match '^\t\{ "([^"]+)"'); $names[$Matches[1]] = 1; $lines += $old[$key]; continue }
    try {
      $b = New-Object Windows.Media.Imaging.BitmapImage
      $b.BeginInit(); $b.CacheOption = 'OnLoad'; $b.UriSource = New-Object Uri $f.FullName; $b.EndInit()
      $src = New-Object Windows.Media.Imaging.FormatConvertedBitmap $b, ([Windows.Media.PixelFormats]::Bgra32), $null, 0
      $k = 240.0 / [Math]::Max($src.PixelWidth, $src.PixelHeight)
      $sm = New-Object Windows.Media.Imaging.TransformedBitmap $src, (New-Object Windows.Media.ScaleTransform $k, $k)
      $w = $sm.PixelWidth; $h = $sm.PixelHeight; $px = New-Object byte[] ($w * $h * 4); $sm.CopyPixels($px, $w * 4, 0)
      # a picture copied from a web page can come with no solid pixel at all: then all of them are
      $any = $false; for ($i = 3; $i -lt $px.Length; $i += 4) { if ($px[$i] -gt 127) { $any = $true; break } }
      if (-not $any) { for ($i = 3; $i -lt $px.Length; $i += 4) { $px[$i] = 255 } }
      $n = 0; $seen = New-Object byte[] $px.Length
      $code = [LuciartPaint]::Run($px, $w, $h, [Math]::Max(100, [Math]::Min(1800, $Marks)), $seen, [ref]$n)
      $base = ($f.BaseName -replace '[^A-Za-z0-9_ \-]', '').Trim(); if ($base.Length -gt 24) { $base = $base.Substring(0, 24).Trim() }; if (-not $base) { $base = 'Picture' }
      $id = $base; $v = 2; while ($names.ContainsKey($id)) { $id = "$base $v"; $v++ }
      $names[$id] = 1; $lines += "`t{ `"$id`", $w, $h, `"$code`", 1, `"$key`" },"; $said += $id
    } catch { $bad += "$($f.Name): cannot read it" }
  }
  $text = "-- Luciart: your pictures, made from the images folder. Do not edit.`nreturn {`n" + ($lines -join "`n") + "`n}`n"
  [IO.File]::WriteAllText($out, $text, (New-Object Text.UTF8Encoding $false))
  # the game picks the new pictures up when the script changes
  $main = Join-Path (Split-Path $PSScriptRoot -Parent) 'luciart.luau'; if (Test-Path -LiteralPath $main) { (Get-Item -LiteralPath $main).LastWriteTime = Get-Date }
  $m = if ($said.Count) { "Ready to paint: " + ($said -join ', ') } else { 'Pictures updated.' }
  if ($bad.Count) { $m += "`n`nSkipped:`n" + ($bad -join "`n") }
  Tell ($m + "`n`nIn the game, face a wall: H picks the picture, T paints it.")
} catch { Tell ("Something went wrong:`n" + $_.Exception.Message) 'Error' }