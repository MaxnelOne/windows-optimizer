// Llamadas a Windows que usan los ensayos. C# 5: lo compila Add-Type de Windows PowerShell 5.1.
// Las funciones devuelven el codigo de error de Windows (0 = bien); no lanzan excepciones.
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Security.AccessControl;
using System.Text;

public class Valor { public uint Tipo; public byte[] Datos; public int Error; }

public static class Lab
{
    const string A = "advapi32.dll";
    const string K = "kernel32.dll";
    [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegOpenKeyExW(IntPtr h, string k, uint op, uint acc, out IntPtr r);
    [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegCreateKeyExW(IntPtr h, string k, int z, string clase, uint op, uint acc, IntPtr sa, out IntPtr r, out uint disp);
    [DllImport(A)] public static extern int RegCloseKey(IntPtr h);
    [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegQueryValueExW(IntPtr h, string n, IntPtr z, out uint t, IntPtr d, ref uint cb);
    [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegSetValueExW(IntPtr h, string n, int z, uint t, IntPtr d, uint cb);
    [DllImport(A, CharSet = CharSet.Unicode, EntryPoint = "RegSetValueExW")] static extern int RegSetValueExArr(IntPtr h, string n, int z, uint t, byte[] d, uint cb);
    [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegDeleteValueW(IntPtr h, string n);
    [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegDeleteKeyExW(IntPtr h, string k, uint sam, uint z);
    [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegDeleteTreeW(IntPtr h, string k);
    [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegEnumKeyExW(IntPtr h, uint i, StringBuilder n, ref uint c, IntPtr z, StringBuilder cl, ref uint cc, IntPtr ft);
    [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegEnumValueW(IntPtr h, uint i, StringBuilder n, ref uint c, IntPtr z, IntPtr t, IntPtr d, IntPtr cb);
    [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegQueryInfoKeyW(IntPtr h, StringBuilder cl, ref uint cc, IntPtr z, IntPtr a, IntPtr b, IntPtr c, IntPtr d, IntPtr e, IntPtr f, IntPtr g, IntPtr i);
    [DllImport(A)] static extern int RegGetKeySecurity(IntPtr h, uint si, byte[] sd, ref uint cb);
    [DllImport(A)] static extern int RegSetKeySecurity(IntPtr h, uint si, byte[] sd);
    [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegSaveKeyExW(IntPtr h, string f, IntPtr sa, uint fl);
    [DllImport(A, CharSet = CharSet.Unicode)] static extern int RegRestoreKeyW(IntPtr h, string f, uint fl);
    [DllImport("ntdll.dll")] static extern int NtDeleteKey(IntPtr h);
    [DllImport("ntdll.dll")] static extern int NtQueryValueKey(IntPtr h, ref US n, int cls, IntPtr b, uint cb, out uint res);
    [StructLayout(LayoutKind.Sequential)] struct US { public ushort L, M; public IntPtr B; }

    [DllImport(A, SetLastError = true)] static extern bool OpenProcessToken(IntPtr p, uint a, out IntPtr t);
    [DllImport(A, SetLastError = true, CharSet = CharSet.Unicode)] static extern bool LookupPrivilegeValueW(string s, string n, out long l);
    [StructLayout(LayoutKind.Sequential, Pack = 4)] struct TP { public uint C; public long L; public uint At; }
    [DllImport(A, SetLastError = true)] static extern bool AdjustTokenPrivileges(IntPtr t, bool d, ref TP n, uint l, IntPtr p, IntPtr r);
    [DllImport(K)] static extern IntPtr GetCurrentProcess();
    [DllImport(K)] static extern bool CloseHandle(IntPtr h);

    public const uint LEER = 0x20019, TODO = 0xF003F, ENLACE = 8, RESPALDO = 4, VISTA64 = 0x100, SACL = 0x1000000;

    public static bool Privilegio(string n, bool activar)
    {
        IntPtr t; long l;
        if (!OpenProcessToken(GetCurrentProcess(), 0x28, out t)) return false;
        try
        {
            if (!LookupPrivilegeValueW(null, n, out l)) return false;
            TP p = new TP(); p.C = 1; p.L = l; p.At = activar ? 2u : 0u;
            return AdjustTokenPrivileges(t, false, ref p, 0, IntPtr.Zero, IntPtr.Zero) && Marshal.GetLastWin32Error() == 0;
        }
        finally { CloseHandle(t); }
    }
    static IntPtr Raiz(string ruta, out string resto)
    {
        int i = ruta.IndexOf('\\');
        string r = i < 0 ? ruta : ruta.Substring(0, i); resto = i < 0 ? "" : ruta.Substring(i + 1);
        if (r == "HKLM") return new IntPtr(unchecked((int)0x80000002));
        if (r == "HKU") return new IntPtr(unchecked((int)0x80000003));
        throw new ArgumentException(ruta);
    }
    public static int AbrirDeUnaVez(string ruta, uint op, uint acc, out IntPtr h)
    { string s; IntPtr r = Raiz(ruta, out s); return RegOpenKeyExW(r, s, op, acc | VISTA64, out h); }
    // Windows rechaza con 87 una ruta de mas de 32 niveles: se baja de a tramos
    const int TRAMO = 20;
    static int Bajar(string ruta, bool crear, uint op, out IntPtr h, out string resto)
    {
        IntPtr r = Raiz(ruta, out resto); h = r; string[] p = resto.Split('\\'); int i = 0;
        while (p.Length - i > TRAMO)
        {
            IntPtr c; uint d; string t = string.Join("\\", p, i, TRAMO);
            int e = crear ? RegCreateKeyExW(h, t, 0, null, 0, TODO | VISTA64, IntPtr.Zero, out c, out d) : RegOpenKeyExW(h, t, op & RESPALDO, LEER | VISTA64, out c);
            if (h != r) RegCloseKey(h);
            if (e != 0) { h = IntPtr.Zero; return e; }
            h = c; i += TRAMO;
        }
        resto = string.Join("\\", p, i, p.Length - i); return 0;
    }
    static void Soltar(IntPtr h) { long v = h.ToInt64(); if (v != unchecked((int)0x80000002) && v != unchecked((int)0x80000003)) RegCloseKey(h); }
    public static int Abrir(string ruta, uint op, uint acc, out IntPtr h)
    {
        IntPtr b; string s; h = IntPtr.Zero; int e = Bajar(ruta, false, op, out b, out s); if (e != 0) return e;
        try { return RegOpenKeyExW(b, s, op, acc | VISTA64, out h); } finally { Soltar(b); }
    }
    // op: 0 comun, 1 volatil, 2 enlace, 3 enlace volatil
    static int Crear(string ruta, string clase, uint op, uint acc, out IntPtr h)
    {
        IntPtr b; string s; uint d; h = IntPtr.Zero; int e = Bajar(ruta, true, 0, out b, out s); if (e != 0) return e;
        try { return RegCreateKeyExW(b, s, 0, clase, op, acc | VISTA64, IntPtr.Zero, out h, out d); } finally { Soltar(b); }
    }
    public static int CrearClave(string ruta, string clase, uint op)
    { IntPtr h; int e = Crear(ruta, clase, op, TODO, out h); if (e == 0) RegCloseKey(h); return e; }
    public static bool Existe(string ruta)
    { IntPtr h; int e = Abrir(ruta, ENLACE, LEER, out h); if (e == 0) RegCloseKey(h); return e == 0; }

    static Valor Leer(IntPtr h, string n)
    {
        Valor v = new Valor(); uint t, cb = 0;
        v.Error = RegQueryValueExW(h, n, IntPtr.Zero, out t, IntPtr.Zero, ref cb);
        if (v.Error != 0) return v;
        IntPtr b = Marshal.AllocHGlobal((int)cb + 2);
        try
        {
            v.Error = RegQueryValueExW(h, n, IntPtr.Zero, out t, b, ref cb);
            v.Tipo = t; v.Datos = new byte[cb]; Marshal.Copy(b, v.Datos, 0, (int)cb);
        }
        finally { Marshal.FreeHGlobal(b); }
        return v;
    }
    public static Valor LeerValor(string ruta, string n)
    {
        IntPtr h; int e = Abrir(ruta, 0, LEER, out h); if (e != 0) return new Valor { Error = e };
        try { return Leer(h, n); } finally { RegCloseKey(h); }
    }
    // Lo mismo preguntandole al nucleo, sin pasar por advapi32
    public static Valor LeerNucleo(string ruta, string n)
    {
        IntPtr h; int e = Abrir(ruta, 0, LEER, out h); if (e != 0) return new Valor { Error = e };
        IntPtr s = Marshal.StringToHGlobalUni(n), b = Marshal.AllocHGlobal(1 << 21);
        try
        {
            US u = new US(); u.L = (ushort)(n.Length * 2); u.M = u.L; u.B = s; uint r;
            e = NtQueryValueKey(h, ref u, 2, b, 1 << 21, out r); if (e != 0) return new Valor { Error = e };
            Valor v = new Valor(); v.Tipo = (uint)Marshal.ReadInt32(b, 4); v.Datos = new byte[Marshal.ReadInt32(b, 8)];
            Marshal.Copy(new IntPtr(b.ToInt64() + 12), v.Datos, 0, v.Datos.Length); return v;
        }
        finally { Marshal.FreeHGlobal(s); Marshal.FreeHGlobal(b); RegCloseKey(h); }
    }
    // despues: los bytes que siguen en memoria a los datos. -1 = se pasa un byte[] comun
    public static int EscribirValor(string ruta, string n, uint t, byte[] d, int despues)
    {
        IntPtr h; int e = Abrir(ruta, 0, TODO, out h); if (e != 0) return e;
        try
        {
            if (despues < 0) return RegSetValueExArr(h, n, 0, t, d, (uint)d.Length);
            IntPtr b = Marshal.AllocHGlobal(d.Length + 8);
            try
            {
                for (int i = 0; i < 8; i++) Marshal.WriteByte(b, d.Length + i, (byte)despues);
                Marshal.Copy(d, 0, b, d.Length); return RegSetValueExW(h, n, 0, t, b, (uint)d.Length);
            }
            finally { Marshal.FreeHGlobal(b); }
        }
        finally { RegCloseKey(h); }
    }
    public static int BorrarClave(string ruta)
    { string s; IntPtr r = Raiz(ruta, out s); return RegDeleteKeyExW(r, s, VISTA64, 0); }
    public static int BorrarValor(string ruta, string n)
    {
        IntPtr h; int e = Abrir(ruta, 0, TODO, out h); if (e != 0) return e;
        try { return RegDeleteValueW(h, n); } finally { RegCloseKey(h); }
    }
    public static bool Vacia(string ruta)
    {
        IntPtr h; if (Abrir(ruta, ENLACE, LEER, out h) != 0) return false;
        try { return Hijas(h).Count == 0 && Nombres(h).Count == 0; } finally { RegCloseKey(h); }
    }
    public static int BorrarArbolWindows(string ruta)
    { string s; IntPtr r = Raiz(ruta, out s); return RegDeleteTreeW(r, s); }

    // --- Permisos
    static byte[] Permisos(IntPtr h, uint si)
    { uint cb = 0; RegGetKeySecurity(h, si, null, ref cb); byte[] b = new byte[cb]; return RegGetKeySecurity(h, si, b, ref cb) == 0 ? b : null; }
    static uint Cuales(bool sacl) { return sacl ? 0xFu : 0x7u; }
    public static byte[] LeerPermisos(string ruta, bool sacl)
    {
        IntPtr h; if (Abrir(ruta, ENLACE | RESPALDO, LEER | (sacl ? SACL : 0), out h) != 0) return null;
        try { return Permisos(h, Cuales(sacl)); } finally { RegCloseKey(h); }
    }
    // Windows saca la marca "permisos heredados" (AI) al escribir, salvo que se pida conservarla con otro
    // bit. Sin esto los permisos quedan iguales en efecto, pero no identicos. Bytes 2 y 3 = control.
    public static bool PedirHerencia = true;
    static byte[] Pedir(byte[] sd)
    {
        if (!PedirHerencia) return sd;
        byte[] r = (byte[])sd.Clone();
        if ((r[3] & 0x04) != 0) r[3] |= 0x01; // SE_DACL_AUTO_INHERITED -> SE_DACL_AUTO_INHERIT_REQ
        if ((r[3] & 0x08) != 0) r[3] |= 0x02; // lo mismo para la auditoria
        return r;
    }
    static int Aplicar(string ruta, uint si, byte[] sd)
    {
        // Si la clave no tenia auditoria no hay que tocarla: pedirlo deja una lista nula, que no es lo mismo
        if ((sd[2] & 0x10) == 0) si &= ~8u;
        // Con intencion de respaldo: teniendo SeRestorePrivilege se puede aunque los permisos lo nieguen
        IntPtr h; int e = Abrir(ruta, ENLACE | RESPALDO, 0xC0000 | ((si & 8) != 0 ? SACL : 0), out h); if (e != 0) return e;
        try { return RegSetKeySecurity(h, si, Pedir(sd)); } finally { RegCloseKey(h); }
    }
    public static int PonerPermisos(string ruta, byte[] sd, bool sacl) { return Aplicar(ruta, Cuales(sacl), sd); }
    public static int PonerSddl(string ruta, string sddl)
    {
        RawSecurityDescriptor s = new RawSecurityDescriptor(sddl); byte[] b = new byte[s.BinaryLength]; s.GetBinaryForm(b, 0);
        uint si = 0;
        if (s.Owner != null) si |= 1; if (s.Group != null) si |= 2; if (s.DiscretionaryAcl != null) si |= 4; if (s.SystemAcl != null) si |= 8;
        return Aplicar(ruta, si, b);
    }

    // --- Enlaces
    public static int CrearEnlace(string ruta, byte[] destino, bool volatil)
    {
        IntPtr h; int e = Crear(ruta, null, volatil ? 3u : 2u, TODO, out h); if (e != 0) return e;
        try { return RegSetValueExArr(h, "SymbolicLinkValue", 0, 6, destino, (uint)destino.Length); } finally { RegCloseKey(h); }
    }
    public static Valor LeerEnlace(string ruta)
    {
        IntPtr h; int e = Abrir(ruta, ENLACE, LEER, out h); if (e != 0) return new Valor { Error = e };
        try { return Leer(h, "SymbolicLinkValue"); } finally { RegCloseKey(h); }
    }
    // Abre el enlace mismo y borra eso: nunca llega al destino
    public static int BorrarSinSeguir(string ruta)
    {
        IntPtr h; int e = Abrir(ruta, ENLACE | RESPALDO, 0x10000, out h); if (e != 0) return e;
        try { return NtDeleteKey(h); } finally { RegCloseKey(h); }
    }
    // Borra un arbol de abajo hacia arriba, tratando cada enlace como una clave mas
    public static int BorrarArbol(string ruta)
    {
        IntPtr h; int e = Abrir(ruta, ENLACE | RESPALDO, 0x10000 | LEER, out h); if (e != 0) return e;
        try { return BorrarAbajo(h); } finally { RegCloseKey(h); }
    }
    static int BorrarAbajo(IntPtr h)
    {
        if (!EsEnlace(h)) foreach (string n in Hijas(h))
            {
                IntPtr c; int e = RegOpenKeyExW(h, n, ENLACE | RESPALDO, 0x10000 | LEER | VISTA64, out c); if (e != 0) return e;
                try { e = BorrarAbajo(c); } finally { RegCloseKey(c); }
                if (e != 0) return e;
            }
        return NtDeleteKey(h);
    }

    // --- Claves enteras
    public static int Guardar(string ruta, string archivo, uint formato)
    {
        IntPtr h; int e = Abrir(ruta, ENLACE | RESPALDO, LEER, out h); if (e != 0) return e;
        try { return RegSaveKeyExW(h, archivo, IntPtr.Zero, formato); } finally { RegCloseKey(h); }
    }
    public static int Reponer(string ruta, string archivo, uint op)
    {
        IntPtr h; int e = Abrir(ruta, RESPALDO, TODO, out h); if (e != 0) return e;
        try { return RegRestoreKeyW(h, archivo, op); } finally { RegCloseKey(h); }
    }

    // --- Foto: todo lo que define una clave, una linea por dato. Dos fotos iguales = claves identicas
    static List<string> Hijas(IntPtr h)
    {
        List<string> r = new List<string>();
        for (uint i = 0; ; i++)
        {
            StringBuilder b = new StringBuilder(260); uint c = 260, cc = 0;
            int e = RegEnumKeyExW(h, i, b, ref c, IntPtr.Zero, null, ref cc, IntPtr.Zero);
            if (e != 0 && e != 234) break;
            r.Add(b.ToString());
        }
        r.Sort(StringComparer.Ordinal); return r;
    }
    static List<string> Nombres(IntPtr h)
    {
        List<string> r = new List<string>();
        for (uint i = 0; ; i++)
        {
            StringBuilder b = new StringBuilder(16400); uint c = 16400;
            if (RegEnumValueW(h, i, b, ref c, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero) != 0) break;
            r.Add(b.ToString());
        }
        r.Sort(StringComparer.Ordinal); return r;
    }
    static bool EsEnlace(IntPtr h) { Valor v = Leer(h, "SymbolicLinkValue"); return v.Error == 0 && v.Tipo == 6; }
    static string Hex(byte[] b) { return BitConverter.ToString(b).Replace("-", "").ToLowerInvariant(); }
    static void Recorrer(IntPtr h, string rel, bool sacl, List<string> o)
    {
        bool enlace = EsEnlace(h);
        StringBuilder cl = new StringBuilder(512); uint cc = 512; IntPtr z = IntPtr.Zero;
        RegQueryInfoKeyW(h, cl, ref cc, z, z, z, z, z, z, z, z, z);
        byte[] sd = Permisos(h, Cuales(sacl));
        o.Add("CLAVE [" + rel + "] clase=" + cl + (enlace ? " ENLACE" : "") + " permisos=" + (sd == null ? "?" : new RawSecurityDescriptor(sd, 0).GetSddlForm(AccessControlSections.All)));
        foreach (string n in Nombres(h)) { Valor v = Leer(h, n); o.Add("  valor [" + n + "] " + (v.Error != 0 ? "error " + v.Error : "tipo=" + v.Tipo + " datos=" + Hex(v.Datos))); }
        if (enlace) return;
        foreach (string n in Hijas(h))
        {
            IntPtr c; int e = RegOpenKeyExW(h, n, ENLACE | RESPALDO, LEER | VISTA64 | (sacl ? SACL : 0), out c);
            string r = rel.Length == 0 ? n : rel + "\\" + n;
            if (e != 0) { o.Add("CLAVE [" + r + "] error " + e); continue; }
            try { Recorrer(c, r, sacl, o); } finally { RegCloseKey(c); }
        }
    }
    public static string Foto(string ruta, bool sacl)
    {
        IntPtr h; int e = Abrir(ruta, ENLACE | RESPALDO, LEER | (sacl ? SACL : 0), out h); if (e != 0) return "error " + e;
        List<string> o = new List<string>();
        try { Recorrer(h, "", sacl, o); } finally { RegCloseKey(h); }
        return string.Join("\n", o.ToArray());
    }

    // --- X-01. Recorre sin escribir y devuelve las claves que Windows no deja leer por el camino comun
    public static int Recorridas;
    public static string[] Negadas(string ruta)
    {
        List<string> r = new List<string>(); Recorridas = 0; IntPtr h;
        if (Abrir(ruta, ENLACE, LEER, out h) != 0) { r.Add(ruta); return r.ToArray(); }
        try { BuscarNegadas(h, ruta, r); } finally { RegCloseKey(h); }
        return r.ToArray();
    }
    static void BuscarNegadas(IntPtr h, string ruta, List<string> o)
    {
        Recorridas++; if (EsEnlace(h)) return;
        foreach (string n in Hijas(h))
        {
            IntPtr c; int e = RegOpenKeyExW(h, n, ENLACE, LEER | VISTA64, out c);
            if (e == 5) { o.Add(ruta + "\\" + n); continue; }
            if (e != 0) continue;
            try { BuscarNegadas(c, ruta + "\\" + n, o); } finally { RegCloseKey(c); }
        }
    }
    // Lee con intencion de respaldo. Devuelve claves, valores, errores adentro y error al abrir
    public static int[] LeerConRespaldo(string ruta)
    {
        int[] r = new int[4]; IntPtr h; r[3] = Abrir(ruta, ENLACE | RESPALDO, LEER, out h); if (r[3] != 0) return r;
        try { LeerTodo(h, r); } finally { RegCloseKey(h); }
        return r;
    }
    static void LeerTodo(IntPtr h, int[] r)
    {
        r[0]++;
        foreach (string n in Nombres(h)) { if (Leer(h, n).Error == 0) r[1]++; else r[2]++; }
        if (EsEnlace(h)) return;
        foreach (string n in Hijas(h))
        {
            IntPtr c; if (RegOpenKeyExW(h, n, ENLACE | RESPALDO, LEER | VISTA64, out c) != 0) { r[2]++; continue; }
            try { LeerTodo(c, r); } finally { RegCloseKey(c); }
        }
    }

    // --- Archivos
    [DllImport(K, CharSet = CharSet.Unicode, SetLastError = true)] static extern bool CreateDirectoryW(string p, IntPtr sa);
    [DllImport(K, CharSet = CharSet.Unicode, SetLastError = true)] static extern bool MoveFileExW(string a, string b, uint f);
    [DllImport(K, CharSet = CharSet.Unicode, SetLastError = true)] static extern bool GetDiskFreeSpaceExW(string p, out long d, out long t, out long l);
    [DllImport(K, CharSet = CharSet.Unicode, SetLastError = true)] static extern uint GetCompressedFileSizeW(string p, out uint alto);
    [DllImport(A, CharSet = CharSet.Unicode, SetLastError = true)] static extern bool ConvertStringSecurityDescriptorToSecurityDescriptorW(string s, uint r, out IntPtr sd, IntPtr l);
    [DllImport(K)] static extern IntPtr LocalFree(IntPtr p);
    // La carpeta nace ya con sus permisos: no hay un instante en que los herede
    public static int CrearCarpeta(string ruta, string sddl)
    {
        IntPtr sd; if (!ConvertStringSecurityDescriptorToSecurityDescriptorW(sddl, 1, out sd, IntPtr.Zero)) return Marshal.GetLastWin32Error();
        IntPtr sa = Marshal.AllocHGlobal(24);
        try
        {
            Marshal.WriteInt64(sa, 0, 24); Marshal.WriteIntPtr(sa, 8, sd); Marshal.WriteInt64(sa, 16, 0);
            return CreateDirectoryW(ruta, sa) ? 0 : Marshal.GetLastWin32Error();
        }
        finally { Marshal.FreeHGlobal(sa); LocalFree(sd); }
    }
    // Reemplaza en un solo paso; WRITE_THROUGH espera a que el cambio de nombre llegue al disco
    public static int Reemplazar(string de, string a) { return MoveFileExW(de, a, 1 | 8) ? 0 : Marshal.GetLastWin32Error(); }
    public static long Libre(string p) { long d, t, l; return GetDiskFreeSpaceExW(p, out d, out t, out l) ? d : -1; }
    public static long Ocupado(string p) { uint a; uint b = GetCompressedFileSizeW(p, out a); return ((long)a << 32) + b; }

    // --- Sesion de escritorio (ADR 0005, paso 2)
    [DllImport("wtsapi32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool WTSQuerySessionInformationW(IntPtr s, int id, int cls, out IntPtr b, out uint n);
    [DllImport("wtsapi32.dll")] static extern void WTSFreeMemory(IntPtr p);
    public static string UsuarioDeSesion()
    {
        IntPtr b; uint n; if (!WTSQuerySessionInformationW(IntPtr.Zero, -1, 5, out b, out n)) return null;
        string s = Marshal.PtrToStringUni(b); WTSFreeMemory(b); return s;
    }
}
