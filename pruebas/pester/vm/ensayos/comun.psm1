# Lo que comparten los ensayos de servicios y tareas (T-016). Exige el control: fuera de la VM termina el proceso.
# A propósito no activa ningún privilegio: mide lo que puede un administrador común, sin tomar posesión de nada.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\..\laboratorio\vm\control.psm1" -Force
Assert-Laboratorio
Add-Type -TypeDefinition @"
using System; using System.Collections.Generic; using System.ComponentModel; using System.Runtime.InteropServices;
public static class Scm {
  const string A = "advapi32.dll";
  [DllImport(A, CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr OpenSCManagerW(string m, string d, uint a);
  [DllImport(A, CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr OpenServiceW(IntPtr m, string n, uint a);
  [DllImport(A)] static extern bool CloseServiceHandle(IntPtr h);
  [DllImport(A, CharSet = CharSet.Unicode, SetLastError = true)] static extern bool ChangeServiceConfigW(IntPtr h, uint t, uint s, uint e, string b, string g, IntPtr tag, string d, string u, string p, string n);
  [DllImport(A, SetLastError = true)] static extern bool ChangeServiceConfig2W(IntPtr h, uint level, ref int v);
  [DllImport(A, SetLastError = true)] static extern bool QueryServiceConfigW(IntPtr h, IntPtr b, uint n, out uint need);
  [DllImport(A, SetLastError = true)] static extern bool QueryServiceConfig2W(IntPtr h, uint level, IntPtr b, uint n, out uint need);
  [DllImport(A, SetLastError = true)] static extern bool StartServiceW(IntPtr h, uint n, IntPtr a);
  [DllImport(A, SetLastError = true)] static extern bool QueryServiceStatus(IntPtr h, [Out] uint[] s);
  static int Con(string n, uint acceso, Func<IntPtr, bool> f) {
    IntPtr m = OpenSCManagerW(null, null, 1); if (m == IntPtr.Zero) return Marshal.GetLastWin32Error();
    try { IntPtr h = OpenServiceW(m, n, acceso); if (h == IntPtr.Zero) return Marshal.GetLastWin32Error();
      try { return f(h) ? 0 : Marshal.GetLastWin32Error(); } finally { CloseServiceHandle(h); } } finally { CloseServiceHandle(m); }
  }
  // 0 si se puede abrir para cambiar la configuracion
  public static int Acceso(string n) { return Con(n, 2, h => true); }
  public static int Inicio(string n, uint s) { return Con(n, 2, h => ChangeServiceConfigW(h, 0xffffffff, s, 0xffffffff, null, null, IntPtr.Zero, null, null, null, null)); }
  public static int Retraso(string n, bool si) { int v = si ? 1 : 0; return Con(n, 2, h => ChangeServiceConfig2W(h, 3, ref v)); }
  public static int Arrancar(string n) { return Con(n, 0x10, h => StartServiceW(h, 0, IntPtr.Zero)); }
  // tipo, inicio, retraso (-1 si no se puede leer), proteccion. Lo que cree el administrador de servicios, no el registro
  public static int[] Ver(string n) {
    int[] r = { -1, -1, -1, -1, 0 }; uint k; IntPtr b = Marshal.AllocHGlobal(8192);
    try {
      r[4] = Con(n, 1, h => { if (!QueryServiceConfigW(h, b, 8192, out k)) return false; r[0] = Marshal.ReadInt32(b); r[1] = Marshal.ReadInt32(b, 4);
        if (QueryServiceConfig2W(h, 3, b, 8192, out k)) r[2] = Marshal.ReadInt32(b); if (QueryServiceConfig2W(h, 12, b, 8192, out k)) r[3] = Marshal.ReadInt32(b); return true; });
    } finally { Marshal.FreeHGlobal(b); }
    return r;
  }
  public static int Estado(string n) { uint[] s = new uint[7]; int e = Con(n, 4, h => QueryServiceStatus(h, s)); return e != 0 ? -e : (int)s[1]; }
}
"@
$casos = New-Object Collections.ArrayList; $datos = [ordered]@{}
# Lo que tiene que pasar para que la propuesta se sostenga, y los hechos que se quieren saber
function Add-Caso([string]$Nombre, $Esperado, $Obtenido) { $bien = "$Esperado" -ceq "$Obtenido"; [void]$casos.Add([ordered]@{ caso = $Nombre; bien = $bien; esperado = "$Esperado"; obtenido = "$Obtenido" }); "$(if ($bien) { 'bien' } else { 'MAL ' }) $Nombre $(if (-not $bien) { ": esperado [$Esperado], obtenido [$Obtenido]" })" }
function Add-Dato([string]$Nombre, $Valor) { $datos[$Nombre] = $Valor; "dato $($Nombre): $(if ($Valor -is [string] -or $Valor -is [int]) { $Valor } else { ConvertTo-Json -InputObject $Valor -Compress -Depth 5 })" }
function Save-Ensayo([int]$Esperados) {
    $bien = @($casos | Where-Object { $_.bien }).Count; $como = $(if ($bien -eq $casos.Count -and $casos.Count -eq $Esperados) { 'OK' } else { 'FALLA' })
    [IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", (ConvertTo-Json -InputObject ([ordered]@{ resultado = $como; casos = $casos; datos = $datos }) -Depth 8))
    "RESULTADO: $como, $bien/$($casos.Count) de $Esperados"
    if ($como -ceq 'OK') { exit 0 } else { exit 1 }
}
# Todo lo que hay debajo de una clave de HKLM: valores con tipo y datos, y permisos. Un renglón por cosa
function Get-FotoClave([string]$Ruta) {
    $k = $null; try { $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($Ruta) } catch { return "$Ruta ilegible" }
    if (-not $k) { return "$Ruta no existe" }
    try {
        "$Ruta"; try { "$Ruta permisos $($k.GetAccessControl('Owner,Access').Sddl)" } catch { "$Ruta permisos ilegibles" }
        foreach ($v in @($k.GetValueNames() | Sort-Object)) { $d = $k.GetValue($v, $null, 'DoNotExpandEnvironmentNames'); if ($d -is [byte[]]) { $d = [BitConverter]::ToString($d) }; "$Ruta | $v = $($k.GetValueKind($v)) $(@($d) -join ',')" }
        foreach ($s in @($k.GetSubKeyNames() | Sort-Object)) { Get-FotoClave "$Ruta\$s" }
    }
    finally { $k.Dispose() }
}
# Los renglones que cambiaron: "- antes" y "+ después"
function Get-Cambios($Antes, $Despues) {
    $a = New-Object 'Collections.Generic.HashSet[string]' (, [string[]]@($Antes)); $d = New-Object 'Collections.Generic.HashSet[string]' (, [string[]]@($Despues))
    foreach ($x in $Antes) { if (-not $d.Contains($x)) { "- $x" } }; foreach ($x in $Despues) { if (-not $a.Contains($x)) { "+ $x" } }
}
# ¿Un administrador puede abrir la clave para escribir valores? Solo la abre
function Test-ClaveEscribible([string]$Ruta) { try { $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($Ruta, 'Default', 'SetValue'); if (-not $k) { return 'no existe' }; $k.Dispose(); 'si' } catch { 'no' } }
Export-ModuleMember -Function *
