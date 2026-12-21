# Abre el programa en una consola de verdad, oculta, le escribe teclas y lee lo que queda en su pantalla.
# Es otro proceso porque tiene que soltar su consola para usar la del programa. Lo llama Invoke-Teclas.
#   -Salida     carpeta con pasos.txt y programa.txt; ahí deja una foto por paso 'foto' y fin.txt
# Pasos, uno por renglón: tecla NOMBRE [VECES] | letra X [VECES] | espera TEXTO | foto NOMBRE | ventana ANCHO ALTO
param([string]$Salida)
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System; using System.ComponentModel; using System.Runtime.InteropServices; using System.Text;
public static class Teclado {
    [StructLayout(LayoutKind.Sequential)] struct XY { public short X, Y; }
    [StructLayout(LayoutKind.Sequential)] struct Rect { public short L, T, R, B; }
    [StructLayout(LayoutKind.Sequential)] struct Info { public XY Buffer, Cursor; public ushort Attr; public Rect Win; public XY Max; }
    [StructLayout(LayoutKind.Sequential)] struct CharInfo { public ushort C, A; }
    [StructLayout(LayoutKind.Sequential)] struct CursorInfo { public uint Size; public int Visible; }
    [StructLayout(LayoutKind.Explicit, Size = 20)] struct Rec {
        [FieldOffset(0)] public ushort Type; [FieldOffset(4)] public int Down; [FieldOffset(8)] public ushort Rep;
        [FieldOffset(10)] public ushort Vk; [FieldOffset(12)] public ushort Scan; [FieldOffset(14)] public ushort Ch; [FieldOffset(16)] public uint State; }
    [DllImport("kernel32", SetLastError = true)] static extern bool FreeConsole();
    [DllImport("kernel32", SetLastError = true)] static extern bool AttachConsole(int pid);
    [DllImport("kernel32", SetLastError = true, CharSet = CharSet.Unicode)] static extern IntPtr CreateFileW(string n, uint a, uint s, IntPtr p, uint d, uint f, IntPtr t);
    [DllImport("kernel32", SetLastError = true)] static extern bool WriteConsoleInputW(IntPtr h, Rec[] r, int n, out int w);
    [DllImport("kernel32", SetLastError = true)] static extern bool ReadConsoleOutputW(IntPtr h, [Out] CharInfo[] b, XY s, XY o, ref Rect r);
    [DllImport("kernel32", SetLastError = true)] static extern bool GetConsoleScreenBufferInfo(IntPtr h, out Info i);
    [DllImport("kernel32", SetLastError = true)] static extern bool SetConsoleWindowInfo(IntPtr h, bool abs, ref Rect r);
    [DllImport("kernel32", SetLastError = true)] static extern bool SetConsoleScreenBufferSize(IntPtr h, XY s);
    [DllImport("kernel32", SetLastError = true)] static extern bool GetConsoleCursorInfo(IntPtr h, out CursorInfo i);
    [DllImport("kernel32", SetLastError = true)] static extern XY GetLargestConsoleWindowSize(IntPtr h);
    static IntPtr entra, sale;
    static void Ver(bool ok) { if (!ok) throw new Win32Exception(Marshal.GetLastWin32Error()); }
    public static bool Conectar(int pid) {
        FreeConsole(); if (!AttachConsole(pid)) return false;
        entra = CreateFileW("CONIN$", 0xC0000000, 3, IntPtr.Zero, 3, 0, IntPtr.Zero); sale = CreateFileW("CONOUT$", 0xC0000000, 3, IntPtr.Zero, 3, 0, IntPtr.Zero);
        Ver(entra != new IntPtr(-1) && sale != new IntPtr(-1)); return true;
    }
    public static void Apretar(ushort vk, char c, uint estado) {
        Rec a = new Rec(); a.Type = 1; a.Down = 1; a.Rep = 1; a.Vk = vk; a.Ch = c; a.State = estado; Rec b = a; b.Down = 0; int n;
        Ver(WriteConsoleInputW(entra, new Rec[] { a, b }, 2, out n));
    }
    // Lo que se ve, un renglón por línea. La fila invertida lleva un asterisco adelante
    public static string Pantalla() {
        Info i; Ver(GetConsoleScreenBufferInfo(sale, out i)); int w = i.Win.R - i.Win.L + 1, h = i.Win.B - i.Win.T + 1;
        CharInfo[] b = new CharInfo[w * h]; XY s = new XY(), o = new XY(); s.X = (short)w; s.Y = (short)h; Rect r = i.Win;
        Ver(ReadConsoleOutputW(sale, b, s, o, ref r)); StringBuilder t = new StringBuilder();
        for (int y = 0; y < h; y++) {
            StringBuilder l = new StringBuilder(); for (int x = 0; x < w; x++) l.Append((char)b[y * w + x].C);
            t.Append((b[y * w].A & 0xFF) == ((i.Attr & 15) << 4 | (i.Attr >> 4 & 15)) ? '*' : ' ').Append(l.ToString().TrimEnd()).Append('\n');
        }
        return t.ToString();
    }
    public static string Estado() { Info i; CursorInfo c; Ver(GetConsoleScreenBufferInfo(sale, out i)); Ver(GetConsoleCursorInfo(sale, out c)); return "cursor " + (c.Visible != 0) + " color " + (i.Attr & 0xFF).ToString("x2"); }
    // Hasta lo que entre en el monitor con su letra
    public static void Ventana(int w, int h) {
        XY tope = GetLargestConsoleWindowSize(sale); w = Math.Min(w, (int)tope.X); h = Math.Min(h, (int)tope.Y);
        Info i; Ver(GetConsoleScreenBufferInfo(sale, out i)); Rect m = new Rect();
        // Primero la ventana a lo mínimo: no puede ser más grande que el búfer
        m.T = i.Win.T; m.B = i.Win.T; Ver(SetConsoleWindowInfo(sale, true, ref m));
        XY b = new XY(); b.X = (short)w; b.Y = (short)Math.Max((int)i.Buffer.Y, h); Ver(SetConsoleScreenBufferSize(sale, b));
        m.T = (short)Math.Max(0, Math.Min((int)i.Win.T, b.Y - h)); m.B = (short)(m.T + h - 1); m.R = (short)(w - 1); Ver(SetConsoleWindowInfo(sale, true, ref m));
    }
}
'@
$utf8 = New-Object Text.UTF8Encoding $false
$vk = @{ Arriba = 0x26; Abajo = 0x28; Derecha = 0x27; Izquierda = 0x25; RePag = 0x21; AvPag = 0x22; Inicio = 0x24; Fin = 0x23; Espacio = 0x20; Enter = 0x0D; Esc = 0x1B; CtrlC = 0x43 }
$car = @{ Espacio = ' '; Enter = "`r"; Esc = [string][char]27; CtrlC = [string][char]3 }
$i = New-Object Diagnostics.ProcessStartInfo
$i.FileName = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName; $i.UseShellExecute = $true; $i.WindowStyle = 'Hidden'
# Deja la consola abierta al terminar, para ver cómo quedó
$orden = "$([IO.File]::ReadAllText("$Salida\programa.txt", $utf8)); Write-Host ('FIN-DEL-PROGRAMA ' + `$LASTEXITCODE + ' ctrlc ' + [Console]::TreatControlCAsInput); [void][Console]::ReadKey(`$true)"
$i.Arguments = '-NoProfile -ExecutionPolicy Bypass -EncodedCommand ' + [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($orden))
$p = [Diagnostics.Process]::Start($i); $fin = 'ERROR'
try {
    $w = [Diagnostics.Stopwatch]::StartNew(); while (-not [Teclado]::Conectar($p.Id)) { if ($p.HasExited -or $w.Elapsed.TotalSeconds -gt 30) { throw 'no se pudo usar su consola' }; Start-Sleep -Milliseconds 100 }
    # Cuánto se espera un texto; 'limite N' lo cambia para los pasos que siguen
$script:Limite = 90
function Wait-Texto([string]$Texto) {
        $w = [Diagnostics.Stopwatch]::StartNew()
        while ($true) {
            $t = ''; try { $t = [Teclado]::Pantalla() } catch { $null = $_ }
            if ($t.Contains($Texto)) { return }
            if ($p.HasExited -or $w.Elapsed.TotalSeconds -gt $script:Limite -or ($Texto -cne 'FIN-DEL-PROGRAMA' -and $t.Contains('FIN-DEL-PROGRAMA'))) { throw "no apareció '$Texto'. En pantalla:`n$t" }
            Start-Sleep -Milliseconds 50
        }
    }
    foreach ($l in [IO.File]::ReadAllLines("$Salida\pasos.txt", $utf8)) {
        $que, $resto = $l.Split([char[]]' ', 2); $x = "$resto".Split(' ')
        switch ($que) {
            'espera' { Wait-Texto $resto }
        'limite' { $script:Limite = [int]$resto }
            'foto' { Start-Sleep -Milliseconds 400; [IO.File]::WriteAllText("$Salida\foto-$resto.txt", [Teclado]::Pantalla(), $utf8) }
            'ventana' { [Teclado]::Ventana([int]$x[0], [int]$x[1]); Start-Sleep -Milliseconds 400 }
            default {
                $n = 1; if ($x.Count -gt 1) { $n = [int]$x[1] }
                for ($k = 0; $k -lt $n; $k++) {
                    if ($que -ceq 'letra') { [Teclado]::Apretar([uint16][char]$x[0].ToUpperInvariant(), [char]$x[0], 0) }
                    else { $c = [char]0; if ($car[$x[0]]) { $c = [char]$car[$x[0]] }; $e = 0; if ($x[0] -ceq 'CtrlC') { $e = 8 }; [Teclado]::Apretar($vk[$x[0]], $c, $e) }
                }
            }
        }
    }
    Wait-Texto 'FIN-DEL-PROGRAMA'
    $t = [Teclado]::Pantalla(); $fin = "$([regex]::Match($t, 'FIN-DEL-PROGRAMA .*').Value) $([Teclado]::Estado())"; [IO.File]::WriteAllText("$Salida\foto-fin.txt", $t, $utf8)
    [Teclado]::Apretar(0x0D, "`r", 0); [void]$p.WaitForExit(10000)
}
catch { $fin = "ERROR en '$l': $_" }
finally { if (-not $p.HasExited) { $p.Kill() }; [IO.File]::WriteAllText("$Salida\fin.txt", $fin, $utf8) }
