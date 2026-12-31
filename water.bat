<# :
@echo off
rem Chuot trai: keo. Chuot phai: day. Cach: them nuoc. Trai + Cach: xoa nuoc.
rem Ctrl + trai: tao tuong. Ctrl + phai: xoa tuong.
rem Lan con lan: doi do rong (hien vong tron).
rem Keo tha file .txt len file nay de dung lam canh. Ctrl+C de dung.
set "BAT=%~f0"
set "CANH=%~1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "iex ([IO.File]::ReadAllText($env:BAT))"
pause
exit /b
#>

$code = @"
using System;
using System.Collections.Generic;
using System.Text;
using System.Runtime.InteropServices;

public class Chuot {
    [StructLayout(LayoutKind.Explicit, Size = 20)]
    struct Rec {
        [FieldOffset(0)] public short loai;
        [FieldOffset(4)] public short x;
        [FieldOffset(6)] public short y;
        [FieldOffset(8)] public uint nut;
        [FieldOffset(16)] public uint co;
    }
    [DllImport("kernel32.dll")] static extern IntPtr GetStdHandle(int n);
    [DllImport("kernel32.dll")] static extern bool GetConsoleMode(IntPtr h, out uint m);
    [DllImport("kernel32.dll")] static extern bool SetConsoleMode(IntPtr h, uint m);
    [DllImport("kernel32.dll")] static extern bool GetNumberOfConsoleInputEvents(IntPtr h, out uint n);
    [DllImport("kernel32.dll", EntryPoint = "ReadConsoleInputW")]
    static extern bool ReadConsoleInput(IntPtr h, out Rec r, uint len, out uint n);

    [DllImport("user32.dll")] static extern short GetAsyncKeyState(int phim);
    public static bool Giu(int phim) { return (GetAsyncKeyState(phim) & 0x8000) != 0; }

    static IntPtr vao;
    static uint cu;
    public static int X, Y;
    public static uint Nut;

    static int lan;
    public static int LayLan() { int k = lan; lan = 0; return k; }

    public static void Bat() {
        vao = GetStdHandle(-10);
        GetConsoleMode(vao, out cu);
        // bat su kien chuot, tat QuickEdit (boi den chu)
        SetConsoleMode(vao, (cu | 0x10u | 0x80u) & ~0x40u);
    }
    public static void Tat() { SetConsoleMode(vao, cu); }

    public static void Doc() {
        uint n, da;
        while (GetNumberOfConsoleInputEvents(vao, out n) && n > 0) {
            Rec r;
            if (!ReadConsoleInput(vao, out r, 1, out da)) break;
            if (r.loai != 2) continue;
            if (r.co == 4) lan += Math.Sign((int)r.nut);   // lan con lan
            else if (r.co != 8) { X = r.x; Y = r.y; Nut = r.nut & 0xFFFF; }
        }
    }
}

public class Nuoc {
    public double TRONG_LUC = 1, P = 4, V = 8;   // trong luc, ap suat, do nhot
    const int W = 69, H = 28;
    public int GIOI_HAN = 4000;                  // so hat nuoc toi da
    const int LW = W / 2 + 2, LH = H + 2;       // luoi o 2x2 de tim hat gan nhau
    int[] dau = new int[LW * LH], ke = new int[1024];
    int[] pi = new int[1 << 15], pj = new int[1 << 15];
    double[] pw = new double[1 << 15];
    int soCap;
    class Hat { public double x, y, vx, vy, fx, fy, d; public bool tuong; }
    List<Hat> ds = new List<Hat>();
    HashSet<int> o_tuong = new HashSet<int>();

    static int Khoa(double x, double y) {
        return (int)Math.Floor(y + 0.5) * 1000 + (int)Math.Floor(x + 0.5);
    }
    bool LaTuong(double x, double y) { return o_tuong.Contains(Khoa(x, y)); }

    // di tung buoc nho de khong xuyen tuong, va khong ra khoi man hinh
    void DiChuyen(Hat a) {
        int n = 1 + (int)(Math.Max(Math.Abs(a.vx), Math.Abs(a.vy)) / 0.4);
        for (int i = 0; i < n; i++) {
            double x = a.x + a.vx / n, y = a.y + a.vy / n;
            if (x < 0 || x > W - 2 || LaTuong(x, a.y)) { a.vx = 0; x = a.x; }
            if (y < 0 || y > 2 * H - 2 || LaTuong(x, y)) { a.vy = 0; y = a.y; }
            a.x = x; a.y = y;
        }
    }

    public Nuoc(string[] dong) {
        for (int r = 0; r < dong.Length; r++)
            for (int c = 0; c < Math.Min(W, dong[r].Length); c++) {
                if (char.IsWhiteSpace(dong[r][c])) continue;
                for (int n = 0; n < 2; n++) {
                    Hat h = new Hat();
                    h.x = c; h.y = r * 2 + n; h.tuong = dong[r][c] == '#';
                    ds.Add(h);
                    if (h.tuong) o_tuong.Add(Khoa(h.x, h.y));
                }
            }
    }

    double truocX, truocY;
    int truocCot, truocHang;
    bool dangKeo, dangVe;
    public int R = 8;                      // ban kinh, chinh bang con lan
    DateTime hienDen;
    Random ngau = new Random();

    public void DoiCo(int lan) {
        if (lan == 0) return;
        R = Math.Max(1, Math.Min(20, R + lan));
        hienDen = DateTime.Now.AddSeconds(1.5);
    }

    // goi XayTuong / XoaTuong cho moi o nam trong vong tron
    void QuetTuong(int cot, int hang, bool xay) {
        for (int r = hang - R / 2; r <= hang + R / 2; r++)
            for (int c = cot - R + 1; c < cot + R; c++) {
                if ((c - cot) * (c - cot) + 4 * (r - hang) * (r - hang) >= R * R) continue;
                if (xay) XayTuong(c, r); else XoaTuong(c, r);
            }
    }

    void XayTuong(int c, int r) {
        if (c < 0 || c >= W || r < 0 || r >= H || LaTuong(c, r * 2)) return;
        ds.RemoveAll(delegate(Hat a) { return !a.tuong && Math.Abs(a.x - c) < 0.5 && a.y >= r * 2 - 0.5 && a.y < r * 2 + 1.5; });
        for (int n = 0; n < 2; n++) {
            Hat h = new Hat();
            h.x = c; h.y = r * 2 + n; h.tuong = true;
            ds.Add(h);
            o_tuong.Add(Khoa(h.x, h.y));
        }
    }

    void XoaTuong(int c, int r) {
        if (!LaTuong(c, r * 2)) return;
        ds.RemoveAll(delegate(Hat a) {
            if (!a.tuong || (int)a.x != c || (int)(a.y / 2) != r) return false;
            o_tuong.Remove(Khoa(a.x, a.y));
            return true;
        });
    }

    public void TuongTac(int cot, int hang, uint nut, bool cach, bool ctrl) {
        double mx = cot - 0.5, my = (hang - 0.5) * 2;
        bool trai = (nut & 1) != 0, phai = (nut & 2) != 0;

        if (ctrl && (trai || phai)) {
            // noi lien cac o khi re chuot nhanh
            int c0 = dangVe ? truocCot : cot, r0 = dangVe ? truocHang : hang;
            int buoc = Math.Max(1, Math.Max(Math.Abs(cot - c0), Math.Abs(hang - r0)));
            for (int i = 0; i <= buoc; i++) {
                int c = c0 + (cot - c0) * i / buoc, r = r0 + (hang - r0) * i / buoc;
                QuetTuong(c, r, trai);
            }
        } else if (trai && cach) {
            ds.RemoveAll(delegate(Hat a) {
                return !a.tuong && (a.x - mx) * (a.x - mx) + (a.y - my) * (a.y - my) < R * R;
            });
        } else if (cach) {
            if (ds.Count - o_tuong.Count < GIOI_HAN)
                for (int n = 0; n < 1 + R / 3; n++) {
                    Hat h = new Hat();
                    double goc = ngau.NextDouble() * 2 * Math.PI, xa = Math.Sqrt(ngau.NextDouble()) * R;
                    h.x = mx + xa * Math.Cos(goc); h.y = my + xa * Math.Sin(goc);
                    if (h.x >= 0 && h.x <= W - 2 && h.y >= 0 && h.y <= 2 * H - 2 && !LaTuong(h.x, h.y)) ds.Add(h);
                }
        } else if (trai || phai) {
            double keoX = dangKeo ? mx - truocX : 0, keoY = dangKeo ? my - truocY : 0;
            foreach (Hat a in ds) {
                if (a.tuong) continue;
                double dx = a.x - mx, dy = a.y - my, r = Math.Sqrt(dx * dx + dy * dy);
                if (r >= R + 1) continue;
                double manh = 1 - r / (R + 1);
                if (trai) {   // keo: nuoc di theo con tro
                    a.vx += manh * (0.7 * (keoX - a.vx) - 0.08 * dx);
                    a.vy += manh * (0.7 * (keoY - a.vy) - 0.08 * dy) - manh * TRONG_LUC / 10;
                } else {      // day: nuoc van ra xa con tro
                    a.vx += manh * 0.5 * dx / (r + 0.1);
                    a.vy += manh * 0.5 * dy / (r + 0.1);
                }
            }
        }
        dangKeo = trai && !cach && !ctrl;
        dangVe = ctrl && (trai || phai);
        truocX = mx; truocY = my; truocCot = cot; truocHang = hang;
    }

    static int Kep(int v, int max) { return v < 0 ? 0 : (v >= max ? max - 1 : v); }

    void ThemCap(int i, int j) {
        Hat a = ds[i], b = ds[j];
        if (a.tuong && b.tuong) { if (Math.Abs(a.x - b.x) >= 2 || Math.Abs(a.y - b.y) >= 2) return; }
        double dx = a.x - b.x, dy = a.y - b.y, r2 = dx * dx + dy * dy;
        if (r2 >= 4) return;
        double w = 1 - Math.Sqrt(r2) / 2;
        a.d += w * w; b.d += w * w;
        if (a.tuong && b.tuong) return;          // khong co luc giua hai hat tuong
        if (soCap == pi.Length) {
            Array.Resize(ref pi, soCap * 2); Array.Resize(ref pj, soCap * 2); Array.Resize(ref pw, soCap * 2);
        }
        pi[soCap] = i; pj[soCap] = j; pw[soCap] = w; soCap++;
    }

    // moi cap hat chi xet MOT lan, va chi xet cac o lan can
    void TimCap() {
        int n = ds.Count;
        if (ke.Length < n) ke = new int[n * 2];
        for (int o = 0; o < dau.Length; o++) dau[o] = -1;
        soCap = 0;
        for (int i = 0; i < n; i++) {
            Hat a = ds[i];
            a.d = a.tuong ? 10 : 1;              // 1 la phan cua chinh no
            a.fx = 0; a.fy = TRONG_LUC;
            int gx = Kep((int)(a.x / 2), LW), gy = Kep((int)(a.y / 2), LH);
            // chi so voi cac hat da dua vao luoi truoc do
            for (int y = Math.Max(0, gy - 1); y <= Math.Min(LH - 1, gy + 1); y++)
                for (int x = Math.Max(0, gx - 1); x <= Math.Min(LW - 1, gx + 1); x++)
                    for (int j = dau[y * LW + x]; j >= 0; j = ke[j]) ThemCap(i, j);
            ke[i] = dau[gy * LW + gx];
            dau[gy * LW + gx] = i;
        }
    }

    public void Buoc() {
        TimCap();
        for (int k = 0; k < soCap; k++) {
            Hat a = ds[pi[k]], b = ds[pj[k]];
            double w = pw[k], ep = (3 - a.d - b.d) * P;
            double fx = w * ((a.x - b.x) * ep + (a.vx - b.vx) * V);
            double fy = w * ((a.y - b.y) * ep + (a.vy - b.vy) * V);
            a.fx -= fx / a.d; a.fy -= fy / a.d;
            b.fx += fx / b.d; b.fy += fy / b.d;
        }
        foreach (Hat a in ds) {
            if (a.tuong) continue;
            a.vx += a.fx / 10; a.vy += a.fy / 10;
            double v = Math.Sqrt(a.vx * a.vx + a.vy * a.vy);
            if (v > 1.5) { a.vx *= 1.5 / v; a.vy *= 1.5 / v; }  // tranh nuoc no tung
            DiChuyen(a);
        }
        ds.RemoveAll(delegate(Hat a) { return a.x < -W || a.x > 2 * W || a.y > 4 * H; });
    }

    static void Dat(StringBuilder s, int c, int r, char k) {
        if (c >= 0 && c < W && r >= 0 && r < H) s[r * (W + 1) + c] = k;
    }

    public string Ve(int cot, int hang) {
        int[,] o = new int[H, W];
        bool[,] tuong = new bool[H, W];
        foreach (Hat a in ds) {
            int c = (int)Math.Floor(a.x), r = (int)Math.Floor(a.y / 2);
            if (a.tuong) { if (c >= 0 && c < W && r >= 0 && r < H) tuong[r, c] = true; continue; }
            for (int i = 0; i < 4; i++) {
                int x = c + i % 2, y = r + i / 2;
                if (x >= 0 && x < W && y >= 0 && y < H) o[y, x] |= 8 >> i;
            }
        }
        const string net = " '``-.|//,\\|\\_\\/#";
        StringBuilder s = new StringBuilder();
        for (int r = 0; r < H; r++) {
            for (int c = 0; c < W; c++) s.Append(tuong[r, c] ? '#' : net[o[r, c]]);
            if (r < H - 1) s.Append('\n');
        }
        if (DateTime.Now < hienDen) {
            // ve vong tron co chuot (moi dong gom W ky tu + xuong dong)
            for (int g = 0; g < 360; g += 3) {
                double goc = g * Math.PI / 180;
                Dat(s, cot + (int)Math.Round(R * Math.Cos(goc)), hang + (int)Math.Round(R * Math.Sin(goc) / 2), '*');
            }
            string nhan = "R=" + R;
            for (int i = 0; i < nhan.Length; i++) Dat(s, cot - 1 + i, hang, nhan[i]);
        }
        return s.ToString();
    }
}
"@
Add-Type -TypeDefinition $code

$canh = @'
#                                                                   #
#           HELLO WORLD                                             #
#       CHUC MUNG NAM MOI 2027              kitty the cat cute      #
#      NUOC CHAY TRONG TERMINAL                                     #
#                                                                   #
#                                                                   #
#                     kitty the cat cute                            #
#                                                                   #
#    kitty the cat cute           kitty the cat cute                #
#                                                                   #
#                                                                   #
#                         kitty the cat cute                        #
#                                                                   #
#                kitty the cat cute                                 #
#                                                                   #
#                                                                   #
#        kitty the cat cute    kitty the cat cute                   #
#                                                                   #
#                                                                   #
#     kitty the cat cute         kitty the cat cute                 #
#                                                                   #
#                                                                   #
#     kitty the cat cute            kitty the cat cute              #
#                                                                   #
#                                                                   #
#                                                                   #
#                                                                   #
#####################################################################
'@ -split "`r?`n"
if ($env:CANH) { $canh = [IO.File]::ReadAllLines($env:CANH) }

$sim = New-Object Nuoc -ArgumentList (,[string[]]$canh)
try { [Console]::WindowWidth = 71; [Console]::WindowHeight = 33 } catch {}
Clear-Host
# hai nut bam ngay duoi be (dong 29)
[Console]::SetCursorPosition(0, 29)
[Console]::Write((' ' * 23) + '[ HELP ]    [ SETTING ]')

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()

function Tao-CuaSo($ten, $rong, $cao) {
    $f = New-Object Windows.Forms.Form
    $f.Text = $ten
    $f.ClientSize = New-Object Drawing.Size($rong, $cao)
    $f.FormBorderStyle = 'FixedDialog'
    $f.MaximizeBox = $false
    $f.StartPosition = 'CenterScreen'
    $f.TopMost = $true
    $f.Font = New-Object Drawing.Font('Segoe UI', 10)
    return $f
}

function Them($f, $loai, $chu, $x, $y, $rong) {
    $c = New-Object "Windows.Forms.$loai"
    if ($chu) { $c.Text = $chu }
    $c.Location = New-Object Drawing.Point($x, $y)
    $c.Width = $rong
    $f.Controls.Add($c)
    return $c
}

function Mo-Help {
    if ($script:help -and -not $script:help.IsDisposed) { $script:help.Activate(); return }
    $script:help = Tao-CuaSo 'Huong dan' 420 260
    $nhan = Them $script:help 'Label' (@(
        'Chuot trai: keo nuoc',
        'Chuot phai: day nuoc',
        'Phim cach: them nuoc',
        'Chuot trai + Cach: xoa nuoc',
        'Ctrl + chuot trai: tao tuong',
        'Ctrl + chuot phai: xoa tuong',
        'Lan con lan: doi do rong',
        'Ctrl + C (o cua so den): thoat'
    ) -join "`r`n") 20 20 380
    $nhan.Height = 220
    $script:help.Show()
}

# ten bien trong C#, nhan, nho nhat, lon nhat, buoc, so le, mac dinh
$muc = @(
    @('TRONG_LUC', 'Trong luc', -3, 5, 0.1, 1, 1),
    @('P', 'Ap suat', 0, 12, 0.5, 1, 4),
    @('V', 'Do nhot', 0, 20, 0.5, 1, 8),
    @('R', 'Do rong co', 1, 20, 1, 0, 8),
    @('GIOI_HAN', 'Gioi han nuoc', 0, 8000, 500, 0, 4000)
)

function Mo-Setting {
    if ($script:caiDat -and -not $script:caiDat.IsDisposed) { $script:caiDat.Activate(); return }
    $script:caiDat = Tao-CuaSo 'Cai dat chat long' 340 260
    $script:o = @{}
    $y = 20
    foreach ($m in $muc) {
        $null = Them $script:caiDat 'Label' $m[1] 20 ($y + 3) 150
        $n = Them $script:caiDat 'NumericUpDown' $null 190 $y 120
        $n.Minimum = $m[2]; $n.Maximum = $m[3]; $n.Increment = $m[4]; $n.DecimalPlaces = $m[5]
        $n.Value = [Math]::Max($m[2], [Math]::Min($m[3], $sim.($m[0])))
        $n.Tag = $m[0]
        $n.add_ValueChanged({ $sim.($this.Tag) = [double]$this.Value })
        # dang go so cung ap dung ngay, khong can Enter
        $n.add_TextChanged({
            $so = 0.0
            if ([double]::TryParse($this.Text, [ref]$so) -and $so -ge [double]$this.Minimum -and $so -le [double]$this.Maximum) {
                $sim.($this.Tag) = $so
            }
        })
        $script:o[$m[0]] = $n
        $y += 36
    }
    $nut = Them $script:caiDat 'Button' 'Mac dinh' 190 ($y + 8) 120
    $nut.Height = 32
    $nut.add_Click({ foreach ($m in $muc) { $script:o[$m[0]].Value = $m[6] } })
    $script:caiDat.Show()
}

$truocNut = 0
[Chuot]::Bat()
$dongHo = [Diagnostics.Stopwatch]::StartNew()
try {
    while ($true) {
        $dongHo.Restart()
        [Chuot]::Doc()
        $sim.DoiCo([Chuot]::LayLan())
        $nut = [Chuot]::Nut
        if ([Chuot]::Y -ge 28) {           # dang o vung nut bam
            if (($nut -band 1) -and -not ($truocNut -band 1) -and [Chuot]::Y -eq 29) {
                $x = [Chuot]::X
                if ($x -ge 23 -and $x -le 30) { Mo-Help; [Chuot]::Nut = 0 }
                if ($x -ge 35 -and $x -le 45) { Mo-Setting; [Chuot]::Nut = 0 }
            }
            $truocNut = [Chuot]::Nut
            $nut = 0
        } else { $truocNut = $nut }
        # phim bam trong cua so Help/Setting thi khong anh huong den be
        $trongCuaSo = [Windows.Forms.Form]::ActiveForm -ne $null
        $cach = -not $trongCuaSo -and [Chuot]::Giu(0x20)
        $ctrl = -not $trongCuaSo -and [Chuot]::Giu(0x11)
        $sim.TuongTac([Chuot]::X, [Chuot]::Y, $nut, $cach, $ctrl)
        [Console]::SetCursorPosition(0, 0)
        [Console]::Write($sim.Ve([Chuot]::X, [Chuot]::Y))
        $sim.Buoc()
        [Windows.Forms.Application]::DoEvents()   # de cua so ngoai hoat dong
        # lan con lan thi o "Do rong co" cap nhat theo
        if ($caiDat -and -not $caiDat.IsDisposed -and -not $caiDat.ContainsFocus -and $o['R'].Value -ne $sim.R) { $o['R'].Value = $sim.R }
        $cho = 25 - [int]$dongHo.ElapsedMilliseconds
        if ($cho -gt 0) { Start-Sleep -Milliseconds $cho }
    }
} finally {
    [Chuot]::Tat()
}
