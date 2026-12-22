// SPDX-License-Identifier: GPL-3.0-or-later
// Servicios y tareas programadas (ADR 0019), detrás de una interfaz: los de Windows y los de memoria. C# 5.
//
// Los métodos que escriben devuelven el código de error de Windows (0 = bien). Ninguno detiene ni arranca nada.
using System;
using System.Collections.Generic;
using System.Reflection;
using System.Runtime.InteropServices;

namespace OptimizerRebuild
{
    // Estado: 1 existe, 0 no existe, -1 no se pudo leer (Codigo dice por qué). Inicio: el número de Windows (2 automático,
    // 3 manual, 4 deshabilitado). Retrasado: la marca de inicio diferido, tenga efecto o no
    public class Servicio
    {
        public int Estado, Codigo, Inicio; public bool Retrasado, Corre; public string Clase = "servicio";
        public Servicio Copiar() { return (Servicio)MemberwiseClone(); }
    }
    public class Tarea { public int Estado, Codigo; public bool Habilitada; }

    public interface IEquipo
    {
        // Clase: servicio, plantilla (de servicio por usuario), instancia (la copia de una persona) o controlador
        Servicio Servicio(string nombre);
        int PonerInicio(string nombre, bool plantilla, int inicio);
        int PonerRetraso(string nombre, bool plantilla, bool si);
        Tarea Tarea(string ruta);
        int Habilitar(string ruta, bool si);
    }

    // ------------------------------------------------------------------ Windows
    public partial class EquipoWindows : IEquipo
    {
        const string A = "advapi32.dll";
        [DllImport(A, CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr OpenSCManagerW(string m, string d, uint a);
        [DllImport(A, CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr OpenServiceW(IntPtr m, string n, uint a);
        [DllImport(A)] static extern bool CloseServiceHandle(IntPtr h);
        [DllImport(A, CharSet = CharSet.Unicode, SetLastError = true)] static extern bool ChangeServiceConfigW(IntPtr h, uint tipo, uint inicio, uint error, string b, string g, IntPtr tag, string d, string u, string p, string n);
        [DllImport(A, SetLastError = true)] static extern bool ChangeServiceConfig2W(IntPtr h, uint nivel, ref int v);
        [DllImport(A, SetLastError = true)] static extern bool QueryServiceConfigW(IntPtr h, IntPtr b, uint n, out uint hace);
        [DllImport(A, SetLastError = true)] static extern bool QueryServiceConfig2W(IntPtr h, uint nivel, ref int v, uint n, out uint hace);
        [DllImport(A, SetLastError = true)] static extern bool QueryServiceStatus(IntPtr h, [Out] uint[] s);

        const uint CONECTAR = 1, LEER = 1 | 4, CAMBIAR = 2, SIN_CAMBIO = 0xffffffff, DIFERIDO = 3;
        const int NO_ESTA = 1060, BYTES = 8192; // el tope de QueryServiceConfigW, según Microsoft
        const string SERVICIOS = @"HKLM\SYSTEM\CurrentControlSet\Services\";
        readonly RegistroWindows registro = new RegistroWindows();

        static int Con(string nombre, uint acceso, Func<IntPtr, bool> hacer)
        {
            IntPtr m = OpenSCManagerW(null, null, CONECTAR); if (m == IntPtr.Zero) return Marshal.GetLastWin32Error();
            try
            {
                IntPtr h = OpenServiceW(m, nombre, acceso); if (h == IntPtr.Zero) return Marshal.GetLastWin32Error();
                try { return hacer(h) ? 0 : Marshal.GetLastWin32Error(); } finally { CloseServiceHandle(h); }
            }
            finally { CloseServiceHandle(m); }
        }
        // Un REG_DWORD de la clave de una plantilla: su valor, -1 si no está o -2 si no se entiende
        int Dato(string nombre, string valor)
        {
            Lectura l = registro.Valor(SERVICIOS + nombre, valor);
            if (l.Estado == 0) return -1;
            return l.Estado == 1 && l.Tipo == 4 && l.Datos.Length == 8 ? BitConverter.ToInt32(Texto.Bytes(l.Datos), 0) : -2;
        }
        int PonerDato(string nombre, string valor, int n) { return registro.Escribir(SERVICIOS + nombre, valor, 4, Texto.Hex(BitConverter.GetBytes(n))); }

        public Servicio Servicio(string nombre)
        {
            Servicio s = new Servicio(); int tipo = 0, marca = 0; IntPtr b = Marshal.AllocHGlobal(BYTES);
            try
            {
                s.Codigo = Con(nombre, LEER, delegate(IntPtr h)
                {
                    uint hace; uint[] e = new uint[7];
                    if (!QueryServiceConfigW(h, b, BYTES, out hace) || !QueryServiceStatus(h, e)) return false;
                    tipo = Marshal.ReadInt32(b); s.Inicio = Marshal.ReadInt32(b, 4); s.Corre = e[1] != 1;
                    // Un controlador no tiene esa marca
                    return (tipo & 0x30) == 0 || QueryServiceConfig2W(h, DIFERIDO, ref marca, 4, out hace);
                });
            }
            finally { Marshal.FreeHGlobal(b); }
            s.Estado = s.Codigo == 0 ? 1 : s.Codigo == NO_ESTA ? 0 : -1;
            if (s.Estado != 1) return s;
            s.Retrasado = marca != 0;
            s.Clase = (tipo & 0x30) == 0 ? "controlador" : (tipo & 0x80) != 0 ? "instancia" : (tipo & 0x40) != 0 ? "plantilla" : "servicio";
            if (s.Clase == "plantilla")
            {
                // Microsoft indica leerla y cambiarla en el registro
                int d = Dato(nombre, "DelayedAutostart"); s.Inicio = Dato(nombre, "Start"); s.Retrasado = d > 0;
                if (s.Inicio < 0 || d == -2) { s.Estado = -1; s.Codigo = 13; }
            }
            return s;
        }
        public int PonerInicio(string nombre, bool plantilla, int inicio)
        {
            if (plantilla) return PonerDato(nombre, "Start", inicio);
            return Con(nombre, CAMBIAR, delegate(IntPtr h) { return ChangeServiceConfigW(h, SIN_CAMBIO, (uint)inicio, SIN_CAMBIO, null, null, IntPtr.Zero, null, null, null, null); });
        }
        public int PonerRetraso(string nombre, bool plantilla, bool si)
        {
            int v = si ? 1 : 0;
            if (plantilla) return PonerDato(nombre, "DelayedAutostart", v);
            return Con(nombre, CAMBIAR, delegate(IntPtr h) { return ChangeServiceConfig2W(h, DIFERIDO, ref v); });
        }

        // El Programador es un objeto COM: se lo llama por nombre, sin una biblioteca aparte
        static object Llamar(object o, string metodo, params object[] con) { return o.GetType().InvokeMember(metodo, BindingFlags.InvokeMethod, null, o, con); }
        static int Con(string ruta, Action<object> hacer)
        {
            object p = null, c = null, t = null;
            try
            {
                p = Activator.CreateInstance(Type.GetTypeFromProgID("Schedule.Service", true));
                Llamar(p, "Connect");
                int i = ruta.LastIndexOf('\\');
                c = Llamar(p, "GetFolder", i > 0 ? ruta.Substring(0, i) : "\\"); t = Llamar(c, "GetTask", ruta.Substring(i + 1));
                hacer(t); return 0;
            }
            catch (Exception e)
            {
                while (e.InnerException != null) e = e.InnerException;
                // 0x8007xxxx lleva adentro un código de Windows; lo demás se informa entero
                int n = Marshal.GetHRForException(e); return ((uint)n >> 16) == 0x8007 ? n & 0xffff : n == 0 ? -1 : n;
            }
            finally { foreach (object o in new object[] { t, c, p }) if (o != null && Marshal.IsComObject(o)) Marshal.ReleaseComObject(o); }
        }
        public Tarea Tarea(string ruta)
        {
            Tarea r = new Tarea();
            r.Codigo = Con(ruta, delegate(object t) { r.Habilitada = (bool)t.GetType().InvokeMember("Enabled", BindingFlags.GetProperty, null, t, null); });
            r.Estado = r.Codigo == 0 ? 1 : r.Codigo == 2 || r.Codigo == 3 ? 0 : -1;
            return r;
        }
        public int Habilitar(string ruta, bool si)
        {
            return Con(ruta, delegate(object t) { t.GetType().InvokeMember("Enabled", BindingFlags.SetProperty, null, t, new object[] { si }); });
        }
    }

    // ------------------------------------------------------------------ en memoria
    public partial class EquipoSimulado : IEquipo
    {
        readonly SortedDictionary<string, Servicio> servicios = new SortedDictionary<string, Servicio>(StringComparer.Ordinal);
        readonly SortedDictionary<string, bool> tareas = new SortedDictionary<string, bool>(StringComparer.Ordinal);
        readonly SortedDictionary<string, string> fallas = new SortedDictionary<string, string>(StringComparer.Ordinal);
        public Pasos Pasos = new Pasos();
        public int Escrituras;

        static string M(string s) { return Texto.Minusculas(s); }
        string Falla(string que) { string f; return fallas.TryGetValue(M(que), out f) ? f : ""; }

        // Preparar el estado. Una tarea se distingue de un servicio porque su ruta empieza con \
        public void SembrarServicio(string nombre, int inicio, bool retrasado, bool corre, string clase)
        {
            Servicio s = new Servicio(); s.Estado = 1; s.Inicio = inicio; s.Retrasado = retrasado; s.Corre = corre; s.Clase = clase; servicios[M(nombre)] = s;
        }
        public void SembrarTarea(string ruta, bool habilitada) { tareas[M(ruta)] = habilitada; }
        // falla: ilegible, acceso_denegado (al escribir), no_conserva, sin_marca (rechaza solo la marca de inicio diferido),
        // desaparece (deja de existir justo antes de escribir) o null
        public void Fallar(string que, string falla) { if (falla == null) fallas.Remove(M(que)); else fallas[M(que)] = falla; }
        public void Arrancar(string que) { servicios.Remove(M(que)); tareas.Remove(M(que)); fallas.Remove(M(que)); }
        public string Volcado()
        {
            List<string> l = new List<string>();
            foreach (KeyValuePair<string, Servicio> s in servicios) l.Add(s.Key + "=" + s.Value.Clase + ":" + s.Value.Inicio + (s.Value.Retrasado ? ":retrasado" : "") + (s.Value.Corre ? ":corre" : ""));
            foreach (KeyValuePair<string, bool> t in tareas) l.Add(t.Key + "=" + (t.Value ? "habilitada" : "deshabilitada"));
            l.AddRange(VolcadoPaquetes());
            foreach (KeyValuePair<string, string> f in fallas) l.Add(f.Key + "!" + f.Value);
            return string.Join("\n", l.ToArray());
        }

        public Servicio Servicio(string nombre)
        {
            Pasos.Vivo(); Servicio s;
            if (Falla(nombre) == "ilegible") { s = new Servicio(); s.Estado = -1; s.Codigo = 5; return s; }
            return servicios.TryGetValue(M(nombre), out s) ? s.Copiar() : new Servicio();
        }
        public Tarea Tarea(string ruta)
        {
            Pasos.Vivo(); Tarea t = new Tarea(); bool si;
            if (Falla(ruta) == "ilegible") { t.Estado = -1; t.Codigo = 5; }
            else if (tareas.TryGetValue(M(ruta), out si)) { t.Estado = 1; t.Habilitada = si; }
            return t;
        }
        int Escribir(string que, bool esta, Action hacer, int falta, bool marca)
        {
            Pasos.Paso("equipo:antes-de-escribir"); Escrituras++;
            string f = Falla(que);
            if (f == "acceso_denegado" || (marca && f == "sin_marca")) return 5;
            if (f == "desaparece") { servicios.Remove(M(que)); tareas.Remove(M(que)); fallas.Remove(M(que)); return falta; }
            if (!esta) return falta;
            if (f != "no_conserva") hacer();
            Pasos.Paso("equipo:escrito"); return 0;
        }
        public int PonerInicio(string nombre, bool plantilla, int inicio) { return Escribir(nombre, servicios.ContainsKey(M(nombre)), delegate { servicios[M(nombre)].Inicio = inicio; }, 1060, false); }
        public int PonerRetraso(string nombre, bool plantilla, bool si) { return Escribir(nombre, servicios.ContainsKey(M(nombre)), delegate { servicios[M(nombre)].Retrasado = si; }, 1060, true); }
        public int Habilitar(string ruta, bool si) { return Escribir(ruta, tareas.ContainsKey(M(ruta)), delegate { tareas[M(ruta)] = si; }, 2, false); }
    }
}
