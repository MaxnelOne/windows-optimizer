// SPDX-License-Identifier: GPL-3.0-or-later
// Aplicaciones, características opcionales, capacidades y comandos (ADR 0021), detrás de una interfaz: los de Windows y los
// de memoria. C# 5.
//
// Windows los maneja con PowerShell (Appx y DISM): se los pide a un proceso hijo de Windows PowerShell 5.1 de 64 bits, con el
// código por la entrada estándar y los datos en variables de entorno, nunca pegados al código. Los métodos que escriben
// devuelven el código de error de Windows (0 = bien).
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Text;

namespace OptimizerRebuild
{
    // Estado: 1 existe, 0 no existe, -1 no se pudo leer (Codigo dice por qué)
    public class Paquete { public int Estado, Codigo; public bool Instalado, Aprovisionado; public string NombreCompleto = ""; }
    // Solo en la simulación: la tiene otra cuenta, o sus archivos siguen en el equipo sin ninguna cuenta (ADR 0024)
    public class PaqueteSimulado : Paquete { public bool OtrasCuentas, Preparado; }
    // Como: habilitada, deshabilitada, deshabilitada_sin_carga, instalada o no_presente, con _pendiente si espera un reinicio
    public class Opcional { public int Estado, Codigo; public string Como = ""; }
    // Codigo: el de salida del proceso. Agotado: se cortó por tiempo
    public class Salida { public int Codigo; public string Texto = ""; public bool Agotado; }

    public interface IPaquetes
    {
        // Sid: el de la cuenta para desinstalar; null, cualquier cuenta (para desaprovisionar)
        Paquete App(string nombre, string sid);
        int QuitarApp(string nombre, string sid);
        int RegistrarApp(string nombre, string sid);
        int Desaprovisionar(string nombre);
        Opcional Caracteristica(string nombre);
        int PonerCaracteristica(string nombre, bool habilitar);
        Opcional Capacidad(string nombre);
        int QuitarCapacidad(string nombre);
        // Clave: el id del átomo (la simulación lleva un valor por átomo). Papel: consulta, captura, aplicar o revertir. Valor: el
        // inicial, para revertir; si no, null
        Salida Comando(string clave, string interprete, string codigo, string papel, string valor);
        // Lo leído antes deja de valer: la próxima lectura vuelve a preguntarle a Windows
        void Olvidar();
        // Directo: cada lectura pregunta solo por ese paquete, sin guardar nada (para releer al aplicar y al revertir)
        void Directo(bool si);
    }

    // ------------------------------------------------------------------ proceso hijo
    public static class Hijo
    {
        public const int Segundos = 120; // ADR 0021
        // El hijo lee todo lo que le llega y lo ejecuta entero: con "-Command -" correría renglón por renglón
        const string Arranque = "$u = New-Object Text.UTF8Encoding $false; [Console]::OutputEncoding = $u; " +
            "$c = (New-Object IO.StreamReader ([Console]::OpenStandardInput()), $u).ReadToEnd(); try { . ([scriptblock]::Create($c)) } catch { [Console]::Error.WriteLine($_); exit 1 }; exit [int]$LASTEXITCODE";

        // El de 64 bits aunque este proceso sea de 32
        static string PowerShell()
        {
            string d = Environment.Is64BitOperatingSystem && !Environment.Is64BitProcess ? "Sysnative" : "System32";
            return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), d, @"WindowsPowerShell\v1.0\powershell.exe");
        }
        public static Salida Correr(string codigo, IDictionary<string, string> entorno, int segundos)
        {
            ProcessStartInfo i = new ProcessStartInfo(PowerShell(), "-NoProfile -NonInteractive -ExecutionPolicy Bypass -Command \"" + Arranque.Replace("\"", "\\\"") + "\"");
            i.UseShellExecute = false; i.CreateNoWindow = true; i.RedirectStandardInput = true; i.RedirectStandardOutput = true; i.RedirectStandardError = true;
            i.StandardOutputEncoding = Encoding.UTF8; i.StandardErrorEncoding = Encoding.UTF8;
            foreach (string k in new List<string>(EntornoPropio())) i.EnvironmentVariables.Remove(k);
            if (entorno != null) foreach (KeyValuePair<string, string> x in entorno) i.EnvironmentVariables[x.Key] = x.Value;
            StringBuilder o = new StringBuilder(); Salida s = new Salida();
            using (Process p = new Process())
            {
                p.StartInfo = i;
                p.OutputDataReceived += delegate(object a, DataReceivedEventArgs e) { if (e.Data != null) lock (o) o.Append(e.Data).Append('\n'); };
                p.ErrorDataReceived += delegate(object a, DataReceivedEventArgs e) { };
                p.Start(); p.BeginOutputReadLine(); p.BeginErrorReadLine();
                byte[] b = new UTF8Encoding(false).GetBytes(codigo);
                p.StandardInput.BaseStream.Write(b, 0, b.Length); p.StandardInput.Close();
                if (!p.WaitForExit(segundos * 1000))
                {
                    s.Agotado = true; try { p.Kill(); } catch (InvalidOperationException) { }
                    p.WaitForExit(); return s;
                }
                p.WaitForExit(); s.Codigo = p.ExitCode;
            }
            lock (o) s.Texto = o.ToString();
            return s;
        }
        // Lo que este programa le pasa a un hijo no lo hereda otro: solo se pasa lo que se nombra
        static IEnumerable<string> EntornoPropio() { yield return "OPTIMIZER_VALOR_INICIAL"; yield return "OPTIMIZER_NOMBRE"; yield return "OPTIMIZER_SID"; }
    }

    // ------------------------------------------------------------------ Windows
    public partial class EquipoWindows : IPaquetes
    {
        // Un error de Windows con su código; 1 si no trae uno de Windows
        const string Fallo = "catch { $h = $_.Exception.HResult; if (($h -shr 16 -band 0xffff) -eq 0x8007) { exit ($h -band 0xffff) }; exit 1 }";
        static Salida Pedir(string codigo, string nombre, string sid)
        {
            Dictionary<string, string> e = new Dictionary<string, string>();
            e["OPTIMIZER_NOMBRE"] = nombre; if (sid != null) e["OPTIMIZER_SID"] = sid;
            return Hijo.Correr("$ErrorActionPreference = 'Stop'; $n = $env:OPTIMIZER_NOMBRE; $u = $env:OPTIMIZER_SID; try { " + codigo + " } " + Fallo, e, Hijo.Segundos);
        }
        static int Escribir(string codigo, string nombre, string sid)
        {
            Salida s = Pedir(codigo, nombre, sid); return s.Agotado ? 1460 : s.Codigo; // ERROR_TIMEOUT
        }
        static string[] Renglones(Salida s) { return s.Texto.Split(new[] { '\n' }, StringSplitOptions.RemoveEmptyEntries); }

        // Cada lista se le pide a Windows una sola vez, entera, y vale hasta la próxima escritura o hasta Olvidar: un proceso hijo
        // por paquete tardaba minutos en abrir la lista. Una que no se pudo leer también se guarda, con su error: sin administrador
        // cada pedido tardaría lo mismo en fallar
        class Lista { public int Codigo; public Dictionary<string, string> Datos = new Dictionary<string, string>(StringComparer.Ordinal); }
        readonly Dictionary<string, Lista> listas = new Dictionary<string, Lista>(StringComparer.Ordinal);
        public void Olvidar() { listas.Clear(); }
        bool directo;
        public void Directo(bool si) { directo = si; }
        // Renglones "nombre|dato". Un nombre repetido se queda con el primero. Directo y con una forma de pedir uno solo (uno, con
        // el nombre en $n), pregunta por ese y no guarda nada; si esa forma falla, pide la lista entera, también sin guardarla
        Lista Traer(string clave, string codigo, string sid, string uno, string nombre)
        {
            Lista l;
            if (directo)
            {
                if (uno != null) { l = Leer(Pedir(uno, nombre, sid)); if (l.Codigo == 0) return l; }
                return Leer(Pedir(codigo, "", sid));
            }
            if (listas.TryGetValue(clave, out l)) return l;
            l = Leer(Pedir(codigo, "", sid)); listas[clave] = l; return l;
        }
        static Lista Leer(Salida s)
        {
            Lista l = new Lista();
            if (s.Agotado || s.Codigo != 0) { l.Codigo = s.Agotado ? 1460 : s.Codigo; if (l.Codigo == 0) l.Codigo = 1; return l; }
            foreach (string r in Renglones(s))
            {
                int i = r.IndexOf('|'); if (i <= 0) continue;
                string n = r.Substring(0, i); if (!l.Datos.ContainsKey(n)) l.Datos[n] = r.Substring(i + 1).Trim();
            }
            return l;
        }
        static int Escrito(int e, Dictionary<string, Lista> listas) { listas.Clear(); return e; }

        // Por nombre exacto, nunca con comodines: se compara como clave ordinal
        public Paquete App(string nombre, string sid)
        {
            Paquete r = new Paquete();
            if (sid != null && sid.Length == 0) { r.Estado = -1; r.Codigo = 87; return r; }
            string quien = sid == null ? "-AllUsers" : "-User $u";
            Lista i = Traer("instaladas " + (sid ?? "*"), "Get-AppxPackage " + quien + " | ForEach-Object { $_.Name + '|' }", sid,
                "Get-AppxPackage " + quien + " -Name $n | ForEach-Object { $_.Name + '|' }", nombre);
            if (i.Codigo != 0) { r.Estado = -1; r.Codigo = i.Codigo; return r; }
            // Las aprovisionadas no se pueden pedir de a una: siempre la lista
            Lista p = Traer("aprovisionadas", "Get-AppxProvisionedPackage -Online | ForEach-Object { $_.DisplayName + '|' + $_.PackageName }", null, null, nombre);
            if (p.Codigo != 0) { r.Estado = -1; r.Codigo = p.Codigo; return r; }
            string completo; r.Instalado = i.Datos.ContainsKey(nombre); r.Aprovisionado = p.Datos.TryGetValue(nombre, out completo);
            if (r.Aprovisionado) r.NombreCompleto = completo;
            r.Estado = r.Instalado || r.Aprovisionado ? 1 : 0;
            return r;
        }
        // Sin la cuenta no se toca nada: el programa no ofrece estas opciones si no sabe quién lo abrió
        public int QuitarApp(string nombre, string sid)
        {
            if (string.IsNullOrEmpty(sid)) return 87; // ERROR_INVALID_PARAMETER
            return Escrito(Escribir("Get-AppxPackage -User $u | Where-Object { $_.Name -ceq $n } | ForEach-Object { Remove-AppxPackage -Package $_.PackageFullName -User $u }", nombre, sid), listas);
        }
        // Desde la cuenta de la persona (ADR 0021): el programa no lo ofrece si se elevó con otra
        public int RegistrarApp(string nombre, string sid)
        {
            if (string.IsNullOrEmpty(sid)) return 87;
            // InstallLocation de una aprovisionada puede ser la carpeta o el propio AppxManifest.xml, y traer %SYSTEMDRIVE% sin expandir
            return Escrito(Escribir("$p = @(Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -ceq $n }); if (-not $p.Count) { exit 2 }; " +
                "$m = [Environment]::ExpandEnvironmentVariables([string]$p[0].InstallLocation); if ($m -notmatch '\\.xml$') { $m = Join-Path $m 'AppxManifest.xml' }; " +
                "if (-not (Test-Path -LiteralPath $m)) { exit 2 }; Add-AppxPackage -Register -DisableDevelopmentMode -Path $m", nombre, sid), listas);
        }
        public int Desaprovisionar(string nombre)
        {
            return Escrito(Escribir("Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -ceq $n } | ForEach-Object { [void](Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName) }", nombre, null), listas);
        }

        Opcional Leer(string clave, string codigo, string uno, string nombre, Dictionary<string, string> estados)
        {
            Opcional r = new Opcional(); Lista l = Traer(clave, codigo, null, uno, nombre);
            if (l.Codigo != 0) { r.Estado = -1; r.Codigo = l.Codigo; return r; }
            string x; if (!l.Datos.TryGetValue(nombre, out x)) return r;
            string c; if (!estados.TryGetValue(x, out c)) { r.Estado = -1; r.Codigo = 13; return r; } // ERROR_INVALID_DATA
            r.Estado = 1; r.Como = c; return r;
        }
        static readonly Dictionary<string, string> EstadosOpcional = new Dictionary<string, string>(StringComparer.Ordinal) {
            { "Enabled", "habilitada" }, { "EnablePending", "habilitada_pendiente" }, { "Disabled", "deshabilitada" },
            { "DisablePending", "deshabilitada_pendiente" }, { "DisabledWithPayloadRemoved", "deshabilitada_sin_carga" } };
        static readonly Dictionary<string, string> EstadosCapacidad = new Dictionary<string, string>(StringComparer.Ordinal) {
            { "Installed", "instalada" }, { "InstallPending", "instalada_pendiente" }, { "NotPresent", "no_presente" }, { "UninstallPending", "no_presente_pendiente" } };

        // Sin el nombre exacto no hay nada: DISM no devuelve otra
        public Opcional Caracteristica(string nombre)
        {
            return Leer("caracteristicas", "Get-WindowsOptionalFeature -Online | ForEach-Object { $_.FeatureName + '|' + [string]$_.State }",
                "Get-WindowsOptionalFeature -Online -FeatureName $n | ForEach-Object { $_.FeatureName + '|' + [string]$_.State }", nombre, EstadosOpcional);
        }
        // Sin -All (no se encienden otras), sin -Remove (los archivos quedan) y sin bajar nada (-LimitAccess)
        public int PonerCaracteristica(string nombre, bool habilitar)
        {
            return Escrito(Escribir(habilitar ? "[void](Enable-WindowsOptionalFeature -Online -FeatureName $n -NoRestart -LimitAccess)" : "[void](Disable-WindowsOptionalFeature -Online -FeatureName $n -NoRestart)", nombre, null), listas);
        }
        public Opcional Capacidad(string nombre)
        {
            return Leer("capacidades", "Get-WindowsCapability -Online | ForEach-Object { $_.Name + '|' + [string]$_.State }",
                "Get-WindowsCapability -Online -Name $n | ForEach-Object { $_.Name + '|' + [string]$_.State }", nombre, EstadosCapacidad);
        }
        public int QuitarCapacidad(string nombre) { return Escrito(Escribir("[void](Remove-WindowsCapability -Online -Name $n)", nombre, null), listas); }

        public Salida Comando(string clave, string interprete, string codigo, string papel, string valor)
        {
            Dictionary<string, string> e = new Dictionary<string, string>(); if (valor != null) e["OPTIMIZER_VALOR_INICIAL"] = valor;
            if (papel == "aplicar" || papel == "revertir") listas.Clear();
            return Hijo.Correr(codigo, e, Hijo.Segundos);
        }
    }

    // ------------------------------------------------------------------ en memoria
    // Lo que dicen los vectores del contrato. Un comando se guarda por intérprete: actual es lo que da la captura y deja, lo
    // que deja el comando; la consulta dice aplicado si son iguales
    public partial class EquipoSimulado : IPaquetes
    {
        class Comandado { public string Actual = "", Deja = ""; }
        readonly SortedDictionary<string, PaqueteSimulado> apps = new SortedDictionary<string, PaqueteSimulado>(StringComparer.Ordinal);
        readonly SortedDictionary<string, string> opcionales = new SortedDictionary<string, string>(StringComparer.Ordinal);
        readonly SortedDictionary<string, string> capacidades = new SortedDictionary<string, string>(StringComparer.Ordinal);
        readonly SortedDictionary<string, Comandado> comandos = new SortedDictionary<string, Comandado>(StringComparer.Ordinal);

        public void SembrarApp(string nombre, bool instalado, bool aprovisionado) { SembrarApp(nombre, instalado, aprovisionado, false, false); }
        public void SembrarApp(string nombre, bool instalado, bool aprovisionado, bool otrasCuentas, bool preparado)
        {
            PaqueteSimulado p = new PaqueteSimulado(); p.Estado = 1; p.Instalado = instalado; p.Aprovisionado = aprovisionado;
            p.OtrasCuentas = otrasCuentas; p.Preparado = preparado; apps[nombre] = p;
        }
        // Lo guardado tal cual, sin leerlo como una cuenta o como la imagen; null si no está
        public PaqueteSimulado Guardada(string nombre) { PaqueteSimulado p; return apps.TryGetValue(nombre, out p) ? p : null; }
        public void SembrarCaracteristica(string nombre, string como) { opcionales[nombre] = como; }
        public void SembrarCapacidad(string nombre, string como) { capacidades[nombre] = como; }
        // Una característica madre: apagarla apaga las hijas, y encenderla no las enciende (ADR 0021)
        readonly SortedDictionary<string, string[]> hijas = new SortedDictionary<string, string[]>(StringComparer.Ordinal);
        public void SembrarHijas(string madre, string[] de) { hijas[madre] = de; }
        // Como SmbDirect en la VM (V-8R): apagada sin reiniciar, encenderla da 0x80070032 (50) hasta el reinicio
        readonly HashSet<string> paraEncender = new HashSet<string>(StringComparer.Ordinal), sinReiniciar = new HashSet<string>(StringComparer.Ordinal);
        public void SembrarReinicio(string nombre, bool paraEncender_, bool apagadaSinReiniciar)
        {
            if (paraEncender_) paraEncender.Add(nombre); else paraEncender.Remove(nombre);
            if (apagadaSinReiniciar) sinReiniciar.Add(nombre); else sinReiniciar.Remove(nombre);
        }
        public void SembrarComando(string clave, string actual, string deja)
        {
            Comandado c; if (!comandos.TryGetValue(clave, out c)) { c = new Comandado(); comandos[clave] = c; }
            if (actual != null) c.Actual = actual; if (deja != null) c.Deja = deja;
        }
        public void Olvidar() { }
        public void Directo(bool si) { }
        public bool CuentaEstricta;
        public void ArrancarPaquete(string nombre) { paraEncender.Remove(nombre); sinReiniciar.Remove(nombre); apps.Remove(nombre); opcionales.Remove(nombre); capacidades.Remove(nombre); comandos.Remove(nombre); fallas.Remove(M(nombre)); }
        // Todo lo que no es servicio ni tarea, ordenado
        IEnumerable<string> VolcadoPaquetes()
        {
            foreach (KeyValuePair<string, PaqueteSimulado> a in apps) yield return "app:" + a.Key + "=" + (a.Value.Instalado ? "instalado" : "-") + ":" + (a.Value.Aprovisionado ? "aprovisionado" : "-") + (a.Value.OtrasCuentas ? ":otras_cuentas" : "") + (a.Value.Preparado ? ":preparado" : "");
            foreach (KeyValuePair<string, string> o in opcionales) yield return "caracteristica:" + o.Key + "=" + o.Value + (paraEncender.Contains(o.Key) ? ":reinicio_para_encender" : "") + (sinReiniciar.Contains(o.Key) ? ":apagada_sin_reiniciar" : "");
            foreach (KeyValuePair<string, string> c in capacidades) yield return "capacidad:" + c.Key + "=" + c.Value;
            foreach (KeyValuePair<string, Comandado> c in comandos) yield return "comando:" + c.Key + "=" + c.Value.Actual + ":" + c.Value.Deja;
        }

        public Paquete App(string nombre, string sid)
        {
            Pasos.Vivo(); Paquete p;
            // Como el de Windows, si se pide: una cuenta vacía es una cuenta desconocida (la imagen va con null). Los vectores
            // corren sin usuario destino y no lo piden
            if (CuentaEstricta && sid != null && sid.Length == 0) { p = new Paquete(); p.Estado = -1; p.Codigo = 87; return p; }
            if (Falla(nombre) == "ilegible") { p = new Paquete(); p.Estado = -1; p.Codigo = 5; return p; }
            PaqueteSimulado g; if (!apps.TryGetValue(nombre, out g)) return new Paquete();
            // Como Windows: la cuenta (-User) ve solo lo suyo; la imagen (-AllUsers) lista también la de otras cuentas y la preparada
            Paquete r = new Paquete(); r.Instalado = g.Instalado || sid == null && (g.OtrasCuentas || g.Preparado); r.Aprovisionado = g.Aprovisionado;
            r.Estado = r.Instalado || r.Aprovisionado ? 1 : 0; return r;
        }
        int CambiarApp(string nombre, Action<PaqueteSimulado> hacer) { return Escribir(nombre, apps.ContainsKey(nombre), delegate { hacer(apps[nombre]); }, 2, false); }
        public int QuitarApp(string nombre, string sid) { return CambiarApp(nombre, delegate(PaqueteSimulado p) { p.Instalado = false; }); }
        public int RegistrarApp(string nombre, string sid)
        {
            PaqueteSimulado p; if (apps.TryGetValue(nombre, out p) && !p.Aprovisionado) { Pasos.Paso("equipo:antes-de-escribir"); Escrituras++; return 2; }
            return CambiarApp(nombre, delegate(PaqueteSimulado x) { x.Instalado = true; });
        }
        public int Desaprovisionar(string nombre) { return CambiarApp(nombre, delegate(PaqueteSimulado p) { p.Aprovisionado = false; }); }

        Opcional LeerDe(SortedDictionary<string, string> de, string nombre)
        {
            Pasos.Vivo(); Opcional r = new Opcional(); string c;
            if (Falla(nombre) == "ilegible") { r.Estado = -1; r.Codigo = 5; return r; }
            if (de.TryGetValue(nombre, out c)) { r.Estado = 1; r.Como = c; }
            return r;
        }
        public Opcional Caracteristica(string nombre) { return LeerDe(opcionales, nombre); }
        public int PonerCaracteristica(string nombre, bool habilitar)
        {
            string c; if (habilitar && opcionales.TryGetValue(nombre, out c) && c == "deshabilitada_sin_carga") { Pasos.Paso("equipo:antes-de-escribir"); Escrituras++; return unchecked((int)0x800F0906); } // CBS_E_SOURCE_MISSING
            if (habilitar && sinReiniciar.Contains(nombre)) { Pasos.Paso("equipo:antes-de-escribir"); Escrituras++; return 50; } // ERROR_NOT_SUPPORTED
            return Escribir(nombre, opcionales.ContainsKey(nombre), delegate {
                opcionales[nombre] = habilitar ? "habilitada" : "deshabilitada";
                if (!habilitar && paraEncender.Contains(nombre)) sinReiniciar.Add(nombre);
                string[] h; if (!habilitar && hijas.TryGetValue(nombre, out h)) foreach (string x in h) if (opcionales.ContainsKey(x)) opcionales[x] = "deshabilitada";
            }, 2, false);
        }
        public Opcional Capacidad(string nombre) { return LeerDe(capacidades, nombre); }
        public int QuitarCapacidad(string nombre) { return Escribir(nombre, capacidades.ContainsKey(nombre), delegate { capacidades[nombre] = "no_presente"; }, 2, false); }

        // falla del intérprete: codigo_salida (aplicar y revertir salen con 1) o tiempo (se pasan del límite)
        public Salida Comando(string clave, string interprete, string codigo, string papel, string valor)
        {
            Pasos.Vivo(); Salida s = new Salida(); Comandado c;
            if (!comandos.TryGetValue(clave, out c)) { s.Codigo = 1; return s; }
            string f = Falla(clave); bool escribe = papel == "aplicar" || papel == "revertir";
            if (escribe) { Pasos.Paso("equipo:antes-de-escribir"); Escrituras++; }
            if (escribe && f == "tiempo") { s.Agotado = true; return s; }
            if (escribe && f == "codigo_salida") { s.Codigo = 1; return s; }
            switch (papel)
            {
                case "consulta": s.Codigo = c.Actual == c.Deja ? 0 : 1; break;
                case "captura": s.Texto = c.Actual + "\n"; break;
                case "aplicar": c.Actual = c.Deja; Pasos.Paso("equipo:escrito"); break;
                case "revertir": c.Actual = valor ?? ""; Pasos.Paso("equipo:escrito"); break;
            }
            return s;
        }
    }
}
