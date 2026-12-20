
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
