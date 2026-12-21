# Nova Launcher by Noxx v4 - nativni Windows aplikace (WinForms + vlastni ovladace)
$ErrorActionPreference = 'Continue'

# ---------------- Diagnostika ----------------
$script:logDir = Join-Path $env:TEMP 'NovaLauncherByNoxx'
try { New-Item -ItemType Directory -Force $script:logDir | Out-Null } catch {}
$script:logFile = Join-Path $script:logDir 'runtime.log'
function Write-Log($m) { try { Add-Content -Path $script:logFile -Value ('{0} {1}' -f (Get-Date -Format 's'), $m) -Encoding UTF8 } catch {} }
try { Set-Content -Path $script:logFile -Value '' -Encoding UTF8 } catch {}
Write-Log 'start 0.5'

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
try { [System.Windows.Forms.Application]::SetUnhandledExceptionMode([System.Windows.Forms.UnhandledExceptionMode]::CatchException) } catch { Write-Log ('UnhandledExceptionMode: ' + $_.Exception.Message) }
try { [System.Windows.Forms.Application]::add_ThreadException({ param($s, $e) Write-Log ('ThreadException: ' + $e.Exception.ToString()) }) } catch {}
try { [AppDomain]::CurrentDomain.add_UnhandledException({ param($s, $e) Write-Log ('UnhandledException: ' + $e.ExceptionObject.ToString()) }) } catch {}
[System.Windows.Forms.Application]::EnableVisualStyles()
Write-Log 'assemblies OK'
$script:splash = $null
try {
    $script:splash = New-Object System.Windows.Forms.Form
    $script:splash.FormBorderStyle = 'None'; $script:splash.StartPosition = 'CenterScreen'; $script:splash.TopMost = $true
    $script:splash.ClientSize = New-Object System.Drawing.Size(420, 130); $script:splash.BackColor = [System.Drawing.ColorTranslator]::FromHtml('#0f1320')
    $sl1 = New-Object System.Windows.Forms.Label; $sl1.Text = 'NOVA'; $sl1.ForeColor = [System.Drawing.Color]::White; $sl1.AutoSize = $true
    $sl1.Font = New-Object System.Drawing.Font('Segoe UI', 24, [System.Drawing.FontStyle]::Bold); $sl1.Location = New-Object System.Drawing.Point(28, 16)
    $sl2 = New-Object System.Windows.Forms.Label; $sl2.Text = 'Načítám launcher... První start může trvat 10-20 sekund.'; $sl2.ForeColor = [System.Drawing.ColorTranslator]::FromHtml('#93a0ba')
    $sl2.AutoSize = $true; $sl2.Font = New-Object System.Drawing.Font('Segoe UI', 10); $sl2.Location = New-Object System.Drawing.Point(30, 80)
    $script:splash.Controls.Add($sl1); $script:splash.Controls.Add($sl2)
    $script:splash.Show(); [System.Windows.Forms.Application]::DoEvents()
} catch { Write-Log ('splash: ' + $_.Exception.Message) }
try { Add-Type -Namespace Nova -Name Native -MemberDefinition '[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern bool IsProcessorFeaturePresent(uint f);' } catch {}

function Hex($h) { [System.Drawing.ColorTranslator]::FromHtml($h) }
$script:Col = @{}
$cdef = @{ bg = '#0d0a1a'; sidebar = '#0f1320'; card = '#141a2a'; card2 = '#1b2338'; edge = '#2a3450'; text = '#eef2ff'; muted = '#93a0ba'
    purple = '#a855f7'; purple2 = '#7c3aed'; cyan = '#22d3ee'; green = '#4ade80'; amber = '#fbbf24'; red = '#fb7185'; input = '#0b0f1c' }
foreach ($ck in @($cdef.Keys)) { $script:Col[$ck] = Hex $cdef[$ck] }
$script:Col.glass = [System.Drawing.Color]::FromArgb(150, 22, 18, 44)
$script:Col.sidebarGlass = [System.Drawing.Color]::FromArgb(176, 16, 13, 34)
$script:Col.glassEdge = [System.Drawing.Color]::FromArgb(64, 255, 255, 255)
$script:LVL = @{ ok = $script:Col.green; warn = $script:Col.amber; bad = $script:Col.red }

# ---------------- C# knihovna ovladacu (cache do DLL, aby dalsi starty byly rychle) ----------------
$script:fancy = $false
if ($env:NOVA_SAFE -eq '1') { Write-Log 'SAFE mode: zakladni vzhled bez vlastnich ovladacu' }
else { try {
    $uiSrc = @'

using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

namespace NovaUI {
  public static class Gfx {
    public static GraphicsPath Round(Rectangle r, int rad) {
      GraphicsPath p = new GraphicsPath();
      int d = rad * 2;
      if (d > r.Height) d = r.Height;
      if (d > r.Width) d = r.Width;
      if (d < 2) { p.AddRectangle(r); return p; }
      p.AddArc(r.X, r.Y, d, d, 180, 90);
      p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
      p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
      p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
      p.CloseFigure();
      return p;
    }
    public static string LastError = "";
    public static void Backdrop(Graphics g, Rectangle r) {
      if (r.Width < 4 || r.Height < 4) return;
      using (LinearGradientBrush b = new LinearGradientBrush(r, Color.FromArgb(13, 10, 26), Color.FromArgb(32, 17, 60), 60f)) { g.FillRectangle(b, r); }
      using (GraphicsPath gp = new GraphicsPath()) {
        Rectangle ge = new Rectangle(r.Right - (int)(r.Width * 0.80), r.Top - (int)(r.Height * 0.40), (int)(r.Width * 0.95), (int)(r.Height * 0.85));
        gp.AddEllipse(ge);
        using (PathGradientBrush pg = new PathGradientBrush(gp)) {
          pg.CenterColor = Color.FromArgb(78, 150, 70, 230);
          pg.SurroundColors = new Color[] { Color.FromArgb(0, 150, 70, 230) };
          g.FillPath(pg, gp);
        }
      }
      using (GraphicsPath gp2 = new GraphicsPath()) {
        Rectangle ge2 = new Rectangle(r.Left - (int)(r.Width * 0.2), r.Bottom - (int)(r.Height * 0.3), (int)(r.Width * 0.9), (int)(r.Height * 0.6));
        gp2.AddEllipse(ge2);
        using (PathGradientBrush pg2 = new PathGradientBrush(gp2)) {
          pg2.CenterColor = Color.FromArgb(46, 34, 211, 238);
          pg2.SurroundColors = new Color[] { Color.FromArgb(0, 34, 211, 238) };
          g.FillPath(pg2, gp2);
        }
      }
    }
    public static void Icon(Graphics g, int id, Rectangle r, Color c) {
      float x = r.X; float y = r.Y; float w = r.Width; float h = r.Height;
      using (Pen p = new Pen(c, 1.7f))
      using (SolidBrush b = new SolidBrush(c)) {
        p.StartCap = LineCap.Round; p.EndCap = LineCap.Round; p.LineJoin = LineJoin.Round;
        switch (id) {
          case 1: {
            g.DrawLines(p, new PointF[] { new PointF(x + w * 0.08f, y + h * 0.50f), new PointF(x + w * 0.5f, y + h * 0.12f), new PointF(x + w * 0.92f, y + h * 0.50f) });
            g.DrawLines(p, new PointF[] { new PointF(x + w * 0.2f, y + h * 0.42f), new PointF(x + w * 0.2f, y + h * 0.88f), new PointF(x + w * 0.8f, y + h * 0.88f), new PointF(x + w * 0.8f, y + h * 0.42f) });
            break; }
          case 2: {
            for (int i = 0; i < 3; i++) {
              float yy = y + h * (0.22f + 0.28f * i);
              g.DrawLine(p, x + w * 0.08f, yy, x + w * 0.92f, yy);
              float kx = x + w * (i == 0 ? 0.35f : (i == 1 ? 0.68f : 0.45f));
              g.FillEllipse(b, kx - 3.2f, yy - 3.2f, 6.4f, 6.4f);
            }
            break; }
          case 3: {
            g.DrawPolygon(p, new PointF[] { new PointF(x + w * 0.58f, y + h * 0.05f), new PointF(x + w * 0.22f, y + h * 0.55f), new PointF(x + w * 0.48f, y + h * 0.55f), new PointF(x + w * 0.40f, y + h * 0.95f), new PointF(x + w * 0.80f, y + h * 0.40f), new PointF(x + w * 0.54f, y + h * 0.40f) });
            break; }
          case 4: {
            g.DrawRectangle(p, x + w * 0.25f, y + h * 0.25f, w * 0.5f, h * 0.5f);
            for (int i = 0; i < 3; i++) {
              float pos = 0.35f + 0.15f * i;
              g.DrawLine(p, x + w * pos, y + h * 0.08f, x + w * pos, y + h * 0.25f);
              g.DrawLine(p, x + w * pos, y + h * 0.75f, x + w * pos, y + h * 0.92f);
              g.DrawLine(p, x + w * 0.08f, y + h * pos, x + w * 0.25f, y + h * pos);
              g.DrawLine(p, x + w * 0.75f, y + h * pos, x + w * 0.92f, y + h * pos);
            }
            break; }
          case 5: {
            g.DrawEllipse(p, x + w * 0.10f, y + h * 0.10f, w * 0.40f, h * 0.40f);
            g.DrawLine(p, x + w * 0.42f, y + h * 0.42f, x + w * 0.90f, y + h * 0.90f);
            g.DrawLine(p, x + w * 0.70f, y + h * 0.90f, x + w * 0.90f, y + h * 0.70f);
            break; }
          case 6: {
            g.DrawPolygon(p, new PointF[] { new PointF(x + w * 0.08f, y + h * 0.25f), new PointF(x + w * 0.38f, y + h * 0.25f), new PointF(x + w * 0.48f, y + h * 0.36f), new PointF(x + w * 0.92f, y + h * 0.36f), new PointF(x + w * 0.92f, y + h * 0.82f), new PointF(x + w * 0.08f, y + h * 0.82f) });
            break; }
          case 7: {
            g.FillPolygon(b, new PointF[] { new PointF(x + w * 0.30f, y + h * 0.18f), new PointF(x + w * 0.82f, y + h * 0.50f), new PointF(x + w * 0.30f, y + h * 0.82f) });
            break; }
          case 8: {
            g.DrawRectangle(p, x + w * 0.22f, y + h * 0.22f, w * 0.56f, h * 0.56f);
            break; }
          case 9: {
            g.DrawArc(p, x + w * 0.15f, y + h * 0.15f, w * 0.70f, h * 0.70f, 30f, 290f);
            g.DrawLines(p, new PointF[] { new PointF(x + w * 0.80f, y + h * 0.08f), new PointF(x + w * 0.77f, y + h * 0.28f), new PointF(x + w * 0.58f, y + h * 0.24f) });
            break; }
          case 10: {
            g.DrawPolygon(p, new PointF[] { new PointF(x + w * 0.5f, y + h * 0.12f), new PointF(x + w * 0.92f, y + h * 0.36f), new PointF(x + w * 0.5f, y + h * 0.60f), new PointF(x + w * 0.08f, y + h * 0.36f) });
            g.DrawLines(p, new PointF[] { new PointF(x + w * 0.08f, y + h * 0.56f), new PointF(x + w * 0.5f, y + h * 0.80f), new PointF(x + w * 0.92f, y + h * 0.56f) });
            break; }
          case 11: {
            g.DrawRectangle(p, x + w * 0.08f, y + h * 0.15f, w * 0.84f, h * 0.50f);
            g.DrawLine(p, x + w * 0.5f, y + h * 0.65f, x + w * 0.5f, y + h * 0.85f);
            g.DrawLine(p, x + w * 0.3f, y + h * 0.85f, x + w * 0.7f, y + h * 0.85f);
            break; }
          case 12: {
            g.DrawArc(p, x + w * 0.08f, y + h * 0.18f, w * 0.84f, h * 0.84f, 180f, 180f);
            g.DrawLine(p, x + w * 0.5f, y + h * 0.60f, x + w * 0.72f, y + h * 0.32f);
            g.FillEllipse(b, x + w * 0.5f - 2.5f, y + h * 0.60f - 2.5f, 5f, 5f);
            break; }
          case 13: {
            g.DrawRectangle(p, x + w * 0.2f, y + h * 0.1f, w * 0.6f, h * 0.8f);
            g.DrawLine(p, x + w * 0.33f, y + h * 0.38f, x + w * 0.67f, y + h * 0.38f);
            g.DrawLine(p, x + w * 0.33f, y + h * 0.54f, x + w * 0.67f, y + h * 0.54f);
            g.DrawLine(p, x + w * 0.33f, y + h * 0.70f, x + w * 0.55f, y + h * 0.70f);
            break; }
          case 14: {
            g.DrawEllipse(p, x + w * 0.30f, y + h * 0.30f, w * 0.40f, h * 0.40f);
            for (int i = 0; i < 8; i++) {
              double a = i * Math.PI / 4.0;
              float cx = x + w * 0.5f; float cy = y + h * 0.5f;
              g.DrawLine(p, cx + (float)Math.Cos(a) * w * 0.28f, cy + (float)Math.Sin(a) * h * 0.28f, cx + (float)Math.Cos(a) * w * 0.44f, cy + (float)Math.Sin(a) * h * 0.44f);
            }
            break; }
          case 15: {
            g.DrawArc(p, x + w * 0.18f, y + h * 0.20f, w * 0.64f, h * 0.64f, -60f, 300f);
            g.DrawLine(p, x + w * 0.5f, y + h * 0.08f, x + w * 0.5f, y + h * 0.50f);
            break; }
          case 16: {
            using (GraphicsPath gpth = Gfx.Round(new Rectangle((int)(x + w * 0.06f), (int)(y + h * 0.28f), (int)(w * 0.88f), (int)(h * 0.50f)), 8)) { g.DrawPath(p, gpth); }
            g.DrawLine(p, x + w * 0.28f, y + h * 0.42f, x + w * 0.28f, y + h * 0.64f);
            g.DrawLine(p, x + w * 0.17f, y + h * 0.53f, x + w * 0.39f, y + h * 0.53f);
            g.FillEllipse(b, x + w * 0.62f, y + h * 0.42f, 4f, 4f);
            g.FillEllipse(b, x + w * 0.74f, y + h * 0.54f, 4f, 4f);
            break; }
          case 19: {
            g.DrawLines(p, new PointF[] { new PointF(x + w * 0.38f, y + h * 0.2f), new PointF(x + w * 0.68f, y + h * 0.5f), new PointF(x + w * 0.38f, y + h * 0.8f) });
            break; }
        }
      }
    }
    public static void Quality(Graphics g) {
      g.SmoothingMode = SmoothingMode.AntiAlias;
      g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;
    }
  }

  public class NovaCard : Panel {
    public Color Fill = Color.FromArgb(20, 26, 43);
    public Color Fill2 = Color.Empty;
    public Color Edge = Color.FromArgb(43, 54, 80);
    public int Radius = 14;
    public int Art = 0;
    public Image BgImage = null;
    public NovaCard() {
      SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor, true);
      BackColor = Color.Transparent;
    }
    protected override void OnPaint(PaintEventArgs e) { try { PaintCore(e); } catch (Exception ex) { Gfx.LastError = ex.ToString(); } }
    private void PaintCore(PaintEventArgs e) {
      if (Width < 3 || Height < 3) return;
      Graphics g = e.Graphics;
      Gfx.Quality(g);
      Rectangle r = new Rectangle(0, 0, Width - 1, Height - 1);
      using (GraphicsPath p = Gfx.Round(r, Radius)) {
        if (Fill2.IsEmpty) {
          using (SolidBrush b = new SolidBrush(Fill)) { g.FillPath(b, p); }
        } else {
          using (LinearGradientBrush b = new LinearGradientBrush(r, Fill, Fill2, 20f)) { g.FillPath(b, p); }
        }
        if (Art == 1) { DrawArt(g, p); }
        using (Pen pen = new Pen(Edge, 1f)) { g.DrawPath(pen, p); }
      }
    }
    private void DrawArt(Graphics g, GraphicsPath clip) {
      g.SetClip(clip, CombineMode.Replace);
      if (BgImage != null) {
        int ix = (int)(Width * 0.34); int iw = Width - ix;
        float sc = Math.Max((float)iw / BgImage.Width, (float)Height / BgImage.Height);
        int dw = (int)(BgImage.Width * sc); int dh = (int)(BgImage.Height * sc);
        g.DrawImage(BgImage, new Rectangle(ix + (iw - dw) / 2, (Height - dh) / 2, dw, dh));
        Rectangle fl0 = new Rectangle(0, 0, (int)(Width * 0.62), Height);
        using (LinearGradientBrush fb0 = new LinearGradientBrush(fl0, Color.FromArgb(255, 16, 12, 34), Color.FromArgb(0, 16, 12, 34), 0f)) { g.FillRectangle(fb0, fl0); }
        Rectangle fb1 = new Rectangle(0, Height - 56, Width, 56);
        using (LinearGradientBrush fbb = new LinearGradientBrush(fb1, Color.FromArgb(0, 18, 12, 38), Color.FromArgb(215, 18, 12, 38), 90f)) { g.FillRectangle(fbb, fb1); }
        g.ResetClip();
        return;
      }
      int cx = (int)(Width * 0.80);
      int cy = (int)(Height * 0.50);
      int rad = (int)(Height * 0.38);
      Rectangle sun = new Rectangle(cx - rad, cy - rad, rad * 2, rad * 2);
      using (LinearGradientBrush sb = new LinearGradientBrush(sun, Color.FromArgb(255, 250, 204, 21), Color.FromArgb(255, 236, 72, 153), 90f)) { g.FillEllipse(sb, sun); }
      using (SolidBrush cut = new SolidBrush(Color.FromArgb(215, 22, 14, 56))) {
        for (int i = 0; i < 6; i++) {
          int yy = cy + 4 + i * (rad / 6);
          g.FillRectangle(cut, cx - rad - 2, yy, rad * 2 + 4, 2 + i);
        }
      }
      int[] hs = new int[] { 38, 62, 48, 84, 56, 96, 70, 52, 88, 64, 100, 58, 76, 44, 66 };
      int x0 = (int)(Width * 0.50);
      int bw = (Width - x0) / hs.Length + 1;
      using (SolidBrush sk = new SolidBrush(Color.FromArgb(240, 12, 10, 28))) {
        for (int i = 0; i < hs.Length; i++) {
          int hh = hs[i] * Height / 230;
          g.FillRectangle(sk, x0 + i * bw, Height - hh, bw - 3, hh + 2);
        }
      }
      using (Pen pp = new Pen(Color.FromArgb(235, 10, 8, 24), 3f)) {
        int[] px = new int[] { 66, 88, 96 };
        int[] ph = new int[] { 120, 150, 100 };
        for (int k = 0; k < px.Length; k++) {
          int bx = Width * px[k] / 100; int by = Height + 4; int tx = bx - 10 + k * 6; int ty = Height - ph[k] * Height / 230;
          g.DrawCurve(pp, new Point[] { new Point(bx, by), new Point(bx + 8 - k * 4, (by + ty) / 2), new Point(tx, ty) });
          for (int f = -3; f <= 3; f++) {
            int ex = tx + f * 16; int ey = ty + 16 - Math.Abs(f) * 2;
            g.DrawCurve(pp, new Point[] { new Point(tx, ty), new Point(tx + f * 9, ty - 12 + Math.Abs(f) * 2), new Point(ex, ey + 8) });
          }
        }
      }
      using (SolidBrush st = new SolidBrush(Color.FromArgb(150, 255, 255, 255))) {
        int[] sx = new int[] { 52, 61, 70, 83, 90, 74, 57 };
        int[] sy = new int[] { 14, 30, 11, 22, 40, 52, 46 };
        for (int i = 0; i < sx.Length; i++) { g.FillEllipse(st, Width * sx[i] / 100, sy[i], 2, 2); }
      }
      Rectangle fadeL = new Rectangle(0, 0, (int)(Width * 0.58), Height);
      using (LinearGradientBrush fb = new LinearGradientBrush(fadeL, Color.FromArgb(255, 16, 12, 34), Color.FromArgb(0, 16, 12, 34), 0f)) { g.FillRectangle(fb, fadeL); }
      Rectangle fadeB = new Rectangle(0, Height - 46, Width, 46);
      using (LinearGradientBrush fb2 = new LinearGradientBrush(fadeB, Color.FromArgb(0, 18, 12, 38), Color.FromArgb(200, 18, 12, 38), 90f)) { g.FillRectangle(fb2, fadeB); }
      g.ResetClip();
    }
  }

  public class NovaButton : Control {
    public int Style = 0;      // 0 normalni, 1 hlavni (fialovy), 2 navigace
    public bool Active = false;
    public int Radius = 10;
    public int Icon = 0;
    private bool hot = false;
    private bool down = false;
    private void DrawLabel(Graphics g, Color col) {
      TextFormatFlags fl = TextFormatFlags.VerticalCenter | TextFormatFlags.NoPrefix;
      if (Icon > 0 && Text.Length > 0) {
        Size ts = TextRenderer.MeasureText(g, Text, Font);
        int isz = 18; int gap = 9; int total = isz + gap + ts.Width; int sx = (Width - total) / 2;
        Gfx.Icon(g, Icon, new Rectangle(sx, (Height - isz) / 2, isz, isz), col);
        TextRenderer.DrawText(g, Text, Font, new Rectangle(sx + isz + gap, 0, Width, Height), col, fl | TextFormatFlags.Left);
      } else {
        TextRenderer.DrawText(g, Text, Font, new Rectangle(0, 0, Width, Height), col, fl | TextFormatFlags.HorizontalCenter);
      }
    }
    public NovaButton() {
      SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor | ControlStyles.StandardClick | ControlStyles.StandardDoubleClick, true);
      SetStyle(ControlStyles.Selectable, false);
      BackColor = Color.Transparent;
      Cursor = Cursors.Hand;
    }
    protected override void OnMouseEnter(EventArgs e) { hot = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { hot = false; down = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnMouseDown(MouseEventArgs e) { if (e.Button == MouseButtons.Left) { down = true; Invalidate(); } base.OnMouseDown(e); }
    protected override void OnMouseUp(MouseEventArgs e) { down = false; Invalidate(); base.OnMouseUp(e); }
    protected override void OnEnabledChanged(EventArgs e) { Invalidate(); base.OnEnabledChanged(e); }
    protected override void OnPaint(PaintEventArgs e) { try { PaintCore(e); } catch (Exception ex) { Gfx.LastError = ex.ToString(); } }
    private void PaintCore(PaintEventArgs e) {
      if (Width < 3 || Height < 3) return;
      Graphics g = e.Graphics;
      Gfx.Quality(g);
      Rectangle r = new Rectangle(0, 0, Width - 1, Height - 1);
      Color fg = Color.FromArgb(238, 242, 255);
      if (Style == 2) {
        if (Active) {
          using (GraphicsPath p = Gfx.Round(r, Radius))
          using (LinearGradientBrush b = new LinearGradientBrush(r, Color.FromArgb(90, 168, 85, 247), Color.FromArgb(8, 168, 85, 247), 0f)) { g.FillPath(b, p); }
          using (SolidBrush ab = new SolidBrush(Color.FromArgb(168, 85, 247))) { g.FillRectangle(ab, 0, 9, 3, Height - 18); }
          fg = Color.White;
        } else {
          if (hot) {
            using (GraphicsPath p = Gfx.Round(r, Radius))
            using (SolidBrush b = new SolidBrush(Color.FromArgb(30, 40, 62))) { g.FillPath(b, p); }
            fg = Color.FromArgb(238, 242, 255);
          } else {
            fg = Color.FromArgb(147, 160, 186);
          }
        }
        int tx0 = 18;
        if (Icon > 0) { Gfx.Icon(g, Icon, new Rectangle(18, (Height - 20) / 2, 20, 20), fg); tx0 = 50; }
        if (Text.Length > 0) { TextRenderer.DrawText(g, Text, Font, new Rectangle(tx0, 0, Width - tx0, Height), fg, TextFormatFlags.VerticalCenter | TextFormatFlags.Left | TextFormatFlags.NoPrefix); }
        return;
      }
      if (Style == 3) {
        Color wa = hot ? Color.FromArgb(255, 255, 255) : Color.FromArgb(246, 246, 252);
        Color wb = down ? Color.FromArgb(168, 168, 190) : Color.FromArgb(198, 198, 218);
        Color wf = Color.FromArgb(18, 18, 30);
        if (!Enabled) { wa = Color.FromArgb(70, 74, 92); wb = Color.FromArgb(56, 60, 78); wf = Color.FromArgb(135, 140, 160); }
        using (GraphicsPath wp = Gfx.Round(r, Height / 2))
        using (LinearGradientBrush wbr = new LinearGradientBrush(r, wa, wb, 90f)) { g.FillPath(wbr, wp); }
        DrawLabel(g, wf);
        return;
      }
      Color c1; Color c2; Color border;
      if (Style == 1) {
        c1 = Color.FromArgb(124, 58, 237); c2 = Color.FromArgb(168, 85, 247); border = Color.FromArgb(192, 132, 252);
        if (hot) { c1 = Color.FromArgb(139, 82, 245); c2 = Color.FromArgb(192, 132, 252); }
        if (down) { c1 = Color.FromArgb(100, 45, 200); c2 = Color.FromArgb(140, 70, 220); }
        fg = Color.White;
      } else {
        c1 = hot ? Color.FromArgb(38, 50, 78) : Color.FromArgb(28, 37, 56);
        if (down) c1 = Color.FromArgb(22, 30, 48);
        c2 = c1;
        border = hot ? Color.FromArgb(90, 104, 150) : Color.FromArgb(43, 54, 80);
      }
      if (!Enabled) { c1 = Color.FromArgb(28, 33, 48); c2 = c1; border = Color.FromArgb(43, 54, 80); fg = Color.FromArgb(105, 115, 138); }
      using (GraphicsPath p = Gfx.Round(r, Radius)) {
        using (LinearGradientBrush b = new LinearGradientBrush(r, c1, c2, 0f)) { g.FillPath(b, p); }
        using (Pen pen = new Pen(border, 1f)) { g.DrawPath(pen, p); }
      }
      DrawLabel(g, fg);
    }
  }

  public class NovaToggle : Control {
    private bool chk = false;
    public event EventHandler CheckedChanged;
    public NovaToggle() {
      SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor | ControlStyles.StandardClick, true);
      SetStyle(ControlStyles.Selectable, false);
      BackColor = Color.Transparent;
      Cursor = Cursors.Hand;
      Size = new Size(48, 26);
    }
    public bool Checked {
      get { return chk; }
      set {
        if (chk != value) {
          chk = value;
          Invalidate();
          if (CheckedChanged != null) CheckedChanged(this, EventArgs.Empty);
        }
      }
    }
    protected override void OnClick(EventArgs e) { Checked = !Checked; base.OnClick(e); }
    protected override void OnPaint(PaintEventArgs e) { try { PaintCore(e); } catch (Exception ex) { Gfx.LastError = ex.ToString(); } }
    private void PaintCore(PaintEventArgs e) {
      if (Width < 6 || Height < 6) return;
      Graphics g = e.Graphics;
      Gfx.Quality(g);
      Rectangle r = new Rectangle(0, 0, Width - 1, Height - 1);
      using (GraphicsPath p = Gfx.Round(r, Height / 2)) {
        if (chk) {
          using (LinearGradientBrush b = new LinearGradientBrush(r, Color.FromArgb(124, 58, 237), Color.FromArgb(168, 85, 247), 0f)) { g.FillPath(b, p); }
        } else {
          using (SolidBrush b = new SolidBrush(Color.FromArgb(38, 48, 76))) { g.FillPath(b, p); }
          using (Pen pen = new Pen(Color.FromArgb(60, 72, 104), 1f)) { g.DrawPath(pen, p); }
        }
      }
      int d = Height - 8;
      int x = chk ? (Width - d - 4) : 4;
      using (SolidBrush kb = new SolidBrush(chk ? Color.White : Color.FromArgb(170, 180, 205))) { g.FillEllipse(kb, x, 4, d, d); }
    }
  }

  public class NovaSlider : Control {
    public int Minimum = 0;
    public int Maximum = 100;
    private int val = 0;
    private bool drag = false;
    public event EventHandler ValueChanged;
    public NovaSlider() {
      SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor, true);
      SetStyle(ControlStyles.Selectable, false);
      BackColor = Color.Transparent;
      Cursor = Cursors.Hand;
      Size = new Size(400, 30);
    }
    public int Value {
      get { return val; }
      set {
        int v = Math.Max(Minimum, Math.Min(Maximum, value));
        if (v != val) {
          val = v;
          Invalidate();
          if (ValueChanged != null) ValueChanged(this, EventArgs.Empty);
        }
      }
    }
    private void SetFromX(int x) {
      int pad = 12;
      double span = Width - 2 * pad;
      if (span < 1) return;
      double f = (x - pad) / span;
      Value = Minimum + (int)Math.Round(f * (Maximum - Minimum));
    }
    protected override void OnMouseDown(MouseEventArgs e) { if (e.Button == MouseButtons.Left) { drag = true; SetFromX(e.X); } base.OnMouseDown(e); }
    protected override void OnMouseMove(MouseEventArgs e) { if (drag) SetFromX(e.X); base.OnMouseMove(e); }
    protected override void OnMouseUp(MouseEventArgs e) { drag = false; base.OnMouseUp(e); }
    protected override void OnPaint(PaintEventArgs e) { try { PaintCore(e); } catch (Exception ex) { Gfx.LastError = ex.ToString(); } }
    private void PaintCore(PaintEventArgs e) {
      if (Width < 30 || Height < 10) return;
      Graphics g = e.Graphics;
      Gfx.Quality(g);
      int pad = 12;
      int cy = Height / 2;
      double f = (Maximum > Minimum) ? (double)(val - Minimum) / (double)(Maximum - Minimum) : 0.0;
      int tx = pad + (int)(f * (Width - 2 * pad));
      Rectangle track = new Rectangle(pad, cy - 3, Width - 2 * pad, 6);
      using (GraphicsPath p = Gfx.Round(track, 3))
      using (SolidBrush b = new SolidBrush(Color.FromArgb(38, 48, 76))) { g.FillPath(b, p); }
      Rectangle fill = new Rectangle(pad, cy - 3, Math.Max(6, tx - pad), 6);
      using (GraphicsPath p = Gfx.Round(fill, 3))
      using (LinearGradientBrush b = new LinearGradientBrush(new Rectangle(pad, cy - 3, Math.Max(8, Width - 2 * pad), 6), Color.FromArgb(34, 211, 238), Color.FromArgb(168, 85, 247), 0f)) { g.FillPath(b, p); }
      using (SolidBrush kb = new SolidBrush(Color.White)) { g.FillEllipse(kb, tx - 10, cy - 10, 20, 20); }
      using (Pen pen = new Pen(Color.FromArgb(168, 85, 247), 3f)) { g.DrawEllipse(pen, tx - 8, cy - 8, 16, 16); }
    }
  }

  public class NovaIcon : Control {
    public int Id = 0;
    public Color Col = Color.FromArgb(190, 170, 255);
    public NovaIcon() {
      SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.SupportsTransparentBackColor, true);
      SetStyle(ControlStyles.Selectable, false);
      BackColor = Color.Transparent;
      Size = new Size(24, 24);
    }
    protected override void OnPaint(PaintEventArgs e) {
      try {
        if (Width < 6 || Height < 6) return;
        Gfx.Quality(e.Graphics);
        Gfx.Icon(e.Graphics, Id, new Rectangle(2, 2, Width - 4, Height - 4), Col);
      } catch (Exception ex) { Gfx.LastError = ex.ToString(); }
    }
  }

  public class NovaPage : Panel {
    public NovaPage() {
      SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
    }
    protected override void OnScroll(ScrollEventArgs se) { base.OnScroll(se); Invalidate(true); }
    protected override void OnMouseWheel(MouseEventArgs e) { base.OnMouseWheel(e); Invalidate(true); }
    protected override void OnPaintBackground(PaintEventArgs e) {
      try {
        Rectangle r = ClientRectangle;
        if (r.Width > 4 && r.Height > 4) { Gfx.Quality(e.Graphics); Gfx.Backdrop(e.Graphics, r); }
      } catch (Exception ex) { Gfx.LastError = ex.ToString(); }
    }
  }
}

'@
    $sha = [System.Security.Cryptography.SHA1]::Create()
    $hash = ([BitConverter]::ToString($sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($uiSrc))) -replace '-', '').Substring(0, 10)
    $dllDir = Join-Path $env:LOCALAPPDATA 'NovaLauncherByNoxx'
    New-Item -ItemType Directory -Force $dllDir | Out-Null
    $dll = Join-Path $dllDir ('NovaUI_' + $hash + '.dll')
    if (-not (Test-Path $dll)) {
        try {
            Add-Type -TypeDefinition $uiSrc -ReferencedAssemblies @('System.Windows.Forms', 'System.Drawing') -OutputAssembly $dll -ErrorAction Stop
            Write-Log 'C# zkompilovano do DLL'
        } catch {
            Write-Log ('C# DLL selhalo: ' + $_.Exception.Message)
            Remove-Item $dll -ErrorAction SilentlyContinue
        }
    }
    if (-not ('NovaUI.NovaCard' -as [type])) {
        if (Test-Path $dll) { Add-Type -Path $dll -ErrorAction Stop }
        else { Add-Type -TypeDefinition $uiSrc -ReferencedAssemblies @('System.Windows.Forms', 'System.Drawing') -ErrorAction Stop }
    }
    $script:fancy = [bool]('NovaUI.NovaCard' -as [type])
} catch { Write-Log ('UI knihovna nedostupna, pouzivam zakladni vzhled: ' + $_.Exception.Message) } }
Write-Log ('fancy=' + $script:fancy)
try { [System.Windows.Forms.Application]::DoEvents() } catch {}

# ---------------- Konfigurace ----------------
$script:cfgDir = Join-Path $env:APPDATA 'NovaLauncherByNoxx'
$script:cfgFile = Join-Path $script:cfgDir 'nova-settings.json'
$script:hwFile = Join-Path $script:cfgDir 'hw-cache.json'
$script:cfg = @{ runtime_dir = ''; game_exe = ''; preset = 'stable'; resolution = '1280x720'; frame_rate = '30'; lighting_profile = $true
    skip_pipelines = $false; low_vram = $true; light_effects = $true; use_run_pascal = $false; safe_mode = $false
    extra_env = ''; panel_scale = '125%'; overlay_theme = ''
    close_after = $false; fg_mode = $false; adaptive_mip = $false; workers = $false; keep_pipes = $false; becores = $false
    disk_cache = 'Auto (8 GB)'; gpu_pref = $true; vram_custom = $false; vram_gb = 0; ram_custom = $false; ram_gb = 0; tex_boost = $false; fast_start = $false; prio_high = $false; shadows_far = $false; render_scale = ''; cache_dir = ''; hitch_log = $false; lang = '' }
if (Test-Path $script:cfgFile) {
    try {
        $jj = Get-Content $script:cfgFile -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($pp in $jj.PSObject.Properties) { $script:cfg[$pp.Name] = $pp.Value }
    } catch {}
}
function Save-Cfg {
    try {
        New-Item -ItemType Directory -Force $script:cfgDir | Out-Null
        ($script:cfg | ConvertTo-Json) | Set-Content $script:cfgFile -Encoding UTF8
    } catch {}
}

# ---------------- Detekce hardware ----------------
function Get-Vendor($n) {
    $l = ([string]$n).ToLower()
    if ($l -match 'nvidia|geforce|gtx|rtx|quadro') { return 'NVIDIA' }
    if ($l -match 'amd|radeon') { return 'AMD' }
    if ($l -match 'intel') { return 'Intel' }
    return 'Jiná'
}
function Get-NvDriver($v) {
    $p = ([string]$v).Split('.')
    if ($p.Count -lt 4) { return '' }
    $s = $p[2] + $p[3]
    if ($s.Length -lt 5) { return '' }
    $s = $s.Substring($s.Length - 5)
    return $s.Substring(0, 3) + '.' + $s.Substring(3)
}
function Get-HW {
    $h = @{ gpu = 'nenalezena'; vram = 0.0; vramEst = $false; nv = ''; vendor = '?'; cpu = '?'; cores = 0; threads = 0; ram = 0.0; os = ''; build = 0; avx2 = $false; all = @() }
    try { $h.avx2 = [Nova.Native]::IsProcessorFeaturePresent(40) } catch {}
    try {
        $vr = @{}
        try {
            $base = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11cd-bfc1-08002be10318}')
            if ($base) {
                foreach ($sn in $base.GetSubKeyNames()) {
                    try {
                        $rk = $base.OpenSubKey($sn)
                        if ($rk) {
                            $dd = $rk.GetValue('DriverDesc'); $qq = $rk.GetValue('HardwareInformation.qwMemorySize')
                            if ($dd -and $null -ne $qq) {
                                if ($qq -is [byte[]]) { $qq = [BitConverter]::ToUInt64((@($qq) + (New-Object byte[] 8))[0..7], 0) }
                                $vr[[string]$dd] = [double]$qq
                            }
                        }
                    } catch {}
                }
            }
        } catch { Write-Log ('registry VRAM: ' + $_.Exception.Message) }
        $smiVram = $null
        try {
            foreach ($sp in @((Join-Path $env:SystemRoot 'System32\nvidia-smi.exe'), (Join-Path $env:ProgramFiles 'NVIDIA Corporation\NVSMI\nvidia-smi.exe'))) {
                if (Test-Path $sp) {
                    $so = & $sp '--query-gpu=name,memory.total' '--format=csv,noheader,nounits' 2>$null
                    $first = @($so)[0]
                    if ($first -and ([string]$first).Contains(',')) { $parts = ([string]$first).Split(','); $smiVram = [math]::Round([double]($parts[1].Trim()) / 1024, 1) }
                    break
                }
            }
        } catch { Write-Log ('nvidia-smi: ' + $_.Exception.Message) }
        $best = $null
        foreach ($g in @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue)) {
            $n = [string]$g.Name
            $est = $false
            if ($vr.ContainsKey($n)) { $v = $vr[$n] }
            else { $v = [double]$g.AdapterRAM; if ($v -ge (4GB - 64MB)) { $est = $true } }
            $gb = [math]::Round($v / 1GB, 1)
            if ((Get-Vendor $n) -eq 'NVIDIA' -and $smiVram) { $gb = $smiVram; $est = $false }
            $o = @{ name = $n; vendor = (Get-Vendor $n); vram = $gb; est = $est; driver = [string]$g.DriverVersion; nv = '' }
            if ($o.vendor -eq 'NVIDIA') { $o.nv = Get-NvDriver $g.DriverVersion }
            $h.all += , $o
            if ($null -eq $best -or ($o.vendor -eq 'NVIDIA' -and $best.vendor -ne 'NVIDIA') -or ($o.vendor -eq $best.vendor -and $o.vram -gt $best.vram)) { $best = $o }
        }
        if ($best) { $h.gpu = $best.name; $h.vram = $best.vram; $h.nv = $best.nv; $h.vendor = $best.vendor; $h.vramEst = $best.est }
    } catch { Write-Log ('GPU detekce: ' + $_.Exception.Message) }
    try {
        $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
        $h.cpu = (([string]$cpu.Name).Trim() -replace '\(R\)|\(TM\)|CPU', '' -replace '\s+', ' ').Trim()
        $h.cores = [int]$cpu.NumberOfCores; $h.threads = [int]$cpu.NumberOfLogicalProcessors
        $cs = Get-CimInstance Win32_ComputerSystem
        $h.ram = [math]::Round([double]$cs.TotalPhysicalMemory / 1GB, 1)
        $os = Get-CimInstance Win32_OperatingSystem
        $h.os = [string]$os.Caption; $h.build = [int]$os.BuildNumber
    } catch {}
    return $h
}
$script:hw = @{ gpu = 'detekuji...'; vram = 0.0; vramEst = $false; nv = ''; vendor = '?'; cpu = '...'; cores = 0; threads = 0; ram = 0.0; os = ''; build = 0; avx2 = $false; all = @() }
if (Test-Path $script:hwFile) {
    try {
        $hj = Get-Content $script:hwFile -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($pp in $hj.PSObject.Properties) { $script:hw[$pp.Name] = $pp.Value }
        $script:hwFromCache = $true
    } catch {}
}

function Find-Runtime {
    $c = @()
    try {
        $exeDir = Split-Path -Parent ([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName)
        $c += $exeDir, (Split-Path -Parent $exeDir)
    } catch {}
    $roots = @("$env:USERPROFILE\Downloads", "$env:USERPROFILE\Desktop", "$env:USERPROFILE\Documents", 'C:\', 'D:\', 'C:\Games', 'D:\Games')
    foreach ($r in $roots) {
        if (Test-Path $r) { $c += @(Get-ChildItem $r -Directory -Filter '*vodka*' -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }) }
    }
    foreach ($d in $c) {
        if ($d -and (Test-Path (Join-Path $d 'vodka.exe'))) { return $d }
        if ($d -and (Test-Path $d)) {
            $sub = Get-ChildItem $d -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName 'vodka.exe') } | Select-Object -First 1
            if ($sub) { return $sub.FullName }
        }
    }
    return ''
}

function Get-Info {
    $g = [string]$script:hw.gpu
    $pascal = ($g -match 'GTX\s*10\d\d') -or ($g -match 'TITAN X')
    $g1060 = $g -match 'GTX\s*1060'
    $three = $g1060 -and (($g -match '3\s*GB') -or ((-not $script:hw.vramEst) -and [double]$script:hw.vram -gt 0 -and [double]$script:hw.vram -lt 4.5))
    $short = $g -replace 'NVIDIA |GeForce ', ''
    return @{ pascal = $pascal; g1060 = $g1060; three = $three; short = $short }
}
function Get-Checks {
    $h = $script:hw; $i = Get-Info; $r = @()
    $lv = 'warn'; if ([int]$h.build -ge 18363) { $lv = 'ok' } elseif ([int]$h.build -gt 0) { $lv = 'bad' }
    $r += , @('Windows 10 1909+ x64', $lv, "$($h.os) (build $($h.build))")
    $lv = 'bad'; if ($h.avx2) { $lv = 'ok' }
    $r += , @((T 'Procesor s AVX2'), $lv, [string]$h.cpu)
    $lv = 'bad'; if ($h.vendor -eq 'NVIDIA') { $lv = 'ok' }
    $r += , @((T 'Grafika NVIDIA'), $lv, [string]$h.gpu)
    if ($h.vendor -eq 'NVIDIA') {
        $lv = 'warn'; $d = (T 'Novější karta, Pascal profil není nutný'); if ($i.pascal) { $lv = 'ok'; $d = (T 'Pascal profil dává smysl') }
        $r += , @((T 'Řada GTX 10 (Pascal)'), $lv, $d)
        if ($h.vramEst) { $r += , @((T 'VRAM min. 6 GB'), 'warn', (T 'Přesná hodnota nezjištěna (Windows hlásí nejvýš 4 GB). Pomůže ovladač NVIDIA s nvidia-smi.')) }
        else {
            $lv = 'warn'; if ([double]$h.vram -ge 6) { $lv = 'ok' } elseif ([double]$h.vram -gt 0) { $lv = 'bad' }
            $r += , @((T 'VRAM min. 6 GB'), $lv, "$($h.vram) GB")
        }
        if ($i.g1060) {
            if ($i.three) { $r += , @((T 'GTX 1060 podpora'), 'bad', (T 'Verze 3 GB nemá dost paměti')) }
            else { $r += , @((T 'GTX 1060 podpora'), 'warn', (T 'Autoři testovali GTX 1080 Ti; 1060 (6 GB) je na hraně')) }
        }
        if ($h.nv) {
            $lv = 'warn'; if ([int]([string]$h.nv).Split('.')[0] -ge 550) { $lv = 'ok' }
            $r += , @((T 'Ovladač NVIDIA'), $lv, ((T (T 'verze')) + ' ' + $h.nv))
        }
    }
    $lv = 'bad'; if ([double]$h.ram -ge 15.5) { $lv = 'ok' } elseif ([double]$h.ram -ge 11) { $lv = 'warn' }
    $r += , @((T 'RAM min. 16 GB (doporučeno)'), $lv, "$($h.ram) GB")
    if ($null -eq $script:commitGB) {
        try { $os = Get-CimInstance Win32_OperatingSystem; $script:commitGB = [math]::Round([double]$os.TotalVirtualMemorySize / 1048576, 1) } catch { $script:commitGB = 0 }
    }
    if ([double]$script:commitGB -gt 0) {
        $lv = 'warn'; $dd = (T 'Malá virtuální paměť: kompilace pipeline pak zpomaluje nebo se zasekne. Zvětši pagefile na SSD (Opravy, krok 6).')
        if ([double]$script:commitGB -ge 28) { $lv = 'ok'; $dd = '' }
        $r += , @((T 'Virtuální paměť (RAM + pagefile) min. 28 GB'), $lv, ("$($script:commitGB) GB " + $dd).Trim())
    }
    return $r
}
function Get-Verdict {
    $c = Get-Checks
    if (@($c | Where-Object { $_[1] -eq 'bad' }).Count -gt 0) { return @('bad', (T 'Nesplňuje požadavky')) }
    if (@($c | Where-Object { $_[1] -eq 'warn' }).Count -gt 0) { return @('warn', (T 'Upozornění')) }
    return @('ok', (T 'Připraveno'))
}

$script:presets = [ordered]@{
    stable  = @{ n = 'Stabilní 720p'; d = '1280x720, 30 FPS. Bezpečné nastavení pro GTX 1060.'; resolution = '1280x720'; frame_rate = '30'; lighting_profile = $true; skip_pipelines = $false; low_vram = $true; light_effects = $true; safe_mode = $false; fg_mode = $false; shadows_far = $false; render_scale = ''; adaptive_mip = $true }
    fg60    = @{ n = 'Plynulé 60 FPS'; d = 'Render 20 FPS + frame generation 3x (nastav v F10 nebo níže).'; resolution = '1280x720'; frame_rate = '20'; lighting_profile = $true; skip_pipelines = $false; low_vram = $true; light_effects = $true; safe_mode = $false; fg_mode = $true; shadows_far = $false; render_scale = ''; adaptive_mip = $true }
    quality = @{ n = 'Vyvážený 1080p'; d = 'Výstup 1920x1080, render 2/3 (uvnitř 720p). Méně kostičkované než 0.5; jen s vypnutým upscalerem.'; resolution = '1920x1080'; frame_rate = '30'; lighting_profile = $true; skip_pipelines = $false; low_vram = $true; light_effects = $true; safe_mode = $false; fg_mode = $false; shadows_far = $false; render_scale = '2/3'; adaptive_mip = $true }
    safe    = @{ n = 'Čistý start'; d = 'Žádné úpravy. Pro hledání potíží (jen hlavy / menu).'; resolution = '1280x720'; frame_rate = '30'; safe_mode = $true; fg_mode = $false; shadows_far = $false; render_scale = '' }
    fps     = @{ n = 'Maximum FPS'; d = '720p, render 0.5, bez efektů a stínů v dálce + frame generation 3x (zobrazí ~3x víc snímků).'; resolution = '1280x720'; frame_rate = '20'; lighting_profile = $true; skip_pipelines = $false; low_vram = $true; light_effects = $true; safe_mode = $false; fg_mode = $true; shadows_far = $true; render_scale = '0.5'; adaptive_mip = $true }
}

# ---------------- UI pomocne funkce ----------------
if (-not $script:cfg.ContainsKey('cfg_ver') -or [int]$script:cfg.cfg_ver -lt 11) {
    $script:cfg.tex_boost = $false; $script:cfg.fast_start = $false; $script:cfg.prio_high = $false
    $script:cfg.shadows_far = $false; $script:cfg.ram_custom = $false
    if ([string]$script:cfg.disk_cache -eq '32 GB') { $script:cfg.disk_cache = 'Auto (8 GB)' }
    $script:cfg.cfg_ver = 11
}
if ([string]$script:cfg.resolution -in @('1280x800', '1680x1050')) { $script:cfg.resolution = '1920x1080'; if (-not [string]$script:cfg.render_scale -or [string]$script:cfg.render_scale -eq 'Auto') { $script:cfg.render_scale = '0.9' } }
if ([string]$script:cfg.resolution -in @('1600x900', '960x540')) { $script:cfg.resolution = '1280x720'
}
# ---------------- Preklad ----------------
$script:EN = New-Object System.Collections.Hashtable ([System.StringComparer]::Ordinal)
$script:EN['Grafika & F10'] = 'Graphics & F10'
$script:EN['Výkon & VRAM'] = 'Performance & VRAM'
$script:EN['Opravy & logy'] = 'Fixes & logs'
$script:EN['Domů'] = 'Home'
$script:EN['Systém'] = 'System'
$script:EN['Cesty'] = 'Paths'
$script:EN['Sestavení'] = 'Build'
$script:EN['Profil'] = 'Profile'
$script:EN['Profil: '] = 'Profile: '
$script:EN['Načítám...'] = 'Loading...'
$script:EN['detekuji...'] = 'detecting...'
$script:EN['Detekuji...'] = 'Detecting...'
$script:EN['Pracuji...'] = 'Working...'
$script:EN['Stav'] = 'Status'
$script:EN['Grafika'] = 'Graphics'
$script:EN['Rozlišení'] = 'Resolution'
$script:EN['Cílové FPS'] = 'Target FPS'
$script:EN['Hrát'] = 'Play'
$script:EN['Zastavit'] = 'Stop'
$script:EN['Zkontrolovat instalaci'] = 'Check installation'
$script:EN['Rychlé nastavení'] = 'Quick settings'
$script:EN['Složka hry a profil'] = 'Game folder and profile'
$script:EN['Připojeno · Změnit'] = 'Connected · Change'
$script:EN['Nepřipojeno · Nastavit'] = 'Not connected · Set up'
$script:EN['Zavřít launcher po spuštění'] = 'Close launcher after start'
$script:EN['Okno se zavře, jakmile se spustí herní proces.'] = 'The window closes as soon as the game process starts.'
$script:EN['Složky a nástroje'] = 'Folders and tools'
$script:EN['Logy'] = 'Logs'
$script:EN['Shader cache'] = 'Shader cache'
$script:EN['shader cache'] = 'shader cache'
$script:EN['Nastavení'] = 'Settings'
$script:EN['nastavení'] = 'settings'
$script:EN['Složka hry'] = 'Game folder'
$script:EN['hry'] = 'game'
$script:EN['Nejdřív nastav herní soubor v záložce Cesty.'] = 'Set the game file in the Paths tab first.'
$script:EN['PŘEDNASTAVENÍ'] = 'PRESETS'
$script:EN['OBRAZ'] = 'DISPLAY'
$script:EN['Výstupní rozlišení'] = 'Output resolution'
$script:EN['Cílový reálný FPS'] = 'Target real FPS'
$script:EN['Velikost FPS panelu (klávesa F9 ve hře)'] = 'FPS panel size (F9 key in game)'
$script:EN['Motiv overlaye (LARP_OVERLAY_THEME, volitelné)'] = 'Overlay theme (LARP_OVERLAY_THEME, optional)'
$script:EN['FUNKCE'] = 'FEATURES'
$script:EN['Pascal lighting profil'] = 'Pascal lighting profile'
$script:EN['Náhrada nepodporovaného ray-tracingu (ambient světlo). Pro GTX 10 zapnout.'] = 'Replacement for unsupported ray tracing (ambient light). Turn on for GTX 10.'
$script:EN['Úsporný režim paměti'] = 'Memory saving mode'
$script:EN['Menší kopírovací buffery a ochrana RAM při jejím nedostatku (GTX 1060 / do 8 GB).'] = 'Smaller copy buffers and RAM protection when memory is low (GTX 1060 / up to 8 GB).'
$script:EN['Vypnout náročné efekty'] = 'Disable heavy effects'
$script:EN['Hloubka ostrosti, vinětace, tmavé okraje, tepelný třas. Více FPS.'] = 'Depth of field, vignette, dark edges, heat haze. More FPS.'
$script:EN['Přeskočit vybrané pipeline (pokročilé)'] = 'Skip selected pipelines (advanced)'
$script:EN['Starý obejít z návodů komunity. Může způsobit chyby vykreslování, nech vypnuté.'] = 'Old workaround from community guides. May cause rendering bugs, keep it off.'
$script:EN['Čistý start'] = 'Clean start'
$script:EN['Vypne všechny úpravy Novy. Spustí hru jen s rozlišením a FPS.'] = 'Turns off all Nova tweaks. Starts the game with only resolution and FPS.'
$script:EN['Použít oficiální Run-Pascal.cmd'] = 'Use the official Run-Pascal.cmd'
$script:EN['Pokud existuje ve složce PascalVODKA, použije ladění autorů místo nastavení Novy.'] = 'If it exists in the PascalVODKA folder, uses the authors tuning instead of Nova settings.'
$script:EN['DALŠÍ PROMĚNNÉ (jedna na řádek, jen LARP_*)'] = 'EXTRA VARIABLES (one per line, LARP_* only)'
$script:EN['Upscaler a frame generation se nastavují ve hře klávesou F10. F9 zobrazí výkonnostní panel (FPS).'] = 'Upscaler and frame generation are set in game with the F10 key. F9 shows the performance panel (FPS).'
$script:EN['Uložit nastavení'] = 'Save settings'
$script:EN['Nastavení uloženo.'] = 'Settings saved.'
$script:EN['Stabilní 720p'] = 'Stable 720p'
$script:EN['1280x720, 30 FPS. Bezpečné nastavení pro GTX 1060.'] = '1280x720, 30 FPS. Safe setting for GTX 1060.'
$script:EN['Plynulé 60 FPS'] = 'Smooth 60 FPS'
$script:EN['Render 20 FPS + frame generation 3x (nastav v F10 nebo níže).'] = 'Render 20 FPS + frame generation 3x (set in F10 or below).'
$script:EN['Kvalita 1080p'] = 'Quality 1080p'
$script:EN['1920x1080, 30 FPS. Pro silnější karty (8 GB+).'] = '1920x1080, 30 FPS. For stronger cards (8 GB+).'
$script:EN['Žádné úpravy. Pro hledání potíží (jen hlavy / menu).'] = 'No tweaks. For troubleshooting (heads only / menu only).'
$script:EN['AUTOMATICKÁ OPTIMALIZACE'] = 'AUTOMATIC OPTIMIZATION'
$script:EN['Nastaví doporučené volby podle zjištěné grafiky, VRAM, procesoru a RAM. Nic neměří; používá jen volby, které PascalVODKA dokumentuje.'] = 'Sets recommended options based on detected GPU, VRAM, CPU and RAM. It measures nothing; it only uses options documented by PascalVODKA.'
$script:EN['Optimalizovat pro mou kartu'] = 'Optimize for my card'
$script:EN['VRAM PROFIL'] = 'VRAM PROFILE'
$script:EN['Vlastní cíl pro využití VRAM'] = 'Custom VRAM usage target'
$script:EN['Posuvník níž upraví volby, které šetří paměť grafiky.'] = 'The slider below adjusts options that save graphics memory.'
$script:EN['RAM PROFIL'] = 'RAM PROFILE'
$script:EN['Vlastní cíl pro využití RAM'] = 'Custom RAM usage target'
$script:EN['Posuvník níž určí, jak agresivně se šetří systémová paměť.'] = 'The slider below sets how aggressively system memory is saved.'
$script:EN['STREAMOVÁNÍ TEXTUR A NAČÍTÁNÍ'] = 'TEXTURE STREAMING AND LOADING'
$script:EN['Rychlejší streamování textur (experimentální)'] = 'Faster texture streaming (experimental)'
$script:EN['LARP_ADAPTIVE_MIP_LIMITS: po pomalých snímcích povolí až 4x víc požadavků na textury. Proti pop-inu.'] = 'LARP_ADAPTIVE_MIP_LIMITS: after slow frames allows up to 4x more texture requests. Against pop-in.'
$script:EN['Omezit pipeline workery na 2'] = 'Limit pipeline workers to 2'
$script:EN['LARP_IN_WORLD_PIPELINE_WORKERS=2: méně zátěže CPU při kompilaci ve hře (slabší procesory).'] = 'LARP_IN_WORLD_PIPELINE_WORKERS=2: less CPU load while compiling in game (weaker CPUs).'
$script:EN['Držet pipeline v RAM'] = 'Keep pipelines in RAM'
$script:EN['LARP_KEEP_GRAPHICS_PIPELINES=base: plynulejší scény, ale delší start a víc RAM (jen 16 GB+).'] = 'LARP_KEEP_GRAPHICS_PIPELINES=base: smoother scenes, but longer start and more RAM (16 GB+ only).'
$script:EN['Vypnout efektivní jádra na pozadí'] = 'Disable efficiency cores in background'
$script:EN['LARP_BG_ECORES=0: jen pro hybridní procesory Intel (P + E jádra), když hra sekuje.'] = 'LARP_BG_ECORES=0: only for hybrid Intel CPUs (P + E cores) when the game stutters.'
$script:EN['Textury: GTX 1060 režim (doporučeno)'] = 'Textures: GTX 1060 mode (recommended)'
$script:EN['Experimentální: zapne streamování textur a šetrné buffery. Když textury chybí nebo se nenačítají, VYPNI.'] = 'Experimental: turns on texture streaming and gentle copy buffers. If textures are missing or do not load, TURN OFF.'
$script:EN['Disková cache textur (LARP_DSTORAGE_ZLIB_CAP_MB). Větší cache = rychlejší opakované načítání, ale zabírá disk.'] = 'Texture disk cache (LARP_DSTORAGE_ZLIB_CAP_MB). Bigger cache = faster repeated loading, but uses disk space.'
$script:EN['RYCHLÉ NAČÍTÁNÍ'] = 'FAST LOADING'
$script:EN['Rychlý start hry (líné pipeline)'] = 'Fast game start (lazy pipelines)'
$script:EN['LARP_LAZY_PIPELINES=1: kratší start, ale může způsobit nenačtené textury a objekty. Když chybí textury, VYPNI.'] = 'LARP_LAZY_PIPELINES=1: shorter start, but may cause missing textures and objects. If textures are missing, TURN OFF.'
$script:EN['Vyšší priorita procesu hry'] = 'Higher game process priority'
$script:EN['Po spuštění nastaví vodka.exe prioritu Nadprůměrná, aby se při načítání víc dostalo na CPU.'] = 'After start sets vodka.exe to Above normal priority so it gets more CPU while loading.'
$script:EN['Auto (8 GB)'] = 'Auto (8 GB)'
$script:EN['Vysoký výkon GPU pro vodka.exe'] = 'High performance GPU for vodka.exe'
$script:EN['Nastaví Windows, aby vodka.exe používal výkonnou grafiku (užitečné u notebooků se dvěma GPU).'] = 'Makes Windows use the high performance GPU for vodka.exe (useful on laptops with two GPUs).'
$script:EN['Zapnout plán napájení Vysoký výkon'] = 'Enable High performance power plan'
$script:EN['VÍC FPS: FRAME GENERATION'] = 'MORE FPS: FRAME GENERATION'
$script:EN['Režim 60 FPS (render 20 + MVFG 3x)'] = '60 FPS mode (render 20 + MVFG 3x)'
$script:EN['Hra se renderuje na 20 FPS a dopočítá se na 60. Takto to doporučují autoři pro GTX 10.'] = 'The game renders at 20 FPS and is extended to 60. The authors recommend this for GTX 10.'
$script:EN['Nova při zapnutí nastaví cílový FPS na 20 a LARP_FG_TURN_RESET=8. Do settings.ini zapíše frame_generator = mvfg a frame_generation = 3x (záloha souboru se vytvoří).'] = 'When enabled, Nova sets the target FPS to 20 and LARP_FG_TURN_RESET=8. It writes frame_generator = mvfg and frame_generation = 3x to settings.ini (a backup is created).'
$script:EN['Zapsat do settings.ini'] = 'Write to settings.ini'
$script:EN['Otevřít settings.ini'] = 'Open settings.ini'
$script:EN['Grafická karta'] = 'Graphics card'
$script:EN['Procesor'] = 'Processor'
$script:EN['Paměť RAM'] = 'RAM'
$script:EN['KONTROLA POŽADAVKŮ'] = 'REQUIREMENTS CHECK'
$script:EN['Znovu detekovat'] = 'Detect again'
$script:EN['NEVIDÍŠ SVĚT, JEN HLAVY A ESC MENU? Projdi kroky popořadě:'] = 'CAN NOT SEE THE WORLD, ONLY HEADS AND THE ESC MENU? Go through the steps in order:'
$script:EN['1. Zkontroluj instalaci (scripts\check-install.ps1 z PascalVODKA)'] = '1. Check the installation (scripts\check-install.ps1 from PascalVODKA)'
$script:EN['Spustit kontrolu'] = 'Run check'
$script:EN['Zobrazit cesty (vodka config)'] = 'Show paths (vodka config)'
$script:EN['2. Čistý start: vypne úpravy Novy, hra běží s výchozím nastavením'] = '2. Clean start: turns off Nova tweaks, the game runs with defaults'
$script:EN['Zapnout čistý start'] = 'Enable clean start'
$script:EN['Čistý start zapnut. Zkus hru spustit.'] = 'Clean start enabled. Try starting the game.'
$script:EN['3. Předkompiluj shadery (10-30 min, jednou). Odstraní většinu sekání a pop-inu.'] = '3. Precompile shaders (10-30 min, once). Removes most stutter and pop-in.'
$script:EN['Předkompilovat shadery'] = 'Precompile shaders'
$script:EN['4. Smaž shader cache (když je poškozená po aktualizaci), pak udělej krok 3'] = '4. Delete the shader cache (if damaged after an update), then do step 3'
$script:EN['Smazat cache\shaders'] = 'Delete cache\shaders'
$script:EN['Otevřít složku PascalVODKA'] = 'Open PascalVODKA folder'
$script:EN['Zapisovat záseky do logu'] = 'Log hitches'
$script:EN['LARP_HITCH_MS=100: zaloguje každý snímek delší než 100 ms včetně rozpisu. Pro hledání příčiny sekání.'] = 'LARP_HITCH_MS=100: logs every frame longer than 100 ms with a breakdown. For finding the cause of stutter.'
$script:EN['SLOŽKA PASCALVODKA (obsahuje vodka.exe)'] = 'PASCALVODKA FOLDER (contains vodka.exe)'
$script:EN['Vyber složku PascalVODKA (obsahuje vodka.exe)'] = 'Choose the PascalVODKA folder (contains vodka.exe)'
$script:EN['HERNÍ SOUBOR (game_scarlett_master.exe)'] = 'GAME FILE (game_scarlett_master.exe)'
$script:EN['Vyber game_scarlett_master.exe'] = 'Choose game_scarlett_master.exe'
$script:EN['Herní soubor (*.exe)|*.exe'] = 'Game file (*.exe)|*.exe'
$script:EN['Procházet'] = 'Browse'
$script:EN['Uložit cesty'] = 'Save paths'
$script:EN['Cesty uloženy.'] = 'Paths saved.'
$script:EN['PascalVODKA nemá pevný limit RAM. Posuvník vybere jen dokumentované volby: '] = 'PascalVODKA has no fixed RAM limit. The slider only picks documented options: '
$script:EN['pro '] = 'for '
$script:EN[' GB se nic nemění.'] = ' GB nothing changes.'
$script:EN[' Pozor: máš jen '] = ' Warning: you only have '
$script:EN[' GB RAM, víc nastavovat nemá smysl.'] = ' GB of RAM, setting more makes no sense.'
$script:EN['PascalVODKA nemá pevný limit VRAM. Posuvník nastaví jen volby, které šetří paměť: '] = 'PascalVODKA has no fixed VRAM limit. The slider only sets options that save memory: '
$script:EN[' GB a víc se nic nemění (plná kvalita).'] = ' GB and more nothing changes (full quality).'
$script:EN['. Škálování vykreslování platí jen při vypnutém upscaleru.'] = '. Render scaling only applies when the upscaler is off.'
$script:EN[' Pozor: nastavuješ víc, než má tvá karta ('] = ' Warning: you set more than your card has ('
$script:EN[' GB), to nepomůže.'] = ' GB), that will not help.'
$script:EN['Nepodařilo se zjistit grafiku NVIDIA. Otevři Systém a klikni na Znovu detekovat.'] = 'Could not detect an NVIDIA graphics card. Open System and click Detect again.'
$script:EN['Vypnuty náročné efekty, zapnuto rychlejší streamování textur a vysoký výkon GPU.'] = 'Heavy effects off, faster texture streaming and high performance GPU on.'
$script:EN['Rozlišení 1920x1080, 30 FPS (karta má 8 GB+).'] = 'Resolution 1920x1080, 30 FPS (card has 8 GB+).'
$script:EN['Rozlišení 1280x720, render 20 FPS + frame generation 3x (60 FPS).'] = 'Resolution 1280x720, render 20 FPS + frame generation 3x (60 FPS).'
$script:EN['VRAM profil nastaven na '] = 'VRAM profile set to '
$script:EN['RAM profil nastaven na '] = 'RAM profile set to '
$script:EN[' GB, textury v režimu pro slabší kartu.'] = ' GB, textures in weaker-card mode.'
$script:EN['Pipeline workery omezeny na 2 (procesor má '] = 'Pipeline workers limited to 2 (CPU has '
$script:EN[' vláken).'] = ' threads).'
$script:EN['Bezpečné načítání: rychlý start, vzdálené stíny a experimentální textury jsou vypnuté, aby se textury načítaly správně.'] = 'Fast start on (lazy pipelines), pipelines not kept in RAM, texture disk cache 16 GB.'
$script:EN['Ještě jednou: spusť v Opravách "Předkompilovat shadery" (10-30 min), nejvíc to pomůže proti sekání a pop-inu.'] = 'One more thing: in Fixes run "Precompile shaders" (10-30 min), it helps the most against stutter and pop-in.'
$script:EN['Frame generation 3x zapiš do settings.ini tlačítkem níže nebo nastav v F10.'] = 'Write frame generation 3x to settings.ini with the button below or set it in F10.'
$script:EN['vodka.exe nalezen'] = 'vodka.exe found'
$script:EN['vodka.exe nenalezen'] = 'vodka.exe not found'
$script:EN['soubor nalezen'] = 'file found'
$script:EN['soubor nenalezen'] = 'file not found'
$script:EN['Vlastní'] = 'Custom'
$script:EN['Hra běží'] = 'Game running'
$script:EN['Připraveno ke hře'] = 'Ready to play'
$script:EN['Chybí cesty'] = 'Paths missing'
$script:EN['  ·  čistý start'] = '  ·  clean start'
$script:EN['Chybí složka PascalVODKA (vodka.exe). '] = 'PascalVODKA folder (vodka.exe) is missing. '
$script:EN['Chybí herní soubor game_scarlett_master.exe. '] = 'Game file game_scarlett_master.exe is missing. '
$script:EN['Nastav je v záložce Cesty.'] = 'Set them in the Paths tab.'
$script:EN['Tvoje GTX 1060 má jen 3 GB VRAM. PascalVODKA vyžaduje 6 GB a víc, hra se s ní nejspíš nenačte správně.'] = 'Your GTX 1060 has only 3 GB VRAM. PascalVODKA requires 6 GB or more, the game will most likely not load correctly.'
$script:EN['Nesplňuje požadavky'] = 'Does not meet requirements'
$script:EN['Upozornění'] = 'Warning'
$script:EN['Připraveno'] = 'Ready'
$script:EN['Novější karta, Pascal profil není nutný'] = 'Newer card, the Pascal profile is not needed'
$script:EN['Pascal profil dává smysl'] = 'The Pascal profile makes sense'
$script:EN['Řada GTX 10 (Pascal)'] = 'GTX 10 series (Pascal)'
$script:EN['VRAM min. 6 GB'] = 'VRAM min. 6 GB'
$script:EN['Přesná hodnota nezjištěna (Windows hlásí nejvýš 4 GB). Pomůže ovladač NVIDIA s nvidia-smi.'] = 'Exact value not detected (Windows reports 4 GB at most). The NVIDIA driver with nvidia-smi will help.'
$script:EN['GTX 1060 podpora'] = 'GTX 1060 support'
$script:EN['Verze 3 GB nemá dost paměti'] = 'The 3 GB version does not have enough memory'
$script:EN['Autoři testovali GTX 1080 Ti; 1060 (6 GB) je na hraně'] = 'The authors tested a GTX 1080 Ti; the 1060 (6 GB) is borderline'
$script:EN['Ovladač NVIDIA'] = 'NVIDIA driver'
$script:EN['RAM min. 16 GB (doporučeno)'] = 'RAM min. 16 GB (recommended)'
$script:EN['Grafika NVIDIA'] = 'NVIDIA graphics'
$script:EN['Procesor s AVX2'] = 'CPU with AVX2'
$script:EN['settings.ini zatím nebyl nalezen. Vznikne po prvním spuštění hry; do té doby nastav frame generation v F10 přímo ve hře.'] = 'settings.ini was not found yet. It is created after the first game start; until then set frame generation in F10 inside the game.'
$script:EN['settings.ini zatím nebyl nalezen. Spusť hru jednou (vznikne), nebo nastav frame generation v F10 přímo ve hře (frame_generator = mvfg, frame_generation = 3x).'] = 'settings.ini was not found yet. Run the game once (it gets created) or set frame generation in F10 inside the game (frame_generator = mvfg, frame_generation = 3x).'
$script:EN['Hotovo. Frame generation 3x je zapsán do settings.ini.'] = 'Done. Frame generation 3x was written to settings.ini.'
$script:EN['Zápis se nepodařil: '] = 'Write failed: '
$script:EN['Přepnout Windows na plán napájení Vysoký výkon? (Můžeš to vrátit v Nastavení napájení.)'] = 'Switch Windows to the High performance power plan? (You can revert it in Power settings.)'
$script:EN['Plán napájení Vysoký výkon je aktivní.'] = 'High performance power plan is active.'
$script:EN['Nepodařilo se přepnout plán: '] = 'Could not switch the plan: '
$script:EN['Chyba: '] = 'Error: '
$script:EN['Nejdřív nastav cesty v záložce Cesty.'] = 'Set the paths in the Paths tab first.'
$script:EN['Potvrdit spuštění'] = 'Confirm start'
$script:EN['Potvrdit'] = 'Confirm'
$script:EN['Spuštění selhalo: '] = 'Start failed: '
$script:EN['Nejdřív vyber složku PascalVODKA v záložce Cesty.'] = 'Choose the PascalVODKA folder in the Paths tab first.'
$script:EN['scripts\check-install.ps1 nenalezen v této verzi PascalVODKA.'] = 'scripts\check-install.ps1 was not found in this PascalVODKA version.'
$script:EN['Nejdřív vyber herní soubor v záložce Cesty.'] = 'Choose the game file in the Paths tab first.'
$script:EN['Předkompilace shaderů běží v samostatném okně (10-30 minut). Až skončí, hru spusť.'] = 'Shader precompilation runs in a separate window (10-30 minutes). Start the game when it finishes.'
$script:EN['Složka cache\shaders nenalezena (cesty zjistíš přes vodka config).'] = 'Folder cache\shaders was not found (find the paths with vodka config).'
$script:EN['Shader cache smazána.'] = 'Shader cache deleted.'
$script:EN['Rychlejší načítání'] = 'Faster loading'
$script:EN['verze'] = 'version'
$script:EN['Jazyk'] = 'Language'
$script:EN['  ·  ovladač NVIDIA {0}'] = '  ·  NVIDIA driver {0}'
$script:EN['  ·  {0} jader / {1} vláken  ·  {2}'] = '  ·  {0} cores / {1} threads  ·  {2}'
$script:EN['Upravím soubor:`n{0}`n`nZáloha: settings.ini.nova-bak`nNastavím frame_generator = mvfg a frame_generation = 3x. Pokračovat?'] = 'I will edit the file:`n{0}`n`nBackup: settings.ini.nova-bak`nI will set frame_generator = mvfg and frame_generation = 3x. Continue?'
$script:EN['Nova spustí:`n{0}`n`nSpouštěj jen soubory z důvěryhodných zdrojů. Pokračovat?'] = 'Nova will run:`n{0}`n`nOnly run files from trusted sources. Continue?'
$script:EN['Smazat {0} ? Příští start bude delší.'] = 'Delete {0} ? The next start will be longer.'
$script:EN['Složka {0} zatím neexistuje (vznikne po prvním spuštění hry).'] = 'The {0} folder does not exist yet (it is created after the first game start).'
$script:EN['Shadery zatím nejsou předkompilované, první start proto potrvá mnoho minut.`n`nAno = předkompilovat teď (10-30 min, jednou)`nNe = spustit hru hned`nZrušit = nic nedělat'] = 'Shaders are not precompiled yet, so the first start will take many minutes.`n`nYes = precompile now (10-30 min, once)`nNo = start the game now`nCancel = do nothing'
$script:EN['logů'] = 'logs'
$script:EN['larp'] = 'larp'
$script:EN['Bezpečné načítání: rychlý start, vzdálené stíny a experimentální textury jsou vypnuté, aby se textury načítaly správně.'] = 'Safe loading: fast start, distant shadows and experimental textures are off so textures load correctly.'
$script:EN['Vzdálené stíny vypnout (GTX 10)'] = 'Disable distant shadows (GTX 10)'
$script:EN['GTX10_OMBRES=far: přeskočí kreslení stínů vzdálených kaskád. Více FPS, o něco horší stíny v dálce.'] = 'GTX10_OMBRES=far: skips drawing distant shadow cascades. More FPS, slightly worse shadows in the distance.'
$script:EN['Složka cache (LARP_CACHE_DIR): shadery a data. Dej ji na nejrychlejší SSD. Prázdné = výchozí. Po změně se shadery musí předkompilovat znovu.'] = 'Cache folder (LARP_CACHE_DIR): shaders and data. Put it on your fastest SSD. Empty = default. After changing it, shaders must be precompiled again.'
$script:EN['Vyber složku cache'] = 'Choose the cache folder'
$script:EN['Změnit obrázek'] = 'Change image'
$script:EN['Výchozí'] = 'Default'
$script:EN['Vyber obrázek banneru'] = 'Choose banner image'
$script:EN['Obrázek se nepodařilo načíst: '] = 'Could not load the image: '
$script:EN['Savy'] = 'Saves'
$script:EN['Nahrát savy'] = 'Import saves'
$script:EN['Zálohovat savy'] = 'Back up saves'
$script:EN['Složka dat'] = 'Data folder'
$script:EN['dat'] = 'data'
$script:EN['Nejdřív zavři hru (vodka.exe), pak savy nahraj.'] = 'Close the game (vodka.exe) first, then import saves.'
$script:EN['Savy se zkopírují do složky:`n{0}`n`nNejdřív se celá tato složka zazálohuje do ZIPu vedle ní.`n`nAno = vybrat ZIP`nNe = vybrat složku`nZrušit = nic nedělat'] = 'Saves will be copied into the folder:`n{0}`n`nThis whole folder is backed up to a ZIP next to it first.`n`nYes = choose a ZIP`nNo = choose a folder`nCancel = do nothing'
$script:EN['Vyber ZIP se savy'] = 'Choose a ZIP with saves'
$script:EN['Vyber složku se savy'] = 'Choose a folder with saves'
$script:EN['Ve vybraném zdroji nejsou žádné soubory.'] = 'The selected source contains no files.'
$script:EN['Hotovo. Zkopírováno souborů: {0}.'] = 'Done. Files copied: {0}.'
$script:EN['Záloha původních dat: {0}'] = 'Backup of the original data: {0}'
$script:EN['Nahrání savů selhalo: '] = 'Importing saves failed: '
$script:EN['Uložit zálohu savů'] = 'Save the saves backup'
$script:EN['Záloha uložena: '] = 'Backup saved: '
$script:EN['Záloha selhala: '] = 'Backup failed: '
$script:EN['5. Profil NVIDIA (jednou, vyžaduje správce): log hlásí chybějící nastavení shader heap'] = '5. NVIDIA profile (once, needs administrator): the log reports a missing shader heap setting'
$script:EN['Spustit configure.cmd'] = 'Run configure.cmd'
$script:EN['configure.cmd nenalezen ve složce PascalVODKA.'] = 'configure.cmd was not found in the PascalVODKA folder.'
$script:EN['configure.cmd běží v samostatném okně. Potvrď výzvu správce a po skončení hru restartuj.'] = 'configure.cmd is running in a separate window. Confirm the administrator prompt and restart the game when it finishes.'
$script:EN['Maximum FPS'] = 'Maximum FPS'
$script:EN['720p, render 0.5, bez efektů a stínů v dálce + frame generation 3x (zobrazí ~3x víc snímků).'] = '720p, render 0.5, no effects or distant shadows + frame generation 3x (shows ~3x more frames).'
$script:EN['Škálování vykreslování (LARP_RENDER_SCALE, jen s vypnutým upscalerem)'] = 'Render scaling (LARP_RENDER_SCALE, only with the upscaler off)'
$script:EN['Vyvážený 1080p'] = 'Balanced 1080p'
$script:EN['Výstup 1920x1080, render 2/3 (uvnitř 720p). Méně kostičkované než 0.5; jen s vypnutým upscalerem.'] = 'Output 1920x1080, render 2/3 (720p inside). Less blocky than 0.5; only with the upscaler off.'
$script:EN['Malá virtuální paměť: kompilace pipeline pak zpomaluje nebo se zasekne. Zvětši pagefile na SSD (Opravy, krok 6).'] = 'Low virtual memory: pipeline compilation then slows down or stalls. Increase the pagefile on an SSD (Fixes, step 6).'
$script:EN['Virtuální paměť (RAM + pagefile) min. 28 GB'] = 'Virtual memory (RAM + pagefile) min. 28 GB'
$script:EN['6. Málo RAM nebo černá obrazovka při načítání? Zvětši pagefile (virtuální paměť) na SSD'] = '6. Low RAM or a black screen while loading? Increase the pagefile (virtual memory) on an SSD'
$script:EN['Otevřít virtuální paměť'] = 'Open virtual memory'
if (-not $script:cfg.ContainsKey('lang') -or -not $script:cfg.lang) {
    $script:cfg.lang = 'cs'
    try { if ([System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName -ne 'cs') { $script:cfg.lang = 'en' } } catch {}
}
$script:i18nReg = New-Object System.Collections.ArrayList
$script:i18nBuilding = $true
function T($s) {
    if ($null -eq $s) { return $s }
    $r = [string]$s
    if ($script:cfg.lang -eq 'en' -and $script:EN.ContainsKey($r)) { $r = [string]$script:EN[$r] }
    return $r.Replace('`n', "`n")
}
function Tf($key) {
    $a = @(); if ($args.Count -gt 0) { $a = @($args) }
    return ((T $key) -f $a)
}
function Reg-T($ctl, $cz) {
    if ($script:i18nBuilding -and $script:EN.ContainsKey([string]$cz)) { [void]$script:i18nReg.Add(@($ctl, [string]$cz)) }
}
function New-Lbl($parent, $text, $x, $y, $size, $color, $bold, $w, $h) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = (T $text); Reg-T $l $text; $l.Location = New-Object System.Drawing.Point($x, $y)
    if ($w -gt 0) { $l.AutoSize = $false; $l.Size = New-Object System.Drawing.Size($w, $h) } else { $l.AutoSize = $true }
    $l.ForeColor = $color; $l.BackColor = [System.Drawing.Color]::Transparent
    $st = [System.Drawing.FontStyle]::Regular; if ($bold) { $st = [System.Drawing.FontStyle]::Bold }
    $l.Font = New-Object System.Drawing.Font('Segoe UI', [single]$size, $st)
    $parent.Controls.Add($l)
    return $l
}
function New-Card($parent, $x, $y, $w, $h, $fill, $fill2, $art, $radius) {
    if ($script:fancy) {
        $p = New-Object NovaUI.NovaCard
        if ($fill) { $p.Fill = $fill } else { $p.Fill = $script:Col.glass }
        if ($fill2) { $p.Fill2 = $fill2 }
        $p.Edge = $script:Col.glassEdge
        if ($art) { $p.Art = [int]$art }
        if ($radius) { $p.Radius = [int]$radius }
    } else {
        $p = New-Object System.Windows.Forms.Panel
        if ($fill) { $p.BackColor = $fill } else { $p.BackColor = $script:Col.card }
        $p.Add_Paint({ param($s, $e) $pen = New-Object System.Drawing.Pen($script:Col.edge); $e.Graphics.DrawRectangle($pen, 0, 0, $s.Width - 1, $s.Height - 1); $pen.Dispose() })
    }
    $p.Location = New-Object System.Drawing.Point($x, $y); $p.Size = New-Object System.Drawing.Size($w, $h)
    $parent.Controls.Add($p)
    return $p
}
function Set-BtnStyle($b, $style) {
    if ($script:fancy) { $b.Style = [int]$style; $b.Invalidate(); return }
    if ($style -eq 1) { $b.BackColor = $script:Col.purple2; $b.ForeColor = [System.Drawing.Color]::White }
    elseif ($style -eq 3) { $b.BackColor = [System.Drawing.Color]::WhiteSmoke; $b.ForeColor = [System.Drawing.Color]::Black }
    elseif ($style -eq 2) { $b.BackColor = $script:Col.sidebar; $b.ForeColor = $script:Col.muted }
    else { $b.BackColor = $script:Col.card2; $b.ForeColor = $script:Col.text }
}
function New-Icon($parent, $id, $x, $y, $size, $color) {
    if (-not $script:fancy) { return $null }
    $ic = New-Object NovaUI.NovaIcon
    $ic.Id = [int]$id; $ic.Col = $color
    $ic.Location = New-Object System.Drawing.Point($x, $y); $ic.Size = New-Object System.Drawing.Size($size, $size)
    $parent.Controls.Add($ic)
    return $ic
}
function New-Page($parent, $x, $y, $w, $h) {
    if ($script:fancy) { $p = New-Object NovaUI.NovaPage } else { $p = New-Object System.Windows.Forms.Panel; $p.BackColor = $script:Col.bg }
    $p.Location = New-Object System.Drawing.Point($x, $y); $p.Size = New-Object System.Drawing.Size($w, $h)
    $p.AutoScroll = $true; $p.Visible = $false
    $parent.Controls.Add($p)
    return $p
}
function New-Btn($parent, $text, $x, $y, $w, $h, $style, $click, $radius, $icon) {
    if ($script:fancy) {
        $b = New-Object NovaUI.NovaButton
        $b.Style = [int]$style
        if ($radius) { $b.Radius = [int]$radius }
        if ($icon) { $b.Icon = [int]$icon }
    } else {
        $b = New-Object System.Windows.Forms.Button
        $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 0; $b.Cursor = [System.Windows.Forms.Cursors]::Hand
        if ($style -eq 2) { $b.TextAlign = 'MiddleLeft' }
        Set-BtnStyle $b $style
    }
    $b.Text = (T $text); Reg-T $b $text; $b.Location = New-Object System.Drawing.Point($x, $y); $b.Size = New-Object System.Drawing.Size($w, $h)
    $b.Font = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
    if ($click) { $b.Add_Click($click) }
    $parent.Controls.Add($b)
    return $b
}
function Set-NavActive($b, $on) {
    if ($script:fancy) { $b.Active = [bool]$on; $b.Invalidate(); return }
    if ($on) { $b.BackColor = $script:Col.card2; $b.ForeColor = $script:Col.cyan } else { $b.BackColor = $script:Col.sidebar; $b.ForeColor = $script:Col.muted }
}
function New-Toggle($parent, $x, $y, $val) {
    if ($script:fancy) { $t = New-Object NovaUI.NovaToggle }
    else { $t = New-Object System.Windows.Forms.CheckBox; $t.Size = New-Object System.Drawing.Size(24, 24); $t.BackColor = [System.Drawing.Color]::Transparent }
    $t.Location = New-Object System.Drawing.Point($x, $y)
    $t.Checked = [bool]$val
    $parent.Controls.Add($t)
    return $t
}
$script:bind = @{}
$script:bindCombo = @{}
$script:bindText = @{}
function New-Row($parent, $x, $y, $w, $title, $desc, $key) {
    [void](New-Lbl $parent $title $x $y 10.5 $script:Col.text $true ($w - 70) 22)
    [void](New-Lbl $parent $desc $x ($y + 23) 8.5 $script:Col.muted $false ($w - 70) 20)
    $t = New-Toggle $parent ($x + $w - 52) ($y + 6) $script:cfg[$key]
    $script:bind[$key] = $t
    return $t
}
function New-Combo($parent, $x, $y, $w, $items, $key) {
    $c = New-Object System.Windows.Forms.ComboBox
    $c.Location = New-Object System.Drawing.Point($x, $y); $c.Width = $w; $c.DropDownStyle = 'DropDownList'; $c.FlatStyle = 'Flat'
    $c.BackColor = $script:Col.card2; $c.ForeColor = $script:Col.text; $c.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    foreach ($it in $items) { [void]$c.Items.Add($it) }
    $idx = $c.Items.IndexOf([string]$script:cfg[$key]); if ($idx -lt 0) { $idx = 0 }
    $c.SelectedIndex = $idx
    $parent.Controls.Add($c)
    $script:bindCombo[$key] = $c
    return $c
}
function New-Text($parent, $x, $y, $w, $h, $text, $multi) {
    $t = New-Object System.Windows.Forms.TextBox
    $t.Location = New-Object System.Drawing.Point($x, $y); $t.Size = New-Object System.Drawing.Size($w, $h)
    $t.BackColor = $script:Col.input; $t.ForeColor = $script:Col.text; $t.BorderStyle = 'FixedSingle'; $t.Text = [string]$text
    $t.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    if ($multi) { $t.Multiline = $true; $t.ScrollBars = 'Vertical'; $t.Font = New-Object System.Drawing.Font('Consolas', 9.5) }
    $parent.Controls.Add($t)
    return $t
}
function New-Slider($parent, $x, $y, $w, $min, $max, $val) {
    if ($script:fancy) { $s = New-Object NovaUI.NovaSlider; $s.Minimum = $min; $s.Maximum = $max; $s.Value = $val }
    else { $s = New-Object System.Windows.Forms.TrackBar; $s.Minimum = $min; $s.Maximum = $max; $s.Value = $val; $s.TickStyle = 'None' }
    $s.Location = New-Object System.Drawing.Point($x, $y); $s.Size = New-Object System.Drawing.Size($w, 30)
    $parent.Controls.Add($s)
    return $s
}
function Add-Dot($parent, $x, $y, $color) {
    $d = New-Object System.Windows.Forms.Label
    $d.Text = [string][char]0x25CF; $d.ForeColor = $color; $d.AutoSize = $true; $d.BackColor = [System.Drawing.Color]::Transparent
    $d.Location = New-Object System.Drawing.Point($x, $y); $d.Font = New-Object System.Drawing.Font('Segoe UI', 11)
    $parent.Controls.Add($d)
}
function New-Stat($parent, $x, $y, $w, $key, $icon) {
    $c = New-Card $parent $x $y $w 88 $null $null 0 16
    $tx = 18
    if ($script:fancy -and $icon) { [void](New-Icon $c $icon 16 30 28 (Hex '#c4b5fd')); $tx = 58 }
    [void](New-Lbl $c $key $tx 16 9 $script:Col.muted $false 0 0)
    $v = New-Lbl $c '-' $tx 40 12.5 $script:Col.text $true ($w - $tx - 10) 30
    return $v
}

# ---------------- Hlavni okno ----------------
Write-Log 'sestavuji okno'
try {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'Nova Launcher by Noxx'; $form.ClientSize = New-Object System.Drawing.Size(1180, 780)
    $form.StartPosition = 'CenterScreen'; $form.BackColor = $script:Col.bg; $form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false
    $form.Font = New-Object System.Drawing.Font('Segoe UI', 9.5)
    function Load-Img($name) {
        try {
            $f = Join-Path $PSScriptRoot $name
            if (-not (Test-Path $f)) { return $null }
            $ms = New-Object System.IO.MemoryStream (, [System.IO.File]::ReadAllBytes($f))
            $im = [System.Drawing.Image]::FromStream($ms)
            return (New-Object System.Drawing.Bitmap $im)
        } catch { Write-Log ('img ' + $name + ': ' + $_.Exception.Message); return $null }
    }
    function Add-Pic($parent, $img, $x, $y, $w, $h) {
        $pb = New-Object System.Windows.Forms.PictureBox
        $pb.Image = $img; $pb.SizeMode = 'Zoom'; $pb.BackColor = [System.Drawing.Color]::Transparent
        $pb.Location = New-Object System.Drawing.Point($x, $y); $pb.Size = New-Object System.Drawing.Size($w, $h)
        $parent.Controls.Add($pb); $pb.BringToFront()
        return $pb
    }
    $script:iconImg = Load-Img 'icon.png'
    $script:logoImg = Load-Img 'logo.png'
    if ($script:iconImg) {
        try {
            $th = New-Object System.Drawing.Bitmap $script:iconImg, 64, 64
            $form.Icon = [System.Drawing.Icon]::FromHandle($th.GetHicon())
        } catch { Write-Log ('form icon: ' + $_.Exception.Message) }
    }

    # --- horni lista ---
    $hdrLogo = New-Card $form 18 10 40 40 (Hex '#060a1c') (Hex '#0b1c44') 0 12
    $hl = New-Lbl $hdrLogo 'N' 0 0 15 ([System.Drawing.Color]::White) $true 40 40
    $hl.TextAlign = 'MiddleCenter'
    if ($script:iconImg) { $hl.Visible = $false; [void](Add-Pic $hdrLogo $script:iconImg 4 4 32 32) }
    [void](New-Lbl $form 'NOVA' 70 8 13 $script:Col.text $true 0 0)
    [void](New-Lbl $form 'launcher by Noxx' 71 30 8.5 $script:Col.muted $false 0 0)
    $script:btnProfile = New-Btn $form 'Profil' 790 12 210 34 0 { Show-Page 'gfx' } 17 $null
    $script:btnLang = New-Btn $form 'Jazyk: CZ' 628 12 150 34 0 { Set-Lang $(if ($script:cfg.lang -eq 'en') { 'cs' } else { 'en' }) } 17 $null
    $script:pillCard = New-Card $form 1012 12 150 34 ([System.Drawing.Color]::FromArgb(190, 16, 20, 36)) $null 0 17
    $script:pillLbl = New-Lbl $script:pillCard 'Načítám...' 0 0 9.5 $script:Col.muted $true 150 34
    $script:pillLbl.TextAlign = 'MiddleCenter'

    # --- postranni panel ---
    $script:sidebarCard = New-Card $form 14 64 232 702 $script:Col.sidebarGlass $null 0 18
    $script:navDefs = @(@('home', 'Domů', 1), @('gfx', 'Grafika & F10', 2), @('perf', 'Výkon & VRAM', 3), @('sys', 'Systém', 4), @('fix', 'Opravy & logy', 5), @('paths', 'Cesty', 6))
    $script:nav = @{}
    $ny = 16
    foreach ($nd in $script:navDefs) {
        $nb = New-Btn $script:sidebarCard $nd[1] 10 $ny 212 48 2 $null 13 $nd[2]
        $nb.Tag = [string]$nd[0]
        $nb.Add_Click({ param($sender, $e) Show-Page ([string]$sender.Tag) })
        $script:nav[$nd[0]] = $nb
        $ny += 54
    }
    $script:infoCard = New-Card $script:sidebarCard 12 536 208 154 (Hex '#1a1432') $null 0 14
    [void](New-Lbl $script:infoCard 'Sestavení' 14 12 8.5 $script:Col.muted $false 0 0)
    [void](New-Lbl $script:infoCard 'Nova 0.5' 100 12 8.5 $script:Col.text $true 0 0)
    [void](New-Lbl $script:infoCard 'Profil' 14 34 8.5 $script:Col.muted $false 0 0)
    $script:sProfile = New-Lbl $script:infoCard '-' 100 34 8.5 $script:Col.text $true 100 18
    $script:sGpu = New-Lbl $script:infoCard 'detekuji...' 14 66 8.5 $script:Col.text $true 182 36
    $script:sCpu = New-Lbl $script:infoCard '...' 14 104 8 $script:Col.muted $false 182 40

    # --- obsah ---
    $script:pages = @{}
    foreach ($nd in $script:navDefs) { $script:pages[$nd[0]] = New-Page $form 260 64 910 704 }
    function Show-Page($n) {
        foreach ($k in @($script:pages.Keys)) { $script:pages[$k].Visible = ($k -eq $n) }
        foreach ($k in @($script:nav.Keys)) { Set-NavActive $script:nav[$k] ($k -eq $n) }
    }

    # ===== DOMU =====
    $pg = $script:pages['home']
    $script:hero = New-Card $pg 4 4 880 212 ([System.Drawing.Color]::FromArgb(255, 44, 22, 104)) ([System.Drawing.Color]::FromArgb(255, 150, 48, 150)) 1 20
    if ($script:fancy) { $script:hero.Edge = [System.Drawing.Color]::Transparent }
    if ($script:fancy) {
        [void](New-Btn $script:hero 'Změnit obrázek' 546 14 160 30 0 { Pick-Hero } 15)
        [void](New-Btn $script:hero 'Výchozí' 716 14 150 30 0 { Clear-Hero } 15)
    }
    $logo = New-Card $script:hero 30 40 116 116 (Hex '#060a1c') (Hex '#0b1c44') 0 30
    if ($script:fancy) { $logo.Edge = [System.Drawing.Color]::FromArgb(140, 255, 255, 255) }
    $ln = New-Lbl $logo 'N' 0 0 48 ([System.Drawing.Color]::White) $true 116 116
    $ln.TextAlign = 'MiddleCenter'
    if ($script:logoImg) { $ln.Visible = $false; [void](Add-Pic $logo $script:logoImg 8 8 100 100) }
    [void](New-Lbl $script:hero 'PASCALVODKA FRONT-END' 172 44 9 (Hex '#c4a7ff') $true 0 0)
    [void](New-Lbl $script:hero 'Nova Edition' 170 62 38 $script:Col.text $true 0 0)
    $script:heroSub = New-Lbl $script:hero '-' 176 126 10.5 (Hex '#b6bfd6') $false 520 24
    $script:tStatus = New-Stat $pg 4 228 209 'Stav' 10
    $script:tGpu = New-Stat $pg 227 228 209 'Grafika' 4
    $script:tRes = New-Stat $pg 450 228 209 'Rozlišení' 11
    $script:tFps = New-Stat $pg 673 228 211 'Cílové FPS' 12
    $script:btnPlay = New-Btn $pg 'Hrát' 4 330 210 56 3 { Start-Game } 28 7
    $script:btnPlay.Font = New-Object System.Drawing.Font('Segoe UI', 12, [System.Drawing.FontStyle]::Bold)
    $script:btnStop = New-Btn $pg 'Zastavit' 228 330 150 56 0 { Stop-Game } 28 8
    [void](New-Btn $pg 'Zkontrolovat instalaci' 392 330 250 56 0 { Show-Page 'fix'; Run-Tool 'check' } 28 9)
    $script:playNote = New-Lbl $pg '' 8 394 9.5 $script:Col.amber $false 870 22
    $qc = New-Card $pg 4 422 536 208 $null $null 0 18
    [void](New-Icon $qc 3 20 16 24 $script:Col.cyan)
    [void](New-Lbl $qc 'Rychlé nastavení' 52 16 12 $script:Col.text $true 0 0)
    $rb = New-Btn $qc '' 10 54 516 60 2 { Show-Page 'paths' } 12 16
    $rt1 = New-Lbl $qc 'Složka hry a profil' 50 62 10.5 $script:Col.text $true 400 22
    $script:lblConn = New-Lbl $qc 'Připojeno · Změnit' 50 86 8.5 $script:Col.muted $false 400 18
    $rt1.Add_Click({ Show-Page 'paths' }); $script:lblConn.Add_Click({ Show-Page 'paths' })
    [void](New-Icon $qc 19 488 72 20 $script:Col.muted)
    [void](New-Icon $qc 15 22 138 24 (Hex '#c4b5fd'))
    [void](New-Row $qc 52 126 464 'Zavřít launcher po spuštění' 'Okno se zavře, jakmile se spustí herní proces.' 'close_after')
    $fc = New-Card $pg 554 422 330 208 $null $null 0 18
    [void](New-Icon $fc 6 20 16 24 $script:Col.cyan)
    [void](New-Lbl $fc 'Složky a nástroje' 52 16 12 $script:Col.text $true 0 0)
    [void](New-Btn $fc 'Logy' 16 60 144 56 0 { Open-Dir (Join-Path $env:LOCALAPPDATA 'larp') 'logů' } 14 13)
    [void](New-Btn $fc 'Shader cache' 170 60 144 56 0 { Open-Dir (Join-Path $env:LOCALAPPDATA 'larp\cache') 'shader cache' } 14 14)
    [void](New-Btn $fc 'Nastavení' 16 128 144 56 0 { Open-Dir $script:cfgDir 'nastavení' } 14 2)
    [void](New-Btn $fc 'Složka hry' 170 128 144 56 0 { if ($script:cfg.game_exe) { Open-Dir (Split-Path -Parent ([string]$script:cfg.game_exe)) 'hry' } else { Show-Msg (T 'Nejdřív nastav herní soubor v záložce Cesty.') } } 14 6)
    $sv = New-Card $pg 4 642 880 58 $null $null 0 16
    [void](New-Icon $sv 14 20 17 24 $script:Col.cyan)
    [void](New-Lbl $sv 'Savy' 52 16 12 $script:Col.text $true 0 0)
    [void](New-Btn $sv 'Nahrát savy' 300 10 180 38 1 { Import-Saves } 12)
    [void](New-Btn $sv 'Zálohovat savy' 494 10 180 38 0 { Export-Saves } 12)
    [void](New-Btn $sv 'Složka dat' 688 10 170 38 0 { Open-Dir (Get-DataDir) 'dat' } 12)

    # ===== GRAFIKA =====
    $pg = $script:pages['gfx']
    $pc = New-Card $pg 4 4 880 158 $null $null 0 16
    [void](New-Lbl $pc 'PŘEDNASTAVENÍ' 20 14 8.5 $script:Col.cyan $true 0 0)
    $script:presetBtns = @{}
    $px = 16
    foreach ($pk in @($script:presets.Keys)) {
        $pr = $script:presets[$pk]
        $pb = New-Btn $pc $pr.n $px 42 164 40 0 { param($sender, $e) Apply-Preset ([string]$sender.Tag) } 10
        $pb.Tag = [string]$pk
        $script:presetBtns[$pk] = $pb
        [void](New-Lbl $pc $pr.d ($px + 2) 90 8.5 $script:Col.muted $false 160 60)
        $px += 172
    }
    $mc = New-Card $pg 4 176 880 196 $null $null 0 16
    [void](New-Lbl $mc 'OBRAZ' 20 14 8.5 $script:Col.cyan $true 0 0)
    [void](New-Lbl $mc 'Výstupní rozlišení' 20 40 8.5 $script:Col.muted $false 0 0)
    [void](New-Combo $mc 20 62 270 @('1280x720', '1920x1080', '2560x1440') 'resolution')
    [void](New-Lbl $mc 'Cílový reálný FPS' 308 40 8.5 $script:Col.muted $false 0 0)
    [void](New-Combo $mc 308 62 270 @('20', '24', '30', '40', '60') 'frame_rate')
    [void](New-Lbl $mc 'Škálování vykreslování (LARP_RENDER_SCALE, jen s vypnutým upscalerem)' 596 40 8.5 $script:Col.muted $false 0 0)
    [void](New-Combo $mc 596 62 264 @('Auto', '1/1', '0.9', '2/3', '0.5') 'render_scale')
    [void](New-Lbl $mc 'Velikost FPS panelu (klávesa F9 ve hře)' 20 104 8.5 $script:Col.muted $false 0 0)
    [void](New-Combo $mc 20 126 410 @('75%', '100%', '125%', '150%', '200%') 'panel_scale')
    [void](New-Lbl $mc 'Motiv overlaye (LARP_OVERLAY_THEME, volitelné)' 450 104 8.5 $script:Col.muted $false 0 0)
    $script:txTheme = New-Text $mc 450 126 410 26 $script:cfg.overlay_theme $false
    $fc2 = New-Card $pg 4 386 880 410 $null $null 0 16
    [void](New-Lbl $fc2 'FUNKCE' 20 14 8.5 $script:Col.cyan $true 0 0)
    [void](New-Row $fc2 20 40 840 'Pascal lighting profil' 'Náhrada nepodporovaného ray-tracingu (ambient světlo). Pro GTX 10 zapnout.' 'lighting_profile')
    [void](New-Row $fc2 20 98 840 'Úsporný režim paměti' 'Menší kopírovací buffery a ochrana RAM při jejím nedostatku (GTX 1060 / do 8 GB).' 'low_vram')
    [void](New-Row $fc2 20 156 840 'Vypnout náročné efekty' 'Hloubka ostrosti, vinětace, tmavé okraje, tepelný třas. Více FPS.' 'light_effects')
    [void](New-Row $fc2 20 214 840 'Přeskočit vybrané pipeline (pokročilé)' 'Starý obejít z návodů komunity. Může způsobit chyby vykreslování, nech vypnuté.' 'skip_pipelines')
    [void](New-Row $fc2 20 272 840 'Čistý start' 'Vypne všechny úpravy Novy. Spustí hru jen s rozlišením a FPS.' 'safe_mode')
    [void](New-Row $fc2 20 330 840 'Použít oficiální Run-Pascal.cmd' 'Pokud existuje ve složce PascalVODKA, použije ladění autorů místo nastavení Novy.' 'use_run_pascal')
    $ec = New-Card $pg 4 810 880 150 $null $null 0 16
    [void](New-Lbl $ec 'DALŠÍ PROMĚNNÉ (jedna na řádek, jen LARP_*)' 20 14 8.5 $script:Col.cyan $true 0 0)
    $script:txExtra = New-Text $ec 20 40 840 64 (([string]$script:cfg.extra_env) -replace "`r?`n", "`r`n") $true
    [void](New-Lbl $ec 'Upscaler a frame generation se nastavují ve hře klávesou F10. F9 zobrazí výkonnostní panel (FPS).' 20 114 8.5 $script:Col.muted $false 840 20)
    [void](New-Btn $pg 'Uložit nastavení' 4 974 220 46 1 { Read-Cfg; Save-Cfg; Refresh-UI; Show-Msg (T 'Nastavení uloženo.') } 12)

    # ===== VYKON =====
    $pg = $script:pages['perf']
    $ac = New-Card $pg 4 4 880 136 (Hex '#1a1844') (Hex '#10152a') 0 16
    [void](New-Lbl $ac 'AUTOMATICKÁ OPTIMALIZACE' 20 14 8.5 $script:Col.cyan $true 0 0)
    [void](New-Lbl $ac 'Nastaví doporučené volby podle zjištěné grafiky, VRAM, procesoru a RAM. Nic neměří; používá jen volby, které PascalVODKA dokumentuje.' 20 38 9.5 $script:Col.muted $false 840 40)
    [void](New-Btn $ac 'Optimalizovat pro mou kartu' 20 82 300 44 1 { Apply-Optimize } 12)
    $vc = New-Card $pg 4 154 880 238 $null $null 0 16
    [void](New-Lbl $vc 'VRAM PROFIL' 20 14 8.5 $script:Col.cyan $true 0 0)
    [void](New-Row $vc 20 38 840 'Vlastní cíl pro využití VRAM' 'Posuvník níž upraví volby, které šetří paměť grafiky.' 'vram_custom')
    $vv = [int]$script:cfg.vram_gb; if ($vv -lt 2) { $vv = 6 }
    $script:vramSlider = New-Slider $vc 20 106 720 2 24 $vv
    $script:vramVal = New-Lbl $vc '6 GB' 760 108 13 $script:Col.text $true 100 28
    $script:vramInfo = New-Lbl $vc '' 20 148 8.5 $script:Col.muted $false 840 80
    $script:vramSlider.Add_ValueChanged({ Update-VramInfo })
    $rc = New-Card $pg 4 406 880 208 $null $null 0 16
    [void](New-Lbl $rc 'RAM PROFIL' 20 14 8.5 $script:Col.cyan $true 0 0)
    [void](New-Row $rc 20 38 840 'Vlastní cíl pro využití RAM' 'Posuvník níž určí, jak agresivně se šetří systémová paměť.' 'ram_custom')
    $rv = [int]$script:cfg.ram_gb; if ($rv -lt 4) { $rv = 16 }
    $script:ramSlider = New-Slider $rc 20 106 720 4 64 $rv
    $script:ramVal = New-Lbl $rc '16 GB' 760 108 13 $script:Col.text $true 100 28
    $script:ramInfo = New-Lbl $rc '' 20 148 8.5 $script:Col.muted $false 840 56
    $script:ramSlider.Add_ValueChanged({ Update-RamInfo })
    $sc = New-Card $pg 4 628 880 424 $null $null 0 16
    [void](New-Lbl $sc 'STREAMOVÁNÍ TEXTUR A NAČÍTÁNÍ' 20 14 8.5 $script:Col.cyan $true 0 0)
    [void](New-Row $sc 20 38 840 'Rychlejší streamování textur (experimentální)' 'LARP_ADAPTIVE_MIP_LIMITS: po pomalých snímcích povolí až 4x víc požadavků na textury. Proti pop-inu.' 'adaptive_mip')
    [void](New-Row $sc 20 96 840 'Omezit pipeline workery na 2' 'LARP_IN_WORLD_PIPELINE_WORKERS=2: méně zátěže CPU při kompilaci ve hře (slabší procesory).' 'workers')
    [void](New-Row $sc 20 154 840 'Držet pipeline v RAM' 'LARP_KEEP_GRAPHICS_PIPELINES=base: plynulejší scény, ale delší start a víc RAM (jen 16 GB+).' 'keep_pipes')
    [void](New-Row $sc 20 212 840 'Vypnout efektivní jádra na pozadí' 'LARP_BG_ECORES=0: jen pro hybridní procesory Intel (P + E jádra), když hra sekuje.' 'becores')
    [void](New-Row $sc 20 270 840 'Textury: GTX 1060 režim (doporučeno)' 'Experimentální: zapne streamování textur a šetrné buffery. Když textury chybí nebo se nenačítají, VYPNI.' 'tex_boost')
    [void](New-Lbl $sc 'Disková cache textur (LARP_DSTORAGE_ZLIB_CAP_MB). Větší cache = rychlejší opakované načítání, ale zabírá disk.' 20 336 8.5 $script:Col.muted $false 840 20)
    [void](New-Combo $sc 20 362 300 @('Auto (8 GB)', '16 GB', '32 GB', '64 GB') 'disk_cache')
    $qc = New-Card $pg 4 1066 880 300 $null $null 0 16
    [void](New-Lbl $qc 'RYCHLÉ NAČÍTÁNÍ' 20 14 8.5 $script:Col.cyan $true 0 0)
    [void](New-Row $qc 20 38 840 'Rychlý start hry (líné pipeline)' 'LARP_LAZY_PIPELINES=1: kratší start, ale může způsobit nenačtené textury a objekty. Když chybí textury, VYPNI.' 'fast_start')
    [void](New-Row $qc 20 96 840 'Vyšší priorita procesu hry' 'Po spuštění nastaví vodka.exe prioritu Nadprůměrná, aby se při načítání víc dostalo na CPU.' 'prio_high')
    [void](New-Row $qc 20 154 840 'Vzdálené stíny vypnout (GTX 10)' 'GTX10_OMBRES=far: přeskočí kreslení stínů vzdálených kaskád. Více FPS, o něco horší stíny v dálce.' 'shadows_far')
    [void](New-Lbl $qc 'Složka cache (LARP_CACHE_DIR): shadery a data. Dej ji na nejrychlejší SSD. Prázdné = výchozí. Po změně se shadery musí předkompilovat znovu.' 20 214 8.5 $script:Col.muted $false 840 20)
    $script:txCache = New-Text $qc 20 244 640 28 $script:cfg.cache_dir $false
    [void](New-Btn $qc 'Procházet' 674 242 150 32 0 { $d = New-Object System.Windows.Forms.FolderBrowserDialog; $d.Description = (T 'Vyber složku cache'); if ($d.ShowDialog() -eq 'OK') { $script:txCache.Text = $d.SelectedPath } } 10)
    $wc = New-Card $pg 4 1380 880 168 $null $null 0 16
    [void](New-Lbl $wc 'WINDOWS' 20 14 8.5 $script:Col.cyan $true 0 0)
    [void](New-Row $wc 20 38 840 'Vysoký výkon GPU pro vodka.exe' 'Nastaví Windows, aby vodka.exe používal výkonnou grafiku (užitečné u notebooků se dvěma GPU).' 'gpu_pref')
    [void](New-Btn $wc 'Zapnout plán napájení Vysoký výkon' 20 108 320 40 0 { Set-PowerPlan } 12)
    $fg = New-Card $pg 4 1562 880 214 $null $null 0 16
    [void](New-Lbl $fg 'VÍC FPS: FRAME GENERATION' 20 14 8.5 $script:Col.cyan $true 0 0)
    [void](New-Row $fg 20 38 840 'Režim 60 FPS (render 20 + MVFG 3x)' 'Hra se renderuje na 20 FPS a dopočítá se na 60. Takto to doporučují autoři pro GTX 10.' 'fg_mode')
    [void](New-Lbl $fg 'Nova při zapnutí nastaví cílový FPS na 20 a LARP_FG_TURN_RESET=8. Do settings.ini zapíše frame_generator = mvfg a frame_generation = 3x (záloha souboru se vytvoří).' 20 102 8.5 $script:Col.muted $false 840 40)
    [void](New-Btn $fg 'Zapsat do settings.ini' 20 152 240 40 0 { Write-FgIni } 12)
    [void](New-Btn $fg 'Otevřít settings.ini' 274 152 220 40 0 { Open-Ini } 12)

    # ===== SYSTEM =====
    $pg = $script:pages['sys']
    $script:sysG = New-Stat $pg 4 4 284 'Grafická karta'
    $script:sysC = New-Stat $pg 302 4 284 'Procesor'
    $script:sysR = New-Stat $pg 600 4 284 'Paměť RAM'
    $script:sysNote = New-Lbl $pg '' 8 94 9 $script:Col.muted $false 870 20
    $script:chkCard = New-Card $pg 4 120 880 420 $null $null 0 16
    [void](New-Lbl $script:chkCard 'KONTROLA POŽADAVKŮ' 20 14 8.5 $script:Col.cyan $true 0 0)
    [void](New-Btn $pg 'Znovu detekovat' 4 556 190 42 0 { Refresh-HW } 12)

    # ===== OPRAVY =====
    $pg = $script:pages['fix']
    $xc = New-Card $pg 4 4 880 690 $null $null 0 16
    [void](New-Lbl $xc 'NEVIDÍŠ SVĚT, JEN HLAVY A ESC MENU? Projdi kroky popořadě:' 20 14 10 $script:Col.cyan $true 0 0)
    [void](New-Lbl $xc '1. Zkontroluj instalaci (scripts\check-install.ps1 z PascalVODKA)' 20 46 10 $script:Col.text $true 0 0)
    [void](New-Btn $xc 'Spustit kontrolu' 20 72 190 38 0 { Run-Tool 'check' } 10)
    [void](New-Btn $xc 'Zobrazit cesty (vodka config)' 224 72 240 38 0 { Run-Tool 'config' } 10)
    [void](New-Lbl $xc '2. Čistý start: vypne úpravy Novy, hra běží s výchozím nastavením' 20 122 10 $script:Col.text $true 0 0)
    [void](New-Btn $xc 'Zapnout čistý start' 20 148 190 38 0 { Apply-Preset 'safe'; Show-Msg (T 'Čistý start zapnut. Zkus hru spustit.') } 10)
    [void](New-Lbl $xc '3. Předkompiluj shadery (10-30 min, jednou). Odstraní většinu sekání a pop-inu.' 20 198 10 $script:Col.text $true 0 0)
    [void](New-Btn $xc 'Předkompilovat shadery' 20 224 220 38 1 { Run-Tool 'precompile' } 10)
    [void](New-Lbl $xc '4. Smaž shader cache (když je poškozená po aktualizaci), pak udělej krok 3' 20 274 10 $script:Col.text $true 0 0)
    [void](New-Btn $xc 'Smazat cache\shaders' 20 300 220 38 0 { Run-Tool 'clear-cache' } 10)
    [void](New-Btn $xc 'Otevřít složku PascalVODKA' 254 300 240 38 0 { Run-Tool 'open-folder' } 10)
    [void](New-Row $xc 20 352 840 'Zapisovat záseky do logu' 'LARP_HITCH_MS=100: zaloguje každý snímek delší než 100 ms včetně rozpisu. Pro hledání příčiny sekání.' 'hitch_log')
    [void](New-Lbl $xc '5. Profil NVIDIA (jednou, vyžaduje správce): log hlásí chybějící nastavení shader heap' 20 404 10 $script:Col.text $true 0 0)
    [void](New-Btn $xc 'Spustit configure.cmd' 20 430 220 38 0 { Run-Tool 'configure' } 10)
    [void](New-Lbl $xc '6. Málo RAM nebo černá obrazovka při načítání? Zvětši pagefile (virtuální paměť) na SSD' 20 478 10 $script:Col.text $true 0 0)
    [void](New-Btn $xc 'Otevřít virtuální paměť' 20 504 240 38 0 { try { Start-Process SystemPropertiesPerformance.exe } catch { Show-Msg $_.Exception.Message } } 10)
    $script:txOut = New-Text $xc 20 556 840 118 '' $true
    $script:txOut.ReadOnly = $true

    # ===== CESTY =====
    $pg = $script:pages['paths']
    $cc = New-Card $pg 4 4 880 300 $null $null 0 16
    [void](New-Lbl $cc 'SLOŽKA PASCALVODKA (obsahuje vodka.exe)' 20 16 8.5 $script:Col.cyan $true 0 0)
    $script:txRt = New-Text $cc 20 42 650 28 $script:cfg.runtime_dir $false
    [void](New-Btn $cc 'Procházet' 684 40 176 34 0 {
            $d = New-Object System.Windows.Forms.FolderBrowserDialog; $d.Description = (T 'Vyber složku PascalVODKA (obsahuje vodka.exe)')
            if ($d.ShowDialog() -eq 'OK') { $script:txRt.Text = $d.SelectedPath; Update-Paths } } 10)
    $script:lblRt = New-Lbl $cc '' 20 78 9 $script:Col.muted $false 700 20
    [void](New-Lbl $cc 'HERNÍ SOUBOR (game_scarlett_master.exe)' 20 120 8.5 $script:Col.cyan $true 0 0)
    $script:txGm = New-Text $cc 20 146 650 28 $script:cfg.game_exe $false
    [void](New-Btn $cc 'Procházet' 684 144 176 34 0 {
            $d = New-Object System.Windows.Forms.OpenFileDialog; $d.Title = (T 'Vyber game_scarlett_master.exe'); $d.Filter = (T 'Herní soubor (*.exe)|*.exe')
            if ($d.ShowDialog() -eq 'OK') { $script:txGm.Text = $d.FileName; Update-Paths } } 10)
    $script:lblGm = New-Lbl $cc '' 20 182 9 $script:Col.muted $false 700 20
    [void](New-Btn $cc 'Uložit cesty' 20 232 200 44 1 { Update-Paths; Save-Cfg; Show-Msg (T 'Cesty uloženy.') } 12)

    # ---------------- Logika ----------------
    $script:syncing = $false
    function Show-Msg($t) { [void][System.Windows.Forms.MessageBox]::Show($t, 'Nova Launcher') }
    function Has-Vodka($d) {
        if (-not $d) { return $false }
        return [bool](Test-Path (Join-Path ([string]$d) 'vodka.exe'))
    }
    function Paths-Ok {
        $rt = Has-Vodka $script:cfg.runtime_dir
        $gm = $false
        if ($script:cfg.game_exe) { $gm = [bool](Test-Path -PathType Leaf ([string]$script:cfg.game_exe)) }
        return @($rt, $gm)
    }
    function Read-Cfg {
        foreach ($k in @($script:bind.Keys)) { $script:cfg[$k] = [bool]$script:bind[$k].Checked }
        foreach ($k in @($script:bindCombo.Keys)) { $script:cfg[$k] = [string]$script:bindCombo[$k].SelectedItem }
        $script:cfg.overlay_theme = $script:txTheme.Text
        $script:cfg.extra_env = $script:txExtra.Text
        $script:cfg.vram_gb = [int]$script:vramSlider.Value
        $script:cfg.ram_gb = [int]$script:ramSlider.Value
        $script:cfg.cache_dir = $script:txCache.Text.Trim()
    }
    function Sync-UI {
        $script:syncing = $true
        foreach ($k in @($script:bind.Keys)) { $script:bind[$k].Checked = [bool]$script:cfg[$k] }
        foreach ($k in @($script:bindCombo.Keys)) {
            $i = $script:bindCombo[$k].Items.IndexOf([string]$script:cfg[$k]); if ($i -ge 0) { $script:bindCombo[$k].SelectedIndex = $i }
        }
        $script:txTheme.Text = [string]$script:cfg.overlay_theme
        $script:txCache.Text = [string]$script:cfg.cache_dir
        $vv = [int]$script:cfg.vram_gb; if ($vv -ge 2) { $script:vramSlider.Value = $vv }
        $rv = [int]$script:cfg.ram_gb; if ($rv -ge 4 -and $rv -le 64) { $script:ramSlider.Value = $rv }
        $script:syncing = $false
        Update-VramInfo; Update-RamInfo
    }
    function Get-VramEnv($t) {
        $e = @{}
        if ($t -le 3) { $e['LARP_RENDER_SCALE'] = '0.5' } elseif ($t -le 5) { $e['LARP_RENDER_SCALE'] = '2/3' }
        if ($t -le 8) { $e['LARP_COPY_SLAB_REUSE'] = '1' }
        return $e
    }
    function Get-RamEnv($t) {
        $e = @{}
        if ($t -le 16) { $e['LARP_HOST_RAM_FLOOR_MB'] = '768'; $e['LARP_IN_WORLD_PIPELINE_WORKERS'] = '2' }
        if ($t -ge 24) { $e['LARP_KEEP_GRAPHICS_PIPELINES'] = 'base' }
        return $e
    }
    function Update-RamInfo {
        $t = [int]$script:ramSlider.Value
        $script:ramVal.Text = "$t GB"
        $e = Get-RamEnv $t
        $txt = (T 'PascalVODKA nemá pevný limit RAM. Posuvník vybere jen dokumentované volby: ')
        if ($e.Count -eq 0) { $txt += (T 'pro ') + $t + (T ' GB se nic nemění.') }
        else { $txt += (($e.Keys | Sort-Object | ForEach-Object { $_ + '=' + $e[$_] }) -join ', ') + '.' }
        $d = [double]$script:hw.ram
        if ($d -gt 0 -and $t -gt [math]::Ceiling($d)) { $txt += (T ' Pozor: máš jen ') + [math]::Round($d) + (T ' GB RAM, víc nastavovat nemá smysl.') }
        $script:ramInfo.Text = $txt
    }
    function Update-VramInfo {
        $t = [int]$script:vramSlider.Value
        $script:vramVal.Text = "$t GB"
        $e = Get-VramEnv $t
        $txt = (T 'PascalVODKA nemá pevný limit VRAM. Posuvník nastaví jen volby, které šetří paměť: ')
        if ($e.Count -eq 0) { $txt += (T 'pro ') + $t + (T ' GB a víc se nic nemění (plná kvalita).') }
        else { $txt += (($e.Keys | Sort-Object | ForEach-Object { $_ + '=' + $e[$_] }) -join ', ') + (T '. Škálování vykreslování platí jen při vypnutém upscaleru.') }
        $d = [double]$script:hw.vram
        if ($d -gt 0 -and -not $script:hw.vramEst -and $t -gt $d) { $txt += (T ' Pozor: nastavuješ víc, než má tvá karta (') + $d + (T ' GB), to nepomůže.') }
        $script:vramInfo.Text = $txt
    }
    function Apply-Preset($k) {
        Read-Cfg
        foreach ($key in @($script:presets[$k].Keys)) {
            if ($key -ne 'n' -and $key -ne 'd') { $script:cfg[$key] = $script:presets[$k][$key] }
        }
        $script:cfg.preset = $k
        Save-Cfg; Sync-UI; Refresh-UI
    }
    function Apply-Optimize {
        Read-Cfg
        $h = $script:hw; $i = Get-Info; $lines = @()
        if ($h.vendor -ne 'NVIDIA' -or [double]$h.vram -eq 0) { Show-Msg (T 'Nepodařilo se zjistit grafiku NVIDIA. Otevři Systém a klikni na Znovu detekovat.'); return }
        $script:cfg.safe_mode = $false; $script:cfg.skip_pipelines = $false
        $script:cfg.lighting_profile = $i.pascal; $script:cfg.low_vram = ([double]$h.vram -le 8)
        $script:cfg.light_effects = $true; $script:cfg.adaptive_mip = $true; $script:cfg.gpu_pref = $true
        $lines += (T 'Vypnuty náročné efekty, zapnuto rychlejší streamování textur a vysoký výkon GPU.')
        if ([double]$h.vram -ge 8 -and -not $i.g1060) {
            $script:cfg.resolution = '1920x1080'; $script:cfg.frame_rate = '30'; $script:cfg.fg_mode = $false
            $lines += (T 'Rozlišení 1920x1080, 30 FPS (karta má 8 GB+).')
        } else {
            $script:cfg.resolution = '1280x720'; $script:cfg.frame_rate = '20'; $script:cfg.fg_mode = $true
            $lines += (T 'Rozlišení 1280x720, render 20 FPS + frame generation 3x (60 FPS).')
        }
        $script:cfg.vram_custom = $true; $script:cfg.vram_gb = [int][math]::Floor([double]$h.vram); if ($h.vramEst) { $script:cfg.vram_gb = 6 }
        $lines += (T 'VRAM profil nastaven na ') + $script:cfg.vram_gb + ' GB.'
        $script:cfg.tex_boost = $false
        $script:cfg.ram_custom = $false; $script:cfg.ram_gb = [int][math]::Min(64, [math]::Max(4, [math]::Floor([double]$h.ram))); if ([double]$h.ram -le 0) { $script:cfg.ram_gb = 16 }
        $lines += (T 'RAM profil nastaven na ') + $script:cfg.ram_gb + (T ' GB, textury v režimu pro slabší kartu.')
        $script:cfg.workers = ([int]$h.threads -le 6)
        if ($script:cfg.workers) { $lines += (T 'Pipeline workery omezeny na 2 (procesor má ') + $h.threads + (T ' vláken).') }
        $script:cfg.shadows_far = $false
        $script:cfg.fast_start = $false; $script:cfg.prio_high = $false; $script:cfg.keep_pipes = ([double]$h.ram -ge 31)
        $lines += (T 'Bezpečné načítání: rychlý start, vzdálené stíny a experimentální textury jsou vypnuté, aby se textury načítaly správně.')
        $script:cfg.preset = 'stable'
        Save-Cfg; Sync-UI; Refresh-UI
        $lines += ''
        $lines += (T 'Ještě jednou: spusť v Opravách "Předkompilovat shadery" (10-30 min), nejvíc to pomůže proti sekání a pop-inu.')
        $lines += (T 'Frame generation 3x zapiš do settings.ini tlačítkem níže nebo nastav v F10.')
        Show-Msg ($lines -join "`n")
    }
    function Update-Paths {
        $script:cfg.runtime_dir = $script:txRt.Text.Trim(); $script:cfg.game_exe = $script:txGm.Text.Trim()
        if (Has-Vodka $script:cfg.runtime_dir) { $script:lblRt.Text = (T 'vodka.exe nalezen'); $script:lblRt.ForeColor = $script:Col.green }
        else { $script:lblRt.Text = (T 'vodka.exe nenalezen'); $script:lblRt.ForeColor = $script:Col.red }
        $ok = Paths-Ok
        if ($ok[1]) { $script:lblGm.Text = (T 'soubor nalezen'); $script:lblGm.ForeColor = $script:Col.green }
        else { $script:lblGm.Text = (T 'soubor nenalezen'); $script:lblGm.ForeColor = $script:Col.red }
        Refresh-UI
    }
    function Load-Hero {
        if (-not $script:fancy) { return }
        try {
            $hp = Join-Path $script:cfgDir 'hero.png'
            if (Test-Path $hp) {
                $bytes = [System.IO.File]::ReadAllBytes($hp)
                $ms = New-Object System.IO.MemoryStream (, $bytes)
                $script:heroImg = [System.Drawing.Image]::FromStream($ms)
                $script:hero.BgImage = $script:heroImg
            } else { $script:hero.BgImage = $null }
            $script:hero.Invalidate()
        } catch { Write-Log ('hero: ' + $_.Exception.Message) }
    }
    function Pick-Hero {
        $d = New-Object System.Windows.Forms.OpenFileDialog
        $d.Title = (T 'Vyber obrázek banneru'); $d.Filter = 'Images|*.png;*.jpg;*.jpeg;*.bmp'
        if ($d.ShowDialog() -ne 'OK') { return }
        try {
            $img = [System.Drawing.Image]::FromFile($d.FileName)
            $img.Save((Join-Path $script:cfgDir 'hero.png'), [System.Drawing.Imaging.ImageFormat]::Png)
            $img.Dispose()
            Load-Hero
        } catch { Show-Msg ((T 'Obrázek se nepodařilo načíst: ') + $_.Exception.Message) }
    }
    function Clear-Hero {
        try { Remove-Item (Join-Path $script:cfgDir 'hero.png') -Force -ErrorAction SilentlyContinue } catch {}
        Load-Hero
    }
    function Set-Lang($l) {
        $script:cfg.lang = $l
        foreach ($r in @($script:i18nReg)) {
            try { $r[0].Text = (T $r[1]); $r[0].Invalidate() } catch {}
        }
        if ($l -eq 'en') { $script:btnLang.Text = 'Language: EN' } else { $script:btnLang.Text = 'Jazyk: CZ' }
        try { Update-VramInfo; Update-RamInfo; Update-Paths } catch { Write-Log ('lang: ' + $_.Exception.Message) }
        try { Save-Cfg } catch {}
    }
    function Refresh-UI {
        $h = $script:hw; $i = Get-Info
        $presetName = (T 'Vlastní')
        if ($script:presets.Contains([string]$script:cfg.preset)) { $presetName = (T $script:presets[[string]$script:cfg.preset].n) }
        $script:sProfile.Text = $presetName
        $script:btnProfile.Text = (T 'Profil: ') + $presetName
        $script:sGpu.Text = [string]$h.gpu + $(if ([double]$h.vram -gt 0) { " - $($h.vram)$(if ($h.vramEst) { '+' }) GB" } else { '' })
        $script:sCpu.Text = "$($h.cpu)`n$($h.ram) GB RAM"
        $v = Get-Verdict
        $script:pillLbl.Text = $v[1]; $script:pillLbl.ForeColor = $script:LVL[$v[0]]
        $running = ($null -ne $script:gameProc) -and (-not $script:gameProc.HasExited)
        if ($running) { $script:pillLbl.Text = (T 'Hra běží'); $script:pillLbl.ForeColor = $script:Col.green }
        $ok = Paths-Ok
        $script:btnPlay.Enabled = ($ok[0] -and $ok[1] -and -not $running)
        $script:btnStop.Enabled = $running
        $stat = (T 'Připraveno ke hře'); if (-not ($ok[0] -and $ok[1])) { $stat = (T 'Chybí cesty') }; if ($running) { $stat = (T 'Hra běží') }
        $script:tStatus.Text = $stat
        $script:tGpu.Text = $i.short
        $script:tRes.Text = [string]$script:cfg.resolution
        if ($script:cfg.fg_mode) { $script:tFps.Text = "$($script:cfg.frame_rate) → 60 (FG)" } else { $script:tFps.Text = [string]$script:cfg.frame_rate }
        $sub = "$presetName  ·  $($script:cfg.resolution)  ·  $($i.short)"
        if ($script:cfg.safe_mode) { $sub += (T '  ·  čistý start') }
        $script:heroSub.Text = $sub
        $note = ''; $script:playNote.ForeColor = $script:Col.amber
        if (-not $ok[0]) { $note += (T 'Chybí složka PascalVODKA (vodka.exe). ') }
        if (-not $ok[1]) { $note += (T 'Chybí herní soubor game_scarlett_master.exe. ') }
        if ($note) { $note += (T 'Nastav je v záložce Cesty.') }
        if ($i.three) { $note = (T 'Tvoje GTX 1060 má jen 3 GB VRAM. PascalVODKA vyžaduje 6 GB a víc, hra se s ní nejspíš nenačte správně.'); $script:playNote.ForeColor = $script:Col.red }
        $script:playNote.Text = $note
        if ($ok[0] -and $ok[1]) { $script:lblConn.Text = (T 'Připojeno · Změnit') } else { $script:lblConn.Text = (T 'Nepřipojeno · Nastavit') }
        $script:sysG.Text = [string]$h.gpu
        $script:sysC.Text = [string]$h.cpu
        $script:sysR.Text = "$($h.ram) GB"
        $script:sysNote.Text = ("VRAM $($h.vram) GB" + $(if ($h.nv) { (Tf (T '  ·  ovladač NVIDIA {0}') $h.nv) } else { '' }) + (Tf (T '  ·  {0} jader / {1} vláken  ·  {2}') $h.cores $h.threads $h.os))
        # zvyrazneni aktivniho preset tlacitka
        foreach ($pk in @($script:presetBtns.Keys)) {
            if ($pk -eq [string]$script:cfg.preset) { Set-BtnStyle $script:presetBtns[$pk] 1 } else { Set-BtnStyle $script:presetBtns[$pk] 0 }
        }
        # seznam kontrol
        $keep = @($script:chkCard.Controls | Select-Object -First 1)
        $script:chkCard.Controls.Clear(); foreach ($kc in $keep) { $script:chkCard.Controls.Add($kc) }
        $yy = 46
        foreach ($c in (Get-Checks)) {
            Add-Dot $script:chkCard 18 ($yy + 2) $script:LVL[$c[1]]
            [void](New-Lbl $script:chkCard $c[0] 44 $yy 10 $script:Col.text $true 300 22)
            [void](New-Lbl $script:chkCard $c[2] 350 ($yy + 2) 9 $script:Col.muted $false 510 22)
            $yy += 40
        }
        Update-VramInfo
    }
    function Refresh-HW {
        $script:pillLbl.Text = (T 'Detekuji...'); $script:pillLbl.ForeColor = $script:Col.muted; [System.Windows.Forms.Application]::DoEvents()
        $script:hw = Get-HW
        try { ($script:hw | ConvertTo-Json -Depth 4) | Set-Content $script:hwFile -Encoding UTF8 } catch {}
        Refresh-UI
    }
    function Get-DataDir {
        if ($env:LARP_DATA_DIR) { return [string]$env:LARP_DATA_DIR }
        $d = Join-Path $env:LOCALAPPDATA 'larp\data'
        if (-not (Test-Path $d) -and $script:cfg.runtime_dir) {
            $d2 = Join-Path ([string]$script:cfg.runtime_dir) 'data'
            if (Test-Path $d2) { return $d2 }
        }
        return $d
    }
    function Test-GameRunning {
        if ($script:gameProc -and -not $script:gameProc.HasExited) { return $true }
        return [bool](@(Get-Process -Name vodka -ErrorAction SilentlyContinue).Count -gt 0)
    }
    function Expand-ZipSafe($zip, $dest) {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $root = [System.IO.Path]::GetFullPath($dest).TrimEnd('\') + '\'
        $arc = [System.IO.Compression.ZipFile]::OpenRead($zip)
        $n = 0
        try {
            foreach ($en in $arc.Entries) {
                if (-not $en.FullName) { continue }
                $target = [System.IO.Path]::GetFullPath((Join-Path $dest $en.FullName))
                if (-not $target.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase)) { continue }
                if ($en.FullName.EndsWith('/') -or $en.FullName.EndsWith('\')) { [void][System.IO.Directory]::CreateDirectory($target); continue }
                [void][System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($target))
                [System.IO.Compression.ZipFileExtensions]::ExtractToFile($en, $target, $true)
                $n++
            }
        } finally { $arc.Dispose() }
        return $n
    }
    function Import-Saves {
        if (Test-GameRunning) { Show-Msg (T 'Nejdřív zavři hru (vodka.exe), pak savy nahraj.'); return }
        $dd = Get-DataDir
        $q = [System.Windows.Forms.MessageBox]::Show((Tf 'Savy se zkopírují do složky:`n{0}`n`nNejdřív se celá tato složka zazálohuje do ZIPu vedle ní.`n`nAno = vybrat ZIP`nNe = vybrat složku`nZrušit = nic nedělat' $dd), (T 'Nahrát savy'), 'YesNoCancel', 'Question')
        if ($q -eq 'Cancel') { return }
        $src = $null; $isZip = $false
        if ($q -eq 'Yes') {
            $d = New-Object System.Windows.Forms.OpenFileDialog; $d.Filter = 'ZIP|*.zip'; $d.Title = (T 'Vyber ZIP se savy')
            if ($d.ShowDialog() -ne 'OK') { return }
            $src = $d.FileName; $isZip = $true
        } else {
            $d = New-Object System.Windows.Forms.FolderBrowserDialog; $d.Description = (T 'Vyber složku se savy')
            if ($d.ShowDialog() -ne 'OK') { return }
            $src = $d.SelectedPath
        }
        $tmp = $null
        try {
            [void][System.IO.Directory]::CreateDirectory($dd)
            if ((Get-ChildItem $dd -Force -ErrorAction SilentlyContinue | Measure-Object).Count -gt 0) {
                Add-Type -AssemblyName System.IO.Compression.FileSystem
                $bk = ($dd.TrimEnd('\') + '-backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.zip')
                [System.IO.Compression.ZipFile]::CreateFromDirectory($dd, $bk)
            } else { $bk = '' }
            if ($isZip) {
                $tmp = Join-Path $env:TEMP ('nova-saves-' + [guid]::NewGuid().ToString('N'))
                [void][System.IO.Directory]::CreateDirectory($tmp)
                [void](Expand-ZipSafe $src $tmp)
                $from = $tmp
            } else { $from = $src }
            $kids = @(Get-ChildItem $from -Force)
            if ($kids.Count -eq 1 -and $kids[0].PSIsContainer -and $kids[0].Name -ieq 'data') { $from = $kids[0].FullName }
            $cnt = @(Get-ChildItem $from -Recurse -File -Force -ErrorAction SilentlyContinue).Count
            if ($cnt -eq 0) { Show-Msg (T 'Ve vybraném zdroji nejsou žádné soubory.'); return }
            Copy-Item -Path (Join-Path $from '*') -Destination $dd -Recurse -Force
            $m = (Tf 'Hotovo. Zkopírováno souborů: {0}.' $cnt)
            if ($bk) { $m += "`n" + (Tf 'Záloha původních dat: {0}' $bk) }
            Show-Msg $m
        } catch { Show-Msg ((T 'Nahrání savů selhalo: ') + $_.Exception.Message) }
        finally { if ($tmp -and (Test-Path $tmp)) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue } }
    }
    function Export-Saves {
        $dd = Get-DataDir
        if (-not (Test-Path $dd)) { Show-Msg (Tf 'Složka {0} zatím neexistuje (vznikne po prvním spuštění hry).' (T 'dat')); return }
        $d = New-Object System.Windows.Forms.SaveFileDialog; $d.Filter = 'ZIP|*.zip'; $d.FileName = 'vodka-savy.zip'; $d.Title = (T 'Uložit zálohu savů')
        if ($d.ShowDialog() -ne 'OK') { return }
        try {
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            if (Test-Path $d.FileName) { Remove-Item $d.FileName -Force }
            [System.IO.Compression.ZipFile]::CreateFromDirectory($dd, $d.FileName)
            Show-Msg ((T 'Záloha uložena: ') + $d.FileName)
        } catch { Show-Msg ((T 'Záloha selhala: ') + $_.Exception.Message) }
    }
    function Open-Dir($d, $what) {
        if ($d -and (Test-Path $d)) { Start-Process explorer.exe $d } else { Show-Msg (Tf (T 'Složka {0} zatím neexistuje (vznikne po prvním spuštění hry).') (T $what)) }
    }
    function Find-Ini {
        $cands = @()
        if ($script:cfg.runtime_dir) { $cands += (Join-Path $script:cfg.runtime_dir 'settings.ini') }
        $cands += (Join-Path $env:LOCALAPPDATA 'larp\data\settings.ini'), (Join-Path $env:LOCALAPPDATA 'larp\settings.ini')
        foreach ($c in $cands) { if (Test-Path $c) { return $c } }
        foreach ($root in @($script:cfg.runtime_dir, (Join-Path $env:LOCALAPPDATA 'larp'))) {
            if ($root -and (Test-Path $root)) {
                $f = Get-ChildItem $root -Filter 'settings.ini' -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1
                if ($f) { return $f.FullName }
            }
        }
        return ''
    }
    function Open-Ini {
        $ini = Find-Ini
        if ($ini) { Start-Process notepad.exe $ini } else { Show-Msg (T 'settings.ini zatím nebyl nalezen. Vznikne po prvním spuštění hry; do té doby nastav frame generation v F10 přímo ve hře.') }
    }
    function Write-FgIni {
        $ini = Find-Ini
        if (-not $ini) { Show-Msg (T 'settings.ini zatím nebyl nalezen. Spusť hru jednou (vznikne), nebo nastav frame generation v F10 přímo ve hře (frame_generator = mvfg, frame_generation = 3x).'); return }
        $r = [System.Windows.Forms.MessageBox]::Show((Tf (T 'Upravím soubor:`n{0}`n`nZáloha: settings.ini.nova-bak`nNastavím frame_generator = mvfg a frame_generation = 3x. Pokračovat?') $ini), (T 'Potvrdit'), 'YesNo', 'Question')
        if ($r -ne 'Yes') { return }
        try {
            Copy-Item $ini ($ini + '.nova-bak') -Force
            $lines = @(Get-Content $ini -Encoding UTF8)
            $kv = [ordered]@{ frame_generator = 'mvfg'; frame_generation = '3x' }
            foreach ($key in $kv.Keys) {
                $done = $false
                for ($ix = 0; $ix -lt $lines.Count; $ix++) {
                    if ($lines[$ix] -match ('^\s*' + $key + '\s*=')) { $lines[$ix] = "$key = $($kv[$key])"; $done = $true }
                }
                if (-not $done) { $lines += "$key = $($kv[$key])" }
            }
            [System.IO.File]::WriteAllLines($ini, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
            Show-Msg (T 'Hotovo. Frame generation 3x je zapsán do settings.ini.')
        } catch { Show-Msg ((T 'Zápis se nepodařil: ') + $_.Exception.Message) }
    }
    function Set-PowerPlan {
        $r = [System.Windows.Forms.MessageBox]::Show((T 'Přepnout Windows na plán napájení Vysoký výkon? (Můžeš to vrátit v Nastavení napájení.)'), (T 'Potvrdit'), 'YesNo', 'Question')
        if ($r -ne 'Yes') { return }
        try {
            $o = & powercfg.exe /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>&1 | Out-String
            if ($LASTEXITCODE -eq 0) { Show-Msg (T 'Plán napájení Vysoký výkon je aktivní.') } else { Show-Msg ((T 'Nepodařilo se přepnout plán: ') + $o) }
        } catch { Show-Msg ((T 'Chyba: ') + $_.Exception.Message) }
    }
    function Set-GpuPref($exe) {
        try {
            $k = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
            if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }
            Set-ItemProperty -Path $k -Name $exe -Value 'GpuPreference=2;' -Type String
        } catch { Write-Log ('GpuPref: ' + $_.Exception.Message) }
    }
    function Build-Env($psi) {
        $c = $script:cfg
        $ev = $psi.EnvironmentVariables
        $ev['LARP_RESOLUTION'] = [string]$c.resolution
        $ev['LARP_FRAME_RATE'] = [string]$c.frame_rate
        $ev['LARP_PIPELINE_BANNER'] = 'startup'
        if ($c.panel_scale) { $ev['LARP_PANEL_SCALE'] = [string]$c.panel_scale }
        if (([string]$c.overlay_theme).Trim()) { $ev['LARP_OVERLAY_THEME'] = ([string]$c.overlay_theme).Trim() }
        if ($c.hitch_log) { $ev['LARP_HITCH_MS'] = '100' }
        if ($c.fg_mode) { $ev['LARP_FG_TURN_RESET'] = '8' }
        if (([string]$c.cache_dir).Trim()) { $ev['LARP_CACHE_DIR'] = ([string]$c.cache_dir).Trim() }
        if (-not $c.safe_mode) {
            if ($c.shadows_far) { $ev['GTX10_OMBRES'] = 'far' }
            if ($c.lighting_profile) {
                $ev['LARP_AMBIENT'] = '0.8'; $ev['LARP_AMBIENT_ASIDE'] = '1'; $ev['LARP_AMBIENT_SPECULAR'] = '0'
                $ev['LARP_AMBIENT_LIVE'] = (Join-Path ([string]$c.runtime_dir) 'ambient-live.txt')
            }
            if ($c.skip_pipelines) { $ev['LARP_SKIP_PIPELINES'] = 'f22a76fcb967ee59,b58eb3ca6ee46427,f607780aa8e502d0' }
            if ($c.low_vram) {
                $ev['LARP_COPY_SLAB_REUSE'] = '1'
                if ([double]$script:hw.ram -gt 0 -and [double]$script:hw.ram -le 16.5) { $ev['LARP_HOST_RAM_FLOOR_MB'] = '768' }
            }
            if ($c.light_effects) {
                foreach ($k in 'LARP_DEPTH_OF_FIELD', 'LARP_VIGNETTE', 'LARP_AIM_VIGNETTE', 'LARP_DARK_EDGES', 'LARP_HEAT_HAZE') { $ev[$k] = '0' }
            }
            if ($c.adaptive_mip) { $ev['LARP_ADAPTIVE_MIP_LIMITS'] = '1' }
            if ($c.workers) { $ev['LARP_IN_WORLD_PIPELINE_WORKERS'] = '2' }
            if ($c.keep_pipes -and -not $c.fast_start) { $ev['LARP_KEEP_GRAPHICS_PIPELINES'] = 'base' }
            if ($c.fast_start) { $ev['LARP_LAZY_PIPELINES'] = '1' }
            if ($c.becores) { $ev['LARP_BG_ECORES'] = '0' }
            if (([string]$c.disk_cache) -match '^(\d+)\s*GB') { $ev['LARP_DSTORAGE_ZLIB_CAP_MB'] = [string]([int]$Matches[1] * 1024) }
            if ($c.tex_boost) { $ev['LARP_ADAPTIVE_MIP_LIMITS'] = '1'; $ev['LARP_COPY_SLAB_REUSE'] = '1' }
            if ($c.ram_custom) {
                $re = Get-RamEnv ([int]$c.ram_gb)
                foreach ($k in @($re.Keys)) { if (-not ($c.fast_start -and $k -eq 'LARP_KEEP_GRAPHICS_PIPELINES')) { $ev[$k] = $re[$k] } }
            }
            if ($c.vram_custom) {
                $ve = Get-VramEnv ([int]$c.vram_gb)
                foreach ($k in @($ve.Keys)) { $ev[$k] = $ve[$k] }
            }
            if (([string]$c.render_scale).Trim() -and ([string]$c.render_scale).Trim() -ne 'Auto') { $ev['LARP_RENDER_SCALE'] = ([string]$c.render_scale).Trim() }
            foreach ($line in ([string]$c.extra_env -split "`r?`n")) {
                $line = $line.Trim()
                $ix = $line.IndexOf('=')
                if ($ix -gt 0) {
                    $k = $line.Substring(0, $ix).Trim(); $val = $line.Substring($ix + 1).Trim()
                    if ($k.ToUpper().StartsWith('LARP_')) { $ev[$k] = $val }
                }
            }
        }
    }
    $script:gameProc = $null
    function Start-Game {
        Read-Cfg; Save-Cfg
        $ok = Paths-Ok
        if (-not ($ok[0] -and $ok[1])) { Show-Msg (T 'Nejdřív nastav cesty v záložce Cesty.'); return }
        $vodka = Join-Path ([string]$script:cfg.runtime_dir) 'vodka.exe'
        $r = [System.Windows.Forms.MessageBox]::Show((Tf (T 'Nova spustí:`n{0}`n`nSpouštěj jen soubory z důvěryhodných zdrojů. Pokračovat?') $vodka), (T 'Potvrdit spuštění'), 'YesNo', 'Question')
        if ($r -ne 'Yes') { return }
        try {
            $sc1 = Join-Path ([string]$script:cfg.runtime_dir) 'cache\shaders'; $sc2 = Join-Path $env:LOCALAPPDATA 'larp\cache\shaders'; if (([string]$script:cfg.cache_dir).Trim()) { $sc1 = Join-Path ([string]$script:cfg.cache_dir).Trim() 'shaders' }
            $hasSh = $false
            foreach ($sd in @($sc1, $sc2)) { if ((Test-Path $sd) -and (@(Get-ChildItem $sd -Recurse -File -ErrorAction SilentlyContinue | Select-Object -First 1).Count -gt 0)) { $hasSh = $true } }
            if (-not $hasSh) {
                $q = [System.Windows.Forms.MessageBox]::Show((T (T 'Shadery zatím nejsou předkompilované, první start proto potrvá mnoho minut.`n`nAno = předkompilovat teď (10-30 min, jednou)`nNe = spustit hru hned`nZrušit = nic nedělat')), (T 'Rychlejší načítání'), 'YesNoCancel', 'Question')
                if ($q -eq 'Cancel') { return }
                if ($q -eq 'Yes') { Run-Tool 'precompile'; Show-Page 'fix'; return }
            }
            if ($script:cfg.gpu_pref) { Set-GpuPref $vodka }
            $psi = New-Object System.Diagnostics.ProcessStartInfo
            $runPascal = Join-Path ([string]$script:cfg.runtime_dir) 'Run-Pascal.cmd'
            if ($script:cfg.use_run_pascal -and (Test-Path $runPascal)) { $psi.FileName = $env:ComSpec; $psi.Arguments = '/c "' + $runPascal + '"' }
            else { $psi.FileName = $vodka; $psi.Arguments = 'run "' + $script:cfg.game_exe + '" --execute --console series-s' }
            $psi.WorkingDirectory = [string]$script:cfg.runtime_dir; $psi.UseShellExecute = $false
            Build-Env $psi
            $script:gameProc = [System.Diagnostics.Process]::Start($psi)
            if ($script:cfg.prio_high) { try { $script:gameProc.PriorityClass = [System.Diagnostics.ProcessPriorityClass]::AboveNormal } catch {} }
            Refresh-UI
            if ($script:cfg.close_after) { $form.Close() }
        } catch { Show-Msg ((T 'Spuštění selhalo: ') + $_.Exception.Message) }
    }
    function Stop-Game {
        if ($script:gameProc -and -not $script:gameProc.HasExited) {
            try { & taskkill.exe /PID $script:gameProc.Id /T /F 2>&1 | Out-Null } catch {}
        }
        Start-Sleep -Milliseconds 400
        Refresh-UI
    }
    function Run-Tool($name) {
        $rt = [string]$script:cfg.runtime_dir
        if (-not (Has-Vodka $rt)) { $script:txOut.Text = (T 'Nejdřív vyber složku PascalVODKA v záložce Cesty.'); return }
        $vodka = Join-Path $rt 'vodka.exe'
        switch ($name) {
            'check' {
                $s = Join-Path $rt 'scripts\check-install.ps1'
                if (-not (Test-Path $s)) { $script:txOut.Text = (T 'scripts\check-install.ps1 nenalezen v této verzi PascalVODKA.'); return }
                $script:txOut.Text = (T 'Pracuji...'); [System.Windows.Forms.Application]::DoEvents()
                Push-Location $rt
                try { $o = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $s 2>&1 | Out-String } catch { $o = $_.Exception.Message }
                Pop-Location
                $script:txOut.Text = ($o -replace "`r?`n", "`r`n")
            }
            'config' {
                $script:txOut.Text = (T 'Pracuji...'); [System.Windows.Forms.Application]::DoEvents()
                Push-Location $rt
                try { $o = & $vodka config 2>&1 | Out-String } catch { $o = $_.Exception.Message }
                Pop-Location
                $script:txOut.Text = ($o -replace "`r?`n", "`r`n")
            }
            'precompile' {
                if (-not (Test-Path -PathType Leaf ([string]$script:cfg.game_exe))) { $script:txOut.Text = (T 'Nejdřív vyber herní soubor v záložce Cesty.'); return }
                $psi = New-Object System.Diagnostics.ProcessStartInfo
                $psi.FileName = $env:ComSpec; $psi.Arguments = '/c start "Nova - shadery" cmd /k ""' + $vodka + '" prepare-shaders "' + $script:cfg.game_exe + '" --pipelines"'
                $psi.WorkingDirectory = $rt; $psi.UseShellExecute = $false
                Build-Env $psi
                try { [void][System.Diagnostics.Process]::Start($psi); $script:txOut.Text = (T 'Předkompilace shaderů běží v samostatném okně (10-30 minut). Až skončí, hru spusť.') }
                catch { $script:txOut.Text = $_.Exception.Message }
            }
            'clear-cache' {
                $d = Join-Path $rt 'cache\shaders'
                if (-not (Test-Path $d)) { $d = Join-Path $env:LOCALAPPDATA 'larp\cache\shaders' }
                if (-not (Test-Path $d)) { $script:txOut.Text = (T 'Složka cache\shaders nenalezena (cesty zjistíš přes vodka config).'); return }
                $r = [System.Windows.Forms.MessageBox]::Show((Tf (T 'Smazat {0} ? Příští start bude delší.') $d), 'Nova Launcher', 'YesNo', 'Question')
                if ($r -eq 'Yes') { Remove-Item $d -Recurse -Force -ErrorAction SilentlyContinue; $script:txOut.Text = (T 'Shader cache smazána.') }
            }
            'open-folder' { Start-Process explorer.exe $rt }
            'configure' {
                $cf = Join-Path $rt 'configure.cmd'
                if (-not (Test-Path $cf)) { $script:txOut.Text = (T 'configure.cmd nenalezen ve složce PascalVODKA.'); return }
                try { Start-Process -FilePath $env:ComSpec -ArgumentList ('/c "' + $cf + '"') -WorkingDirectory $rt; $script:txOut.Text = (T 'configure.cmd běží v samostatném okně. Potvrď výzvu správce a po skončení hru restartuj.') }
                catch { $script:txOut.Text = $_.Exception.Message }
            }
        }
    }

    # prepinani fg_mode -> FPS 20
    if ($script:bind.ContainsKey('fg_mode')) {
        $script:bind['fg_mode'].Add_CheckedChanged({
                if ($script:syncing) { return }
                if ($script:bind['fg_mode'].Checked) {
                    $i = $script:bindCombo['frame_rate'].Items.IndexOf('20'); if ($i -ge 0) { $script:bindCombo['frame_rate'].SelectedIndex = $i }
                }
            })
    }
    if ($script:bind.ContainsKey('ram_custom')) { $script:bind['ram_custom'].Add_CheckedChanged({ if (-not $script:syncing) { Update-RamInfo } }) }
    if ($script:bind.ContainsKey('vram_custom')) { $script:bind['vram_custom'].Add_CheckedChanged({ if (-not $script:syncing) { Update-VramInfo } }) }

    Load-Hero
    $script:i18nBuilding = $false
    if ($script:cfg.lang -eq 'en') { $script:btnLang.Text = 'Language: EN' }
    $form.Add_Shown({ Write-Log 'form Shown'; try { $form.Activate() } catch {} })
    $form.Add_FormClosing({ param($s, $e) Write-Log ('FormClosing: ' + $e.CloseReason); try { Read-Cfg; Save-Cfg } catch {} })

    # casovac: chyby do logu + stav hry
    $script:errSeen = 0
    $script:errTimer = New-Object System.Windows.Forms.Timer
    $script:errTimer.Interval = 1500
    $script:errTimer.Add_Tick({
            try {
                while ($script:errSeen -lt $Error.Count) {
                    $er = $Error[$Error.Count - 1 - $script:errSeen]
                    Write-Log ('ERR: ' + ($er | Out-String))
                    $script:errSeen++
                }
                if ($script:fancy) { $le = [NovaUI.Gfx]::LastError; if ($le) { Write-Log ('PAINT: ' + $le); [NovaUI.Gfx]::LastError = '' } }
                if ($script:gameProc -and $script:gameProc.HasExited -and -not $script:gameDoneShown) { $script:gameDoneShown = $true; Refresh-UI }
                if ($script:gameProc -and -not $script:gameProc.HasExited) { $script:gameDoneShown = $false }
            } catch {}
        })
    $script:errTimer.Start()

    # --- start: nejdriv okno (z cache), pak realna detekce ---
    if (-not $script:cfg.runtime_dir) { $f = Find-Runtime; if ($f) { $script:cfg.runtime_dir = $f; $script:txRt.Text = $f } }
    $firstRun = -not (Test-Path $script:cfgFile)
    Sync-UI
    Show-Page 'home'
    Update-Paths
    Refresh-UI
    $script:startTimer = New-Object System.Windows.Forms.Timer
    $script:startTimer.Interval = 250
    $script:startTimer.Add_Tick({
            $script:startTimer.Stop()
            try {
                Write-Log 'tick: detekce start'
                $script:hw = Get-HW
                Write-Log 'tick: detekce hotova'
                try { ($script:hw | ConvertTo-Json -Depth 4) | Set-Content $script:hwFile -Encoding UTF8 } catch {}
                if ($firstRun) {
                    $i = Get-Info
                    if ([double]$script:hw.vram -ge 8 -and -not $i.g1060) { $rec = 'quality' } else { $rec = 'stable' }
                    Apply-Preset $rec
                    $script:cfg.vram_gb = [int][math]::Floor([double]$script:hw.vram); Sync-UI
                }
                Save-Cfg
                Write-Log 'tick: refresh start'
                Refresh-UI
                Write-Log 'tick: refresh hotov'
            } catch { Write-Log ('Detekce: ' + $_.Exception.Message) }
        })
    $script:startTimer.Start()
    Write-Log 'okno sestaveno'
    try { if ($script:splash) { $script:splash.Close() } } catch {}
    Write-Log 'okno se otevira'
    [void][System.Windows.Forms.Application]::Run($form)
    Write-Log 'okno zavreno'
} catch {
    try { if ($script:splash) { $script:splash.Close() } } catch {}
    Write-Log ('FATAL: ' + $_.Exception.ToString() + "`n" + $_.ScriptStackTrace)
    try { [System.Windows.Forms.MessageBox]::Show("Nova se nespustila:`n`n" + $_.Exception.Message + "`n`nLog: " + $script:logFile, 'Nova Launcher') | Out-Null } catch {}
}
