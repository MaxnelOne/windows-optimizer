// SPDX-License-Identifier: GPL-3.0-or-later
// Lo único que toca el equipo: registro y disco, detrás de dos interfaces. C# 5.
//
// Las rutas del registro empiezan con su raíz: HKLM, HKLM(32) (vista de 32 bits) o HKU. Los métodos que
// escriben devuelven el código de error de Windows (0 = bien).
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices;
using System.Security.AccessControl;
using System.Text;

namespace OptimizerRebuild
{
    // Estado: 1 existe, 0 no existe, -1 no se pudo leer (Codigo dice por qué)
    public class Lectura { public int Estado; public int Codigo; public long Tipo; public string Datos; }

    public interface IRegistro
    {
        Lectura Clave(string ruta);
        Lectura Valor(string ruta, string nombre);
        int CrearClave(string ruta);
        int Escribir(string ruta, string nombre, long tipo, string datos);
        int QuitarValor(string ruta, string nombre);
        // Borra la clave solo si no tiene valores ni subclaves, sin seguir enlaces. true = ya no está
        bool BorrarSiVacia(string ruta);
    }

    public class InfoCarpeta { public bool EsCarpeta, EsEnlace, AclProtegida; public string Propietario; public string[] Escriben; }

    // Los errores salen como excepción: decide el que llama.
    public interface IDisco
    {
        InfoCarpeta Carpeta(string ruta);              // null si no existe
        void CrearCarpetaProtegida(string ruta);       // solo SYSTEM y Administradores, sin heredar
        void CrearCarpeta(string ruta);
        string[] Subcarpetas(string ruta);             // nombres
        string[] Listar(string ruta);                  // nombres de todo lo que hay; excepción si no se puede
        bool EsEnlace(string ruta);
        byte[] Leer(string ruta);
        void Escribir(string ruta, byte[] datos);      // vuelca al disco
        void Reservar(string ruta, long bytes);        // con bytes que no se comprimen; vuelca al disco
        void Reemplazar(string de, string a);          // no vuelve hasta que está en el disco
        void Borrar(string ruta);                      // no falla si no está
        void BorrarCarpetaVacia(string ruta);
        long Libre(string ruta);                       // en el volumen de una carpeta que existe
    }

    // ------------------------------------------------------------------ Windows
    public class RegistroWindows : IRegistro
    {
        const string A = "advapi32.dll";
        [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegOpenKeyExW(IntPtr h, string k, uint op, uint acc, out IntPtr r);
        [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegCreateKeyExW(IntPtr h, string k, int z, string clase, uint op, uint acc, IntPtr sa, out IntPtr r, out uint disp);
        [DllImport(A)] static extern int RegCloseKey(IntPtr h);
        [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegQueryValueExW(IntPtr h, string n, IntPtr z, out uint t, IntPtr d, ref uint cb);
        [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegSetValueExW(IntPtr h, string n, int z, uint t, IntPtr d, uint cb);
        [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegDeleteValueW(IntPtr h, string n);
        [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegQueryInfoKeyW(IntPtr h, IntPtr cl, IntPtr cc, IntPtr z, out uint subclaves, IntPtr a, IntPtr b, out uint valores, IntPtr c, IntPtr d, IntPtr e, IntPtr f);
        [DllImport("ntdll.dll")] static extern int NtDeleteKey(IntPtr h);

        const uint LEER = 0x20019, PONER = 2, CREAR = 4, BORRAR = 0x10000, ABRIR_ENLACE = 8, VISTA64 = 0x100, VISTA32 = 0x200;
        const int NO_ESTA = 2, SIN_RUTA = 3, MAS_DATOS = 234, CLAVE_BORRADA = 1018;
        // Windows rechaza con 87 una ruta de más de 32 niveles (ADR 0015): se baja de a tramos
        const int TRAMO = 20;

        static bool Falta(int e) { return e == NO_ESTA || e == SIN_RUTA || e == CLAVE_BORRADA; }
        static IntPtr Raiz(string ruta, out string resto, out uint vista)
        {
            int i = ruta.IndexOf('\\');
            string r = i < 0 ? ruta : ruta.Substring(0, i);
            resto = i < 0 ? "" : ruta.Substring(i + 1);
            vista = r == "HKLM(32)" ? VISTA32 : VISTA64;
            if (r == "HKLM" || r == "HKLM(32)") return new IntPtr(unchecked((int)0x80000002));
            if (r == "HKU") return new IntPtr(unchecked((int)0x80000003));
            throw new ArgumentException(ruta);
        }
        // crear: hace las claves que falten. opciones vale solo para la última.
        static int Abrir(string ruta, bool crear, uint opciones, uint acceso, out IntPtr h)
        {
            string resto; uint vista, disp;
            IntPtr raiz = Raiz(ruta, out resto, out vista), madre = raiz;
            string[] p = resto.Split('\\');
            int i = 0, e;
            while (true)
            {
                int n = Math.Min(TRAMO, p.Length - i);
                bool ultimo = i + n == p.Length;
                string t = string.Join("\\", p, i, n);
                uint acc = (ultimo ? acceso : LEER) | vista;
                IntPtr c;
                if (crear) e = RegCreateKeyExW(madre, t, 0, null, 0, acc, IntPtr.Zero, out c, out disp);
                else e = RegOpenKeyExW(madre, t, ultimo ? opciones : 0, acc, out c);
                if (madre != raiz) RegCloseKey(madre);
                if (e != 0 || ultimo) { h = e == 0 ? c : IntPtr.Zero; return e; }
                madre = c; i += n;
            }
        }
        static Lectura Resultado(int e) { Lectura l = new Lectura(); l.Codigo = e; l.Estado = e == 0 ? 1 : Falta(e) ? 0 : -1; return l; }

        public Lectura Clave(string ruta)
        {
            IntPtr h; int e = Abrir(ruta, false, 0, LEER, out h);
            if (e == 0) RegCloseKey(h);
            return Resultado(e);
        }
        public Lectura Valor(string ruta, string nombre)
        {
            IntPtr h; int e = Abrir(ruta, false, 0, LEER, out h);
            if (e != 0) return Resultado(e);
            try
            {
                uint t, cb = 0;
                e = RegQueryValueExW(h, nombre, IntPtr.Zero, out t, IntPtr.Zero, ref cb);
                while (e == 0)
                {
                    uint hay = cb; IntPtr b = Marshal.AllocHGlobal((int)cb + 2);
                    try
                    {
                        e = RegQueryValueExW(h, nombre, IntPtr.Zero, out t, b, ref hay);
                        if (e == MAS_DATOS) { cb = hay; e = 0; continue; } // creció entre las dos llamadas
                        if (e != 0) break;
                        byte[] d = new byte[hay]; Marshal.Copy(b, d, 0, (int)hay);
                        Lectura l = Resultado(0); l.Tipo = t; l.Datos = Texto.Hex(d); return l;
                    }
                    finally { Marshal.FreeHGlobal(b); }
                }
                return Resultado(e);
            }
            finally { RegCloseKey(h); }
        }
        public int CrearClave(string ruta)
        {
            IntPtr h; int e = Abrir(ruta, true, 0, LEER | CREAR, out h);
            if (e == 0) RegCloseKey(h);
            return e;
        }
        public int Escribir(string ruta, string nombre, long tipo, string datos)
        {
            IntPtr h; int e = Abrir(ruta, false, 0, PONER, out h);
            if (e != 0) return e;
            byte[] d = Texto.Bytes(datos);
            // RegSetValueExW mira los dos bytes que siguen a los datos, y si son cero puede guardar un nulo
            // de más (ADR 0015, H1): se le pasa memoria propia terminada en ff ff, que no cuenta en el largo
            IntPtr b = Marshal.AllocHGlobal(d.Length + 2);
            try
            {
                Marshal.Copy(d, 0, b, d.Length);
                Marshal.WriteByte(b, d.Length, 0xff); Marshal.WriteByte(b, d.Length + 1, 0xff);
                return RegSetValueExW(h, nombre, 0, (uint)tipo, b, (uint)d.Length);
            }
            finally { Marshal.FreeHGlobal(b); RegCloseKey(h); }
        }
        public int QuitarValor(string ruta, string nombre)
        {
            IntPtr h; int e = Abrir(ruta, false, 0, PONER, out h);
            if (e == 0) try { e = RegDeleteValueW(h, nombre); } finally { RegCloseKey(h); }
            return Falta(e) ? 0 : e;
        }
        public bool BorrarSiVacia(string ruta)
        {
            // Se abre el enlace y no su destino (ADR 0015, H2). Un enlace tiene un valor: no está vacío
            IntPtr h; int e = Abrir(ruta, false, ABRIR_ENLACE, LEER | BORRAR, out h);
            if (e != 0) return Falta(e);
            try
            {
                uint s, v; IntPtr z = IntPtr.Zero;
                if (RegQueryInfoKeyW(h, z, z, z, out s, z, z, out v, z, z, z, z) != 0 || s != 0 || v != 0) return false;
                return NtDeleteKey(h) == 0;
            }
            finally { RegCloseKey(h); }
        }
    }

    public class DiscoWindows : IDisco
    {
        const string K = "kernel32.dll", A = "advapi32.dll";
        [StructLayout(LayoutKind.Sequential)] struct Seguridad { public int Largo; public IntPtr Descriptor; public int Hereda; }
        [DllImport(K, CharSet = CharSet.Unicode, SetLastError = true)] static extern bool CreateDirectoryW(string p, ref Seguridad sa);
        [DllImport(K, CharSet = CharSet.Unicode, SetLastError = true)] static extern bool MoveFileExW(string a, string b, uint f);
        [DllImport(K, CharSet = CharSet.Unicode, SetLastError = true)] static extern bool GetDiskFreeSpaceExW(string p, out long d, out long t, out long l);
        [DllImport(K, CharSet = CharSet.Unicode, SetLastError = true)] static extern uint GetFileAttributesW(string p);
        [DllImport(K)] static extern IntPtr LocalFree(IntPtr p);
        [DllImport(A, CharSet = CharSet.Unicode, SetLastError = true)] static extern bool ConvertStringSecurityDescriptorToSecurityDescriptorW(string s, uint r, out IntPtr sd, IntPtr l);
        [DllImport(A, CharSet = CharSet.Unicode, SetLastError = true)] static extern bool GetFileSecurityW(string p, uint que, byte[] sd, uint cb, out uint falta);

        const string SDDL = "O:BAG:SYD:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)"; // ADR 0007
        const uint ENLACE = 0x400, CARPETA = 0x10, NADA = 0xFFFFFFFF, REEMPLAZAR = 1, HASTA_EL_DISCO = 8;
        // Todo permiso que deje cambiar algo: datos, atributos, borrar, permisos, dueño y los genéricos
        const int ESCRIBIR = 0x2 | 0x4 | 0x10 | 0x40 | 0x100 | 0x10000 | 0x40000 | 0x80000 | 0x10000000 | 0x40000000;

        static Exception Error() { return new Win32Exception(Marshal.GetLastWin32Error()); }
        static bool Atributos(string ruta, out uint a)
        {
            a = GetFileAttributesW(ruta);
            if (a != NADA) return true;
            int e = Marshal.GetLastWin32Error();
            if (e == 2 || e == 3) return false;
            throw new Win32Exception(e);
        }
        public InfoCarpeta Carpeta(string ruta)
        {
            uint a, falta;
            if (!Atributos(ruta, out a)) return null;
            InfoCarpeta i = new InfoCarpeta();
            i.EsCarpeta = (a & CARPETA) != 0; i.EsEnlace = (a & ENLACE) != 0;
            GetFileSecurityW(ruta, 5, null, 0, out falta);
            byte[] b = new byte[falta];
            if (falta == 0 || !GetFileSecurityW(ruta, 5, b, falta, out falta)) throw Error();
            RawSecurityDescriptor sd = new RawSecurityDescriptor(b, 0);
            i.Propietario = sd.Owner == null ? "" : sd.Owner.Value;
            i.AclProtegida = (sd.ControlFlags & ControlFlags.DiscretionaryAclProtected) != 0;
            List<string> e = new List<string>();
            if (sd.DiscretionaryAcl == null) e.Add("S-1-1-0"); // sin lista, puede cualquiera
            else foreach (GenericAce x in sd.DiscretionaryAcl)
                {
                    KnownAce k = x as KnownAce;
                    if (k == null) { e.Add("?"); continue; } // no se entiende: ante la duda, no es segura
                    bool niega = x.AceType == AceType.AccessDenied || x.AceType == AceType.AccessDeniedObject || x.AceType == AceType.AccessDeniedCallback || x.AceType == AceType.AccessDeniedCallbackObject;
                    if (!niega && (k.AccessMask & ESCRIBIR) != 0) e.Add(k.SecurityIdentifier.Value);
                }
            i.Escriben = e.ToArray();
            return i;
        }
        public void CrearCarpetaProtegida(string ruta)
        {
            Seguridad s = new Seguridad();
            if (!ConvertStringSecurityDescriptorToSecurityDescriptorW(SDDL, 1, out s.Descriptor, IntPtr.Zero)) throw Error();
            try { s.Largo = Marshal.SizeOf(typeof(Seguridad)); if (!CreateDirectoryW(ruta, ref s)) throw Error(); }
            finally { LocalFree(s.Descriptor); }
        }
        public void CrearCarpeta(string ruta) { Directory.CreateDirectory(ruta); }
        static string[] Nombres(string[] r) { for (int i = 0; i < r.Length; i++) r[i] = Path.GetFileName(r[i]); return Texto.Ordenar(r); }
        public string[] Subcarpetas(string ruta) { return Nombres(Directory.GetDirectories(ruta)); }
        public string[] Listar(string ruta) { return Nombres(Directory.GetFileSystemEntries(ruta)); }
        public bool EsEnlace(string ruta) { uint a; return Atributos(ruta, out a) && (a & ENLACE) != 0; }
        public byte[] Leer(string ruta)
        {
            using (FileStream f = new FileStream(ruta, FileMode.Open, FileAccess.Read, FileShare.Read))
            {
                byte[] b = new byte[f.Length]; int n = 0;
                while (n < b.Length) { int l = f.Read(b, n, b.Length - n); if (l == 0) throw new EndOfStreamException(); n += l; }
                return b;
            }
        }
        public void Escribir(string ruta, byte[] datos)
        {
            using (FileStream f = new FileStream(ruta, FileMode.Create, FileAccess.Write, FileShare.None)) { f.Write(datos, 0, datos.Length); f.Flush(true); }
        }
        public void Reservar(string ruta, long bytes)
        {
            byte[] b = new byte[1 << 16];
            using (System.Security.Cryptography.RandomNumberGenerator g = System.Security.Cryptography.RandomNumberGenerator.Create())
            using (FileStream f = new FileStream(ruta, FileMode.Create, FileAccess.Write, FileShare.None))
            {
                for (long n = bytes; n > 0; n -= b.Length) { g.GetBytes(b); f.Write(b, 0, (int)Math.Min(n, b.Length)); }
                f.Flush(true);
            }
        }
        public void Reemplazar(string de, string a) { if (!MoveFileExW(de, a, REEMPLAZAR | HASTA_EL_DISCO)) throw Error(); }
        public void Borrar(string ruta) { File.Delete(ruta); }
        public void BorrarCarpetaVacia(string ruta) { Directory.Delete(ruta, false); }
        public long Libre(string ruta) { long d, t, l; if (!GetDiskFreeSpaceExW(ruta, out d, out t, out l)) throw Error(); return d; }
    }

    public static class Equipo
    {
        [DllImport("shell32.dll")] static extern int SHGetKnownFolderPath(ref Guid g, uint f, IntPtr t, out IntPtr p);
        [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
        [DllImport("kernel32.dll")] static extern bool IsWow64Process2(IntPtr p, out ushort proceso, out ushort equipo);
        [DllImport("netapi32.dll", CharSet = CharSet.Unicode)] static extern int NetGetJoinInformation(string s, out IntPtr n, out int estado);
        [DllImport("netapi32.dll")] static extern int NetApiBufferFree(IntPtr p);
        [DllImport("mdmregistration.dll", CharSet = CharSet.Unicode)] static extern int IsDeviceRegisteredWithManagement(out bool r, uint n, StringBuilder u);
        [DllImport("wtsapi32.dll", CharSet = CharSet.Unicode)] static extern bool WTSQuerySessionInformationW(IntPtr s, int id, int cls, out IntPtr b, out uint n);
        [DllImport("wtsapi32.dll")] static extern void WTSFreeMemory(IntPtr p);

        // No la variable de entorno, que el usuario puede cambiar (ADR 0007)
        public static string ProgramData()
        {
            Guid g = new Guid("62AB5D82-FDC1-4DC3-A9DD-070D1D495D97"); IntPtr p;
            int e = SHGetKnownFolderPath(ref g, 0, IntPtr.Zero, out p);
            try { if (e != 0) throw new Win32Exception(e); return Marshal.PtrToStringUni(p); } finally { Marshal.FreeCoTaskMem(p); }
        }
        // La del sistema operativo, no la del proceso (ADR 0006)
        public static string Arquitectura()
        {
            try
            {
                ushort p, m;
                if (IsWow64Process2(GetCurrentProcess(), out p, out m)) return m == 0x8664 ? "x64" : m == 0xAA64 ? "arm64" : m.ToString("x4", CultureInfo.InvariantCulture);
            }
            catch (EntryPointNotFoundException) { }
            string a = Environment.GetEnvironmentVariable("PROCESSOR_ARCHITEW6432");
            if (string.IsNullOrEmpty(a)) a = Environment.GetEnvironmentVariable("PROCESSOR_ARCHITECTURE") ?? "";
            a = Texto.Minusculas(a);
            return a == "amd64" ? "x64" : a;
        }
        public static bool EnDominio()
        {
            IntPtr n; int estado;
            if (NetGetJoinInformation(null, out n, out estado) != 0) return false;
            NetApiBufferFree(n); return estado == 3; // NetSetupDomainName
        }
        public static bool EnMdm()
        {
            try { bool r; StringBuilder b = new StringBuilder(2048); return IsDeviceRegisteredWithManagement(out r, 2048, b) == 0 && r; }
            catch (DllNotFoundException) { return false; }
            catch (EntryPointNotFoundException) { return false; }
        }
        static string DeSesion(int que)
        {
            IntPtr b; uint n;
            if (!WTSQuerySessionInformationW(IntPtr.Zero, -1, que, out b, out n)) return "";
            try { return Marshal.PtrToStringUni(b); } finally { WTSFreeMemory(b); }
        }
        // DOMINIO\usuario de la sesión de Windows de este proceso; "" si no tiene (ADR 0005)
        public static string UsuarioDeSesion() { string u = DeSesion(5); return u.Length == 0 ? "" : DeSesion(7) + "\\" + u; }
    }
}
