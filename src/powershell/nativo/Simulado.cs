// SPDX-License-Identifier: GPL-3.0-or-later
// Registro y disco en memoria. Los usan la opción de simulación y las pruebas. C# 5.
using System;
using System.Collections.Generic;
using System.IO;

namespace OptimizerRebuild
{
    public class Corte : Exception { }

    // Cuenta cada operación que cambia algo y puede cortar el programa en cualquiera. Después del corte no
    // funciona nada más, como si el proceso hubiera muerto, hasta que se vuelve a abrir con Revivir.
    public class Pasos
    {
        public int Cuenta, CortarEn; public bool Cortado;
        public List<string> Nombres = new List<string>();
        public void Paso(string nombre) { Vivo(); Cuenta++; Nombres.Add(nombre); if (Cuenta == CortarEn) { Cortado = true; throw new Corte(); } }
        public void Vivo() { if (Cortado) throw new Corte(); }
        public void Revivir() { Cortado = false; CortarEn = 0; Cuenta = 0; Nombres.Clear(); }
    }

    public class RegistroSimulado : IRegistro
    {
        class ClaveSim
        {
            public string Ruta;
            public SortedDictionary<string, Lectura> Valores = new SortedDictionary<string, Lectura>(StringComparer.Ordinal);
            public Dictionary<string, string> Nombres = new Dictionary<string, string>(StringComparer.Ordinal);
        }
        readonly SortedDictionary<string, ClaveSim> claves = new SortedDictionary<string, ClaveSim>(StringComparer.Ordinal);
        readonly Dictionary<string, string> fallas = new Dictionary<string, string>(StringComparer.Ordinal);
        public Pasos Pasos = new Pasos();
        public int Escrituras;

        static string M(string s) { return Texto.Minusculas(s); }
        static Lectura Hay(int estado, int codigo) { Lectura l = new Lectura(); l.Estado = estado; l.Codigo = codigo; return l; }
        string Falla(string ruta) { string f; return fallas.TryGetValue(M(ruta), out f) ? f : ""; }
        static bool Debajo(string r, string madre) { return r.StartsWith(madre + "\\", StringComparison.Ordinal); }

        // falla: ilegible, ilegible_al_releer, no_conserva (como en los vectores), negada (escribir da error 5) o null
        public void Fallar(string ruta, string falla) { if (falla == null) fallas.Remove(M(ruta)); else fallas[M(ruta)] = falla; }

        // Preparar el estado, por fuera del programa que se prueba
        public void Sembrar(string ruta)
        {
            string[] p = ruta.Split('\\');
            for (int i = 1; i <= p.Length; i++)
            {
                string r = string.Join("\\", p, 0, i);
                if (!claves.ContainsKey(M(r))) { ClaveSim c = new ClaveSim(); c.Ruta = r; claves[M(r)] = c; }
            }
        }
        public void SembrarValor(string ruta, string nombre, long tipo, string datos)
        {
            Sembrar(ruta);
            Lectura l = Hay(1, 0); l.Tipo = tipo; l.Datos = datos;
            claves[M(ruta)].Valores[M(nombre)] = l; claves[M(ruta)].Nombres[M(nombre)] = nombre;
        }
        public void Arrancar(string ruta)
        {
            foreach (string r in new List<string>(claves.Keys)) if (r == M(ruta) || Debajo(r, M(ruta))) claves.Remove(r);
        }
        // Otro registro igual, sin las fallas
        public RegistroSimulado Copiar()
        {
            RegistroSimulado o = new RegistroSimulado();
            foreach (ClaveSim c in claves.Values)
            {
                o.Sembrar(c.Ruta);
                foreach (KeyValuePair<string, Lectura> v in c.Valores) o.SembrarValor(c.Ruta, c.Nombres[v.Key], v.Value.Tipo, v.Value.Datos);
            }
            return o;
        }
        public string Volcado()
        {
            List<string> l = new List<string>();
            foreach (ClaveSim c in claves.Values)
            {
                l.Add("[" + c.Ruta + "]");
                foreach (KeyValuePair<string, Lectura> v in c.Valores) l.Add(c.Nombres[v.Key] + "=" + v.Value.Tipo + ":" + v.Value.Datos);
            }
            return string.Join("\n", l.ToArray());
        }

        public Lectura Clave(string ruta)
        {
            Pasos.Vivo();
            return Falla(ruta) == "ilegible" ? Hay(-1, 5) : Hay(claves.ContainsKey(M(ruta)) ? 1 : 0, 0);
        }
        public Lectura Valor(string ruta, string nombre)
        {
            Pasos.Vivo();
            if (Falla(ruta) == "ilegible") return Hay(-1, 5);
            ClaveSim c; Lectura v;
            return claves.TryGetValue(M(ruta), out c) && c.Valores.TryGetValue(M(nombre), out v) ? v : Hay(0, 2);
        }
        void Releer(string ruta) { if (Falla(ruta) == "ilegible_al_releer") Fallar(ruta, "ilegible"); }
        public int CrearClave(string ruta)
        {
            if (claves.ContainsKey(M(ruta))) return 0;
            Pasos.Paso("registro:antes-de-crear-clave"); Escrituras++;
            if (Falla(ruta) == "negada") return 5;
            if (Falla(ruta) != "no_conserva") Sembrar(ruta);
            Pasos.Paso("registro:clave-creada"); return 0;
        }
        public int Escribir(string ruta, string nombre, long tipo, string datos)
        {
            Pasos.Paso("registro:antes-de-escribir"); Escrituras++;
            string f = Falla(ruta);
            if (f == "negada") return 5;
            if (f != "no_conserva") { if (!claves.ContainsKey(M(ruta))) return 2; SembrarValor(ruta, nombre, tipo, datos); }
            Releer(ruta); Pasos.Paso("registro:escrito"); return 0;
        }
        public int QuitarValor(string ruta, string nombre)
        {
            Pasos.Paso("registro:antes-de-quitar"); Escrituras++;
            string f = Falla(ruta); ClaveSim c;
            if (f == "negada") return 5;
            if (f != "no_conserva" && claves.TryGetValue(M(ruta), out c)) { c.Valores.Remove(M(nombre)); c.Nombres.Remove(M(nombre)); }
            Releer(ruta); Pasos.Paso("registro:quitado"); return 0;
        }
        public bool BorrarSiVacia(string ruta)
        {
            Pasos.Vivo(); ClaveSim c;
            if (!claves.TryGetValue(M(ruta), out c)) return true;
            if (c.Valores.Count > 0) return false;
            foreach (string r in claves.Keys) if (Debajo(r, M(ruta))) return false;
            Pasos.Paso("registro:antes-de-borrar-clave"); Escrituras++;
            claves.Remove(M(ruta));
            Pasos.Paso("registro:clave-borrada"); return true;
        }
    }

    public class DiscoSimulado : IDisco
    {
        readonly SortedDictionary<string, byte[]> archivos = new SortedDictionary<string, byte[]>(StringComparer.Ordinal);
        readonly SortedDictionary<string, InfoCarpeta> carpetas = new SortedDictionary<string, InfoCarpeta>(StringComparer.Ordinal);
        readonly Dictionary<string, string> bloqueos = new Dictionary<string, string>(StringComparer.Ordinal);
        public Pasos Pasos = new Pasos();
        public long Capacidad = 1L << 40;
        // Sin lugar para guardar el respaldo: 0 nunca, 1 hasta que se borre la reserva, 2 siempre
        public int SinLugar;
        public long ReservaMaxima;
        // Cambia un byte de lo que se escribe, sin avisar, como un disco que falla
        public bool Altera;
        // Los respaldo.json que llegaron a estar en el disco, en orden: las pruebas revisan todos
        public List<byte[]> Guardados = new List<byte[]>();

        static string M(string s) { return Texto.Minusculas(s); }
        static string Madre(string s) { int i = s.LastIndexOf('\\'); return i < 0 ? "" : s.Substring(0, i); }
        static string Nombre(string s) { return s.Substring(s.LastIndexOf('\\') + 1); }
        static InfoCarpeta Segura()
        {
            InfoCarpeta i = new InfoCarpeta(); i.EsCarpeta = true; i.AclProtegida = true; i.Propietario = "S-1-5-32-544";
            i.Escriben = new string[] { "S-1-5-18", "S-1-5-32-544" }; return i;
        }
        public void SembrarCarpeta(string ruta, InfoCarpeta i) { carpetas[M(ruta)] = i ?? Segura(); }
        public void SembrarArchivo(string ruta, byte[] b) { archivos[M(ruta)] = b; }
        // que: leer, listar o escribir; null saca el bloqueo
        public void Bloquear(string ruta, string que) { if (que == null) bloqueos.Remove(M(ruta)); else bloqueos[M(ruta)] = que; }
        void Permitir(string ruta, string que) { string q; if (bloqueos.TryGetValue(M(ruta), out q) && q == que) throw new UnauthorizedAccessException(ruta); }
        // Todo lo que hay, sin pasar por los bloqueos. Las carpetas terminan en barra
        public string[] Contenido()
        {
            List<string> l = new List<string>(archivos.Keys);
            foreach (string c in carpetas.Keys) l.Add(c + "\\");
            return Texto.Ordenar(l.ToArray());
        }
        public byte[] Ver(string ruta) { byte[] b; return archivos.TryGetValue(M(ruta), out b) ? b : null; }

        public InfoCarpeta Carpeta(string ruta) { Pasos.Vivo(); InfoCarpeta i; return carpetas.TryGetValue(M(ruta), out i) ? i : null; }
        public void CrearCarpetaProtegida(string ruta) { CrearCarpeta(ruta); }
        public void CrearCarpeta(string ruta)
        {
            Pasos.Paso("disco:antes-de-crear-carpeta");
            if (!carpetas.ContainsKey(M(Madre(ruta)))) throw new DirectoryNotFoundException(ruta);
            Permitir(ruta, "escribir"); carpetas[M(ruta)] = Segura();
            Pasos.Paso("disco:carpeta-creada");
        }
        static void Hijas(IEnumerable<string> todas, string madre, List<string> l) { foreach (string r in todas) if (Madre(r) == madre) l.Add(Nombre(r)); }
        public string[] Subcarpetas(string ruta)
        {
            Pasos.Vivo(); Permitir(ruta, "listar");
            List<string> l = new List<string>(); Hijas(carpetas.Keys, M(ruta), l); return Texto.Ordenar(l.ToArray());
        }
        public string[] Listar(string ruta)
        {
            List<string> l = new List<string>(Subcarpetas(ruta)); Hijas(archivos.Keys, M(ruta), l); return Texto.Ordenar(l.ToArray());
        }
        public bool EsEnlace(string ruta) { InfoCarpeta i; return carpetas.TryGetValue(M(ruta), out i) && i.EsEnlace; }
        public byte[] Leer(string ruta)
        {
            Pasos.Vivo(); Permitir(ruta, "leer"); byte[] b;
            if (!archivos.TryGetValue(M(ruta), out b)) throw new FileNotFoundException(ruta);
            return b;
        }
        long Ocupado() { long n = 0; foreach (byte[] b in archivos.Values) n += b.Length; return n; }
        void Guardar(string ruta, byte[] b)
        {
            string n = Nombre(ruta);
            Pasos.Paso("disco:antes-de-" + n);
            if (!carpetas.ContainsKey(M(Madre(ruta)))) throw new DirectoryNotFoundException(ruta);
            Permitir(ruta, "escribir"); archivos.Remove(M(ruta));
            byte[] mitad = new byte[b.Length / 2]; Array.Copy(b, mitad, mitad.Length); archivos[M(ruta)] = mitad;
            Pasos.Paso("disco:a-medias-" + n);
            if ((SinLugar != 0 && n == "respaldo.json.tmp") || Ocupado() - mitad.Length + b.Length > Capacidad) throw new IOException("ENOSPC");
            if (Altera && b.Length > 0) b[b.Length / 2] ^= 1;
            archivos[M(ruta)] = b;
            Pasos.Paso("disco:escrito-" + n);
        }
        public void Escribir(string ruta, byte[] datos) { Guardar(ruta, (byte[])datos.Clone()); }
        public void Reservar(string ruta, long bytes) { ReservaMaxima = Math.Max(ReservaMaxima, bytes); Guardar(ruta, new byte[bytes]); }
        public void Reemplazar(string de, string a)
        {
            Pasos.Paso("disco:antes-de-reemplazar"); Permitir(a, "escribir");
            byte[] b = archivos[M(de)]; archivos.Remove(M(de)); archivos[M(a)] = b; Guardados.Add(b);
            Pasos.Paso("disco:reemplazado");
        }
        public void Borrar(string ruta)
        {
            Pasos.Vivo();
            if (!archivos.ContainsKey(M(ruta))) return;
            Pasos.Paso("disco:antes-de-borrar-" + Nombre(ruta)); Permitir(ruta, "escribir"); archivos.Remove(M(ruta));
            if (Nombre(ruta) == "reserva.bin" && SinLugar == 1) SinLugar = 0;
            Pasos.Paso("disco:borrado-" + Nombre(ruta));
        }
        public void BorrarCarpetaVacia(string ruta)
        {
            Pasos.Paso("disco:antes-de-borrar-carpeta");
            if (Listar(ruta).Length > 0) throw new IOException(ruta);
            carpetas.Remove(M(ruta));
            Pasos.Paso("disco:carpeta-borrada");
        }
        public long Libre(string ruta) { Pasos.Vivo(); return Capacidad - Ocupado(); }
    }
}
