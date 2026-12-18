param([string]$dossier)
# COULEURS_OBJETS.ps1 : lit les couleurs de trait des objets copies par TypeEdit (metafichier EMF du presse-papiers)
# et les associe aux objets de objets.txt par leur boite englobante. Ecrit couleurs.txt (index;R;G;B;mode) et log.txt.
$ErrorActionPreference = 'Continue'
if (-not (Test-Path $dossier)) { New-Item -ItemType Directory -Path $dossier -Force | Out-Null }
$log = Join-Path $dossier 'log.txt'
$sortie = Join-Path $dossier 'couleurs.txt'
Set-Content -Path $log -Value ('COULEURS_OBJETS ' + (Get-Date))
function L($s) { Add-Content -Path $log -Value $s }
if (Test-Path $sortie) { Remove-Item $sortie -Force }
$src = @'
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Text;
using System.Runtime.InteropServices;

public class EmfGroup
{
    public uint Color;
    public int X0, Y0, X1, Y1;
    public bool Has;
    public bool Used;
}

public static class EmfColors
{
    [DllImport("user32.dll")] static extern bool OpenClipboard(IntPtr h);
    [DllImport("user32.dll")] static extern IntPtr GetClipboardData(uint f);
    [DllImport("user32.dll")] static extern bool CloseClipboard();
    [DllImport("gdi32.dll")] static extern uint GetEnhMetaFileBits(IntPtr h, uint n, byte[] b);

    public static byte[] ReadClipboardEmf()
    {
        byte[] res = null;
        if (!OpenClipboard(IntPtr.Zero)) return null;
        try
        {
            IntPtr h = GetClipboardData(14);
            if (h != IntPtr.Zero)
            {
                uint n = GetEnhMetaFileBits(h, 0, null);
                if (n > 0)
                {
                    res = new byte[n];
                    GetEnhMetaFileBits(h, n, res);
                }
            }
        }
        finally { CloseClipboard(); }
        return res;
    }

    static uint U(byte[] b, int o) { return BitConverter.ToUInt32(b, o); }
    static int I(byte[] b, int o) { return BitConverter.ToInt32(b, o); }

    static void Add(EmfGroup g, int x, int y)
    {
        if (g == null) return;
        if (!g.Has) { g.X0 = g.X1 = x; g.Y0 = g.Y1 = y; g.Has = true; return; }
        if (x < g.X0) g.X0 = x;
        if (x > g.X1) g.X1 = x;
        if (y < g.Y0) g.Y0 = y;
        if (y > g.Y1) g.Y1 = y;
    }

    static EmfGroup NewGroup(List<EmfGroup> groups, uint color)
    {
        EmfGroup g = new EmfGroup();
        g.Color = color & 0xFFFFFF;
        groups.Add(g);
        return g;
    }

    public static List<EmfGroup> Parse(byte[] b)
    {
        Dictionary<uint, uint> pens = new Dictionary<uint, uint>();
        List<EmfGroup> groups = new List<EmfGroup>();
        EmfGroup cur = null;
        int cx = 0, cy = 0;
        int off = 0;
        while (off + 8 <= b.Length)
        {
            uint t = U(b, off);
            int s = (int)U(b, off + 4);
            if (s < 8 || off + s > b.Length) break;
            if (t == 14) break;
            switch (t)
            {
                case 38:
                    pens[U(b, off + 8)] = U(b, off + 24);
                    break;
                case 95:
                    pens[U(b, off + 8)] = U(b, off + 40);
                    break;
                case 37:
                    {
                        uint ih = U(b, off + 8);
                        uint col;
                        if ((ih & 0x80000000u) != 0)
                        {
                            uint k = ih & 0x7FFFFFFFu;
                            if (k == 7) cur = NewGroup(groups, 0);
                            else if (k == 6) cur = NewGroup(groups, 0xFFFFFF);
                            else if (k == 8) cur = null;
                        }
                        else if (pens.TryGetValue(ih, out col))
                        {
                            cur = NewGroup(groups, col);
                        }
                    }
                    break;
                case 27:
                    cx = I(b, off + 8); cy = I(b, off + 12);
                    break;
                case 54:
                    {
                        int x = I(b, off + 8), y = I(b, off + 12);
                        Add(cur, cx, cy); Add(cur, x, y);
                        cx = x; cy = y;
                    }
                    break;
                case 42:
                case 43:
                case 44:
                    {
                        int l = I(b, off + 8), tp = I(b, off + 12), r = I(b, off + 16), bt = I(b, off + 20);
                        Add(cur, l, tp); Add(cur, r, bt);
                    }
                    break;
                case 85: case 86: case 87: case 88: case 89:
                    {
                        int n = (int)U(b, off + 24);
                        int p = off + 28;
                        for (int i = 0; i < n && p + 4 <= off + s; i++, p += 4)
                            Add(cur, BitConverter.ToInt16(b, p), BitConverter.ToInt16(b, p + 2));
                    }
                    break;
                case 90: case 91:
                    {
                        int np = (int)U(b, off + 24);
                        int total = (int)U(b, off + 28);
                        int p = off + 32 + 4 * np;
                        for (int i = 0; i < total && p + 4 <= off + s; i++, p += 4)
                            Add(cur, BitConverter.ToInt16(b, p), BitConverter.ToInt16(b, p + 2));
                    }
                    break;
                case 2: case 3: case 4: case 5: case 6:
                    {
                        int n = (int)U(b, off + 24);
                        int p = off + 28;
                        for (int i = 0; i < n && p + 8 <= off + s; i++, p += 8)
                            Add(cur, I(b, p), I(b, p + 4));
                    }
                    break;
                case 7: case 8:
                    {
                        int np = (int)U(b, off + 24);
                        int total = (int)U(b, off + 28);
                        int p = off + 32 + 4 * np;
                        for (int i = 0; i < total && p + 8 <= off + s; i++, p += 8)
                            Add(cur, I(b, p), I(b, p + 4));
                    }
                    break;
            }
            off += s;
        }
        List<EmfGroup> res = new List<EmfGroup>();
        foreach (EmfGroup g in groups) if (g.Has) res.Add(g);
        return res;
    }

    static double Num(string s)
    {
        return double.Parse(s.Trim().Replace(',', '.'), CultureInfo.InvariantCulture);
    }

    // Lit objets.txt (index;minX;minY;maxX;maxY) puis rend les lignes "index;R;G;B;mode".
    public static string Run(byte[] emf, string objetsPath, out string log)
    {
        StringBuilder lg = new StringBuilder();
        StringBuilder sb = new StringBuilder();
        List<EmfGroup> groups = Parse(emf);
        string[] lines = File.ReadAllLines(objetsPath);
        List<double[]> objs = new List<double[]>();
        for (int i = 1; i < lines.Length; i++)
        {
            if (lines[i].Trim().Length == 0) continue;
            string[] f = lines[i].Split(';');
            objs.Add(new double[] { Num(f[1]), Num(f[2]), Num(f[3]), Num(f[4]) });
        }
        lg.AppendLine("groupes de trace : " + groups.Count + " ; objets : " + objs.Count);
        if (groups.Count == 0 || objs.Count == 0) { log = lg.ToString(); return ""; }

        double ox0 = double.MaxValue, oy0 = double.MaxValue, ox1 = double.MinValue, oy1 = double.MinValue;
        foreach (double[] o in objs)
        {
            if (o[0] < ox0) ox0 = o[0];
            if (o[1] < oy0) oy0 = o[1];
            if (o[2] > ox1) ox1 = o[2];
            if (o[3] > oy1) oy1 = o[3];
        }
        double gx0 = double.MaxValue, gy0 = double.MaxValue, gx1 = double.MinValue, gy1 = double.MinValue;
        foreach (EmfGroup g in groups)
        {
            if (g.X0 < gx0) gx0 = g.X0;
            if (g.Y0 < gy0) gy0 = g.Y0;
            if (g.X1 > gx1) gx1 = g.X1;
            if (g.Y1 > gy1) gy1 = g.Y1;
        }
        double ow = ox1 - ox0, oh = oy1 - oy0, gw = gx1 - gx0, gh = gy1 - gy0;
        double sc = 0;
        if (ow >= oh && ow > 1e-12) sc = gw / ow;
        else if (oh > 1e-12) sc = gh / oh;
        lg.AppendLine("echelle emf/unite : " + sc.ToString(CultureInfo.InvariantCulture));
        double tol = Math.Max(8.0, 0.0008 * Math.Max(gw, gh));
        int ok = 0, inconnu = 0;
        for (int i = 0; i < objs.Count; i++)
        {
            double[] o = objs[i];
            int best = -1;
            double bd = double.MaxValue;
            if (sc > 0)
            {
                double ex0 = gx0 + (o[0] - ox0) * sc, ex1 = gx0 + (o[2] - ox0) * sc;
                double ey0 = gy1 - (o[3] - oy0) * sc, ey1 = gy1 - (o[1] - oy0) * sc;
                for (int k = 0; k < groups.Count; k++)
                {
                    EmfGroup g = groups[k];
                    if (g.Used) continue;
                    double d = Math.Max(Math.Max(Math.Abs(g.X0 - ex0), Math.Abs(g.X1 - ex1)), Math.Max(Math.Abs(g.Y0 - ey0), Math.Abs(g.Y1 - ey1)));
                    if (d < bd) { bd = d; best = k; }
                }
            }
            if (best >= 0 && bd <= tol)
            {
                groups[best].Used = true;
                uint c = groups[best].Color;
                sb.AppendLine(i + ";" + (c & 255) + ";" + ((c >> 8) & 255) + ";" + ((c >> 16) & 255) + ";bbox");
                ok++;
            }
            else
            {
                sb.AppendLine(i + ";-;-;-;aucun");
                inconnu++;
            }
        }
        lg.AppendLine("associes par boite : " + ok + " ; sans trace : " + inconnu + " ; tolerance " + tol.ToString(CultureInfo.InvariantCulture));
        log = lg.ToString();
        return sb.ToString();
    }
}

'@
try { Add-Type -TypeDefinition $src -Language CSharp } catch { L ('Add-Type : ' + $_); exit 1 }
try {
  $emf = [EmfColors]::ReadClipboardEmf()
  if ($emf -eq $null) { L 'pas de metafichier dans le presse-papiers'; exit 2 }
  L ('emf : ' + $emf.Length + ' octets')
  [IO.File]::WriteAllBytes((Join-Path $dossier 'dernier.emf'), $emf)
  $lg = ''
  $res = [EmfColors]::Run($emf, (Join-Path $dossier 'objets.txt'), [ref]$lg)
  L $lg
  Set-Content -Path $sortie -Value $res -Encoding ASCII
  L 'fin'
} catch { L ('erreur : ' + $_) ; exit 3 }
