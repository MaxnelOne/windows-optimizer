// SPDX-License-Identifier: GPL-3.0-or-later
// JSON y esquemas, iguales en Windows PowerShell 5.1 y en PowerShell 7. C# 5: lo compila Add-Type.
//
// No se usa ConvertFrom-Json porque cambia entre versiones: 5.1 da $null con un archivo vacío y con el
// texto null, 7 convierte fechas, y ninguno admite una propiedad sin nombre.
using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;

namespace OptimizerRebuild
{
    // El texto no es un JSON completo: un archivo así está "cortado" (ADR 0007)
    public class JsonIncompleto : Exception { public JsonIncompleto(string m) : base(m) { } }

    public static class Texto
    {
        // A-Z a a-z y nada más: no depende del idioma
        public static string Minusculas(string s)
        {
            char[] c = s.ToCharArray();
            for (int i = 0; i < c.Length; i++) if (c[i] >= 'A' && c[i] <= 'Z') c[i] = (char)(c[i] + 32);
            return new string(c);
        }
        public static bool Iguales(string a, string b) { return string.Equals(a, b, StringComparison.Ordinal); }
        public static string[] Ordenar(string[] a) { string[] r = (string[])a.Clone(); Array.Sort(r, StringComparer.Ordinal); return r; }
        public static int Comparar(string a, string b) { return string.CompareOrdinal(a, b); }
        public static string Hex(byte[] b)
        {
            StringBuilder s = new StringBuilder(b.Length * 2);
            foreach (byte x in b) s.Append(x.ToString("x2", CultureInfo.InvariantCulture));
            return s.ToString();
        }
        public static byte[] Bytes(string hex)
        {
            byte[] r = new byte[hex.Length / 2];
            for (int i = 0; i < r.Length; i++) r[i] = byte.Parse(hex.Substring(i * 2, 2), NumberStyles.HexNumber, CultureInfo.InvariantCulture);
            return r;
        }
        public static string Sha256(byte[] b)
        {
            using (System.Security.Cryptography.SHA256 h = System.Security.Cryptography.SHA256.Create()) return Hex(h.ComputeHash(b));
        }
    }

    // Objetos: Dictionary<string, object> que distingue mayúsculas. Arreglos: object[]. Enteros: long.
    public static class Json
    {
        const int MaxProfundidad = 256;

        public static object Leer(string t)
        {
            int i = 0;
            object r = Valor(t, ref i, 0);
            Espacios(t, ref i);
            if (i != t.Length) throw Mal(i);
            return r;
        }
        static Exception Mal(int i) { return new JsonIncompleto("JSON:" + i.ToString(CultureInfo.InvariantCulture)); }
        static void Espacios(string t, ref int i) { while (i < t.Length && (t[i] == ' ' || t[i] == '\t' || t[i] == '\n' || t[i] == '\r')) i++; }
        static object Valor(string t, ref int i, int nivel)
        {
            if (nivel > MaxProfundidad) throw new NotSupportedException("JSON:256");
            Espacios(t, ref i);
            if (i >= t.Length) throw Mal(i);
            char c = t[i];
            if (c == '{')
            {
                Dictionary<string, object> d = new Dictionary<string, object>(StringComparer.Ordinal);
                i++; Espacios(t, ref i);
                if (i < t.Length && t[i] == '}') { i++; return d; }
                while (true)
                {
                    Espacios(t, ref i);
                    if (i >= t.Length || t[i] != '"') throw Mal(i);
                    string k = Cadena(t, ref i);
                    Espacios(t, ref i);
                    if (i >= t.Length || t[i] != ':') throw Mal(i);
                    i++;
                    d[k] = Valor(t, ref i, nivel + 1);
                    Espacios(t, ref i);
                    if (i >= t.Length) throw Mal(i);
                    if (t[i] == ',') { i++; continue; }
                    if (t[i] == '}') { i++; return d; }
                    throw Mal(i);
                }
            }
            if (c == '[')
            {
                List<object> l = new List<object>();
                i++; Espacios(t, ref i);
                if (i < t.Length && t[i] == ']') { i++; return l.ToArray(); }
                while (true)
                {
                    l.Add(Valor(t, ref i, nivel + 1));
                    Espacios(t, ref i);
                    if (i >= t.Length) throw Mal(i);
                    if (t[i] == ',') { i++; continue; }
                    if (t[i] == ']') { i++; return l.ToArray(); }
                    throw Mal(i);
                }
            }
            if (c == '"') return Cadena(t, ref i);
            if (Palabra(t, ref i, "true")) return true;
            if (Palabra(t, ref i, "false")) return false;
            if (Palabra(t, ref i, "null")) return null;
            return Numero(t, ref i);
        }
        static bool Palabra(string t, ref int i, string p)
        {
            if (string.CompareOrdinal(t, i, p, 0, p.Length) != 0) return false;
            i += p.Length; return true;
        }
        static readonly Regex ReNumero = new Regex(@"\G-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?", RegexOptions.CultureInvariant);
        static object Numero(string t, ref int i)
        {
            Match m = ReNumero.Match(t, i);
            if (!m.Success) throw Mal(i);
            i += m.Length;
            long n; decimal d;
            if (!m.Groups[2].Success && !m.Groups[3].Success)
            {
                if (long.TryParse(m.Value, NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture, out n)) return n;
                if (decimal.TryParse(m.Value, NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture, out d)) return d;
            }
            return double.Parse(m.Value, NumberStyles.Float, CultureInfo.InvariantCulture);
        }
        static string Cadena(string t, ref int i)
        {
            StringBuilder b = new StringBuilder();
            for (i++; i < t.Length; i++)
            {
                char c = t[i];
                if (c == '"') { i++; return b.ToString(); }
                if (c < ' ') throw Mal(i);
                if (c != '\\') { b.Append(c); continue; }
                if (++i >= t.Length) break;
                switch (t[i])
                {
                    case '"': b.Append('"'); break;
                    case '\\': b.Append('\\'); break;
                    case '/': b.Append('/'); break;
                    case 'b': b.Append('\b'); break;
                    case 'f': b.Append('\f'); break;
                    case 'n': b.Append('\n'); break;
                    case 'r': b.Append('\r'); break;
                    case 't': b.Append('\t'); break;
                    case 'u':
                        int u;
                        if (i + 4 >= t.Length || !int.TryParse(t.Substring(i + 1, 4), NumberStyles.AllowHexSpecifier, CultureInfo.InvariantCulture, out u)) throw Mal(i);
                        b.Append((char)u); i += 4; break;
                    default: throw Mal(i);
                }
            }
            throw Mal(i);
        }

        // PowerShell a veces envuelve un valor en PSObject, que acá no se conoce
        static object Pelar(object o)
        {
            while (o != null && o.GetType().FullName == "System.Management.Automation.PSObject")
                o = o.GetType().GetProperty("BaseObject").GetValue(o, null);
            return o;
        }
        // Forma canónica de archivo (ADR 0003): claves ordenadas, 2 espacios, LF y salto final
        public static string Archivo(object o) { StringBuilder b = new StringBuilder(); Escribir(b, o, 2, 0); b.Append('\n'); return b.ToString(); }
        public static string Compacto(object o) { StringBuilder b = new StringBuilder(); Escribir(b, o, -1, 0); return b.ToString(); }
        public static bool Iguales(object a, object b) { return Texto.Iguales(Compacto(a), Compacto(b)); }
        public static object Copiar(object o) { return Leer(Compacto(o)); }

        static void Salto(StringBuilder b, int s, int n) { if (s >= 0) { b.Append('\n'); b.Append(' ', s * n); } }
        static void Escribir(StringBuilder b, object o, int s, int n)
        {
            if (n > MaxProfundidad) throw new NotSupportedException("JSON:256");
            o = Pelar(o);
            if (o == null) { b.Append("null"); return; }
            string t = o as string;
            if (t != null) { Comillas(b, t); return; }
            if (o is bool) { b.Append((bool)o ? "true" : "false"); return; }
            if (o is int || o is long || o is uint || o is short || o is ushort || o is byte || o is sbyte || o is ulong || o is decimal)
            { b.Append(((IFormattable)o).ToString(null, CultureInfo.InvariantCulture)); return; }
            if (o is double) { b.Append(((double)o).ToString("R", CultureInfo.InvariantCulture)); return; }
            IDictionary d = o as IDictionary;
            bool primero = true;
            if (d != null)
            {
                List<string> claves = new List<string>();
                foreach (object k in d.Keys) claves.Add((string)Pelar(k));
                claves.Sort(StringComparer.Ordinal);
                b.Append('{');
                foreach (string k in claves)
                {
                    if (!primero) b.Append(',');
                    primero = false; Salto(b, s, n + 1); Comillas(b, k); b.Append(s >= 0 ? ": " : ":"); Escribir(b, d[k], s, n + 1);
                }
                if (!primero) Salto(b, s, n);
                b.Append('}'); return;
            }
            IEnumerable e = o as IEnumerable;
            if (e == null) throw new ArgumentException(o.GetType().FullName);
            b.Append('[');
            foreach (object x in e) { if (!primero) b.Append(','); primero = false; Salto(b, s, n + 1); Escribir(b, x, s, n + 1); }
            if (!primero) Salto(b, s, n);
            b.Append(']');
        }
        static void Comillas(StringBuilder b, string t)
        {
            b.Append('"');
            for (int i = 0; i < t.Length; i++)
            {
                char c = t[i];
                switch (c)
                {
                    case '"': b.Append("\\\""); break;
                    case '\\': b.Append("\\\\"); break;
                    case '\n': b.Append("\\n"); break;
                    case '\r': b.Append("\\r"); break;
                    case '\t': b.Append("\\t"); break;
                    case '\b': b.Append("\\b"); break;
                    case '\f': b.Append("\\f"); break;
                    default:
                        // Un sustituto suelto no se puede guardar en UTF-8: se escribe escapado
                        bool suelto = char.IsSurrogate(c) && !(char.IsHighSurrogate(c) && i + 1 < t.Length && char.IsLowSurrogate(t[i + 1]))
                            && !(char.IsLowSurrogate(c) && i > 0 && char.IsHighSurrogate(t[i - 1]));
                        if (c < ' ' || suelto) b.Append("\\u").Append(((int)c).ToString("x4", CultureInfo.InvariantCulture));
                        else b.Append(c);
                        break;
                }
            }
            b.Append('"');
        }
    }

    public class ErrorEsquema
    {
        public string Regla, Palabra;
        public string[] Ruta;
        public string RutaTexto { get { return "/" + string.Join("/", Ruta); } }
    }

    // Lo que usan los esquemas del contrato de JSON Schema 2020-12. Una palabra que no está acá hace
    // fallar la carga: es preferible a dar por bueno algo que no se comprobó.
    public class Esquemas
    {
        static readonly HashSet<string> Conocidas = new HashSet<string>(new string[] {
            "$schema", "$id", "$comment", "$defs", "$ref", "title", "description", "type", "const", "enum", "properties", "required",
            "additionalProperties", "propertyNames", "items", "contains", "minItems", "maxItems", "uniqueItems", "minimum", "maximum",
            "minLength", "maxLength", "pattern", "allOf", "anyOf", "oneOf", "not", "if", "then", "else", "dependentRequired" });
        readonly Dictionary<string, Dictionary<string, object>> docs = new Dictionary<string, Dictionary<string, object>>(StringComparer.Ordinal);
        readonly Dictionary<object, string> regla = new Dictionary<object, string>();
        readonly Dictionary<object, string> archivoDe = new Dictionary<object, string>();
        readonly Dictionary<string, Regex> patrones = new Dictionary<string, Regex>(StringComparer.Ordinal);

        // nombre: como lo nombran los $ref, por ejemplo comun.schema.json
        public void Agregar(string nombre, object doc)
        {
            Dictionary<string, object> d = (Dictionary<string, object>)doc;
            docs[nombre] = d;
            Mapear(nombre, d, null);
        }
        void Mapear(string archivo, object nodo, string heredada)
        {
            Dictionary<string, object> d = nodo as Dictionary<string, object>;
            if (d == null) return;
            object r;
            if (d.TryGetValue("x-regla", out r)) heredada = (string)r;
            regla[d] = heredada; archivoDe[d] = archivo;
            foreach (KeyValuePair<string, object> p in d)
            {
                if (p.Key.StartsWith("x-", StringComparison.Ordinal)) continue;
                if (!Conocidas.Contains(p.Key)) throw new NotSupportedException(archivo + ":" + p.Key);
                if (p.Key == "properties" || p.Key == "$defs")
                    foreach (object v in ((Dictionary<string, object>)p.Value).Values) Mapear(archivo, v, heredada);
                else if (p.Key == "allOf" || p.Key == "anyOf" || p.Key == "oneOf")
                    foreach (object v in (object[])p.Value) Mapear(archivo, v, heredada);
                else if (p.Key != "const" && p.Key != "enum" && p.Key != "dependentRequired") Mapear(archivo, p.Value, heredada);
            }
        }
        // referencia: "atomo.schema.json" o "respaldo.schema.json#/$defs/entrada"
        public ErrorEsquema[] Validar(string referencia, object doc)
        {
            List<ErrorEsquema> e = new List<ErrorEsquema>();
            Ver(Resolver(null, referencia), doc, new List<string>(), e);
            return e.ToArray();
        }
        Dictionary<string, object> Resolver(string desde, string r)
        {
            int i = r.IndexOf('#');
            string archivo = i < 0 ? r : r.Substring(0, i);
            if (archivo.Length == 0) archivo = desde;
            Dictionary<string, object> d = docs[archivo];
            if (i >= 0 && i + 1 < r.Length) foreach (string p in r.Substring(i + 2).Split('/')) d = (Dictionary<string, object>)d[p];
            return d;
        }
        bool Vale(object esquema, object x) { List<ErrorEsquema> e = new List<ErrorEsquema>(); Ver(esquema, x, new List<string>(), e); return e.Count == 0; }

        static bool EsNumero(object x) { return x is long || x is int || x is double || x is decimal; }
        static bool EsEntero(object x) { return x is long || x is int || x is decimal || (x is double && Math.Floor((double)x) == (double)x); }
        static bool EsTipo(string t, object x)
        {
            switch (t)
            {
                case "object": return x is Dictionary<string, object>;
                case "array": return x is object[];
                case "string": return x is string;
                case "boolean": return x is bool;
                case "null": return x == null;
                case "integer": return EsEntero(x);
                case "number": return EsNumero(x);
                default: throw new NotSupportedException(t);
            }
        }
        static bool Igual(object a, object b) { return Json.Iguales(a, b); }
        static int Puntos(string s) { int n = 0; for (int i = 0; i < s.Length; i++) if (!(char.IsLowSurrogate(s[i]) && i > 0 && char.IsHighSurrogate(s[i - 1]))) n++; return n; }

        void Ver(object esquema, object x, List<string> ruta, List<ErrorEsquema> errores)
        {
            if (esquema is bool) { if (!(bool)esquema) Anotar(null, "false", ruta, errores); return; }
            Dictionary<string, object> s = (Dictionary<string, object>)esquema;
            Dictionary<string, object> o = x as Dictionary<string, object>;
            object[] a = x as object[];
            string t = x as string;
            foreach (KeyValuePair<string, object> p in s)
            {
                bool mal = false;
                switch (p.Key)
                {
                    case "$ref": Ver(Resolver(archivoDe[s], (string)p.Value), x, ruta, errores); break;
                    case "type":
                        if (p.Value is string) mal = !EsTipo((string)p.Value, x);
                        else { mal = true; foreach (object v in (object[])p.Value) if (EsTipo((string)v, x)) mal = false; }
                        break;
                    case "const": mal = !Igual(p.Value, x); break;
                    case "enum": mal = true; foreach (object v in (object[])p.Value) if (Igual(v, x)) { mal = false; break; } break;
                    case "properties":
                        if (o != null) foreach (KeyValuePair<string, object> q in (Dictionary<string, object>)p.Value)
                            {
                                object v;
                                if (!o.TryGetValue(q.Key, out v)) continue;
                                ruta.Add(q.Key); Ver(q.Value, v, ruta, errores); ruta.RemoveAt(ruta.Count - 1);
                            }
                        break;
                    case "required": if (o != null) foreach (object k in (object[])p.Value) if (!o.ContainsKey((string)k)) mal = true; break;
                    case "additionalProperties":
                        if (o == null) break;
                        object props; Dictionary<string, object> dp = s.TryGetValue("properties", out props) ? (Dictionary<string, object>)props : null;
                        foreach (KeyValuePair<string, object> q in o)
                        {
                            if (dp != null && dp.ContainsKey(q.Key)) continue;
                            if (p.Value is bool) { if (!(bool)p.Value) mal = true; continue; }
                            ruta.Add(q.Key); Ver(p.Value, q.Value, ruta, errores); ruta.RemoveAt(ruta.Count - 1);
                        }
                        break;
                    case "propertyNames": if (o != null) foreach (string k in o.Keys) Ver(p.Value, k, ruta, errores); break;
                    case "items":
                        if (a != null) for (int i = 0; i < a.Length; i++)
                            { ruta.Add(i.ToString(CultureInfo.InvariantCulture)); Ver(p.Value, a[i], ruta, errores); ruta.RemoveAt(ruta.Count - 1); }
                        break;
                    case "contains": if (a != null) { mal = true; foreach (object v in a) if (Vale(p.Value, v)) { mal = false; break; } } break;
                    case "minItems": mal = a != null && a.Length < Convert.ToInt64(p.Value); break;
                    case "maxItems": mal = a != null && a.Length > Convert.ToInt64(p.Value); break;
                    case "uniqueItems":
                        if (a != null && (bool)p.Value) { HashSet<string> h = new HashSet<string>(StringComparer.Ordinal); foreach (object v in a) if (!h.Add(Json.Compacto(v))) mal = true; }
                        break;
                    case "minimum": mal = EsNumero(x) && Convert.ToDouble(x) < Convert.ToDouble(p.Value); break;
                    case "maximum": mal = EsNumero(x) && Convert.ToDouble(x) > Convert.ToDouble(p.Value); break;
                    case "minLength": mal = t != null && Puntos(t) < Convert.ToInt64(p.Value); break;
                    case "maxLength": mal = t != null && Puntos(t) > Convert.ToInt64(p.Value); break;
                    case "pattern":
                        if (t == null) break;
                        Regex r;
                        if (!patrones.TryGetValue((string)p.Value, out r)) patrones[(string)p.Value] = r = new Regex((string)p.Value, RegexOptions.CultureInvariant);
                        mal = !r.IsMatch(t); break;
                    case "allOf": foreach (object v in (object[])p.Value) Ver(v, x, ruta, errores); break;
                    case "anyOf": mal = true; foreach (object v in (object[])p.Value) if (Vale(v, x)) { mal = false; break; } break;
                    case "oneOf": int n = 0; foreach (object v in (object[])p.Value) if (Vale(v, x)) n++; mal = n != 1; break;
                    case "not": mal = Vale(p.Value, x); break;
                    case "if":
                        object rama;
                        if (s.TryGetValue(Vale(p.Value, x) ? "then" : "else", out rama)) Ver(rama, x, ruta, errores);
                        break;
                    case "dependentRequired":
                        if (o != null) foreach (KeyValuePair<string, object> q in (Dictionary<string, object>)p.Value)
                                if (o.ContainsKey(q.Key)) foreach (object k in (object[])q.Value) if (!o.ContainsKey((string)k)) mal = true;
                        break;
                }
                if (mal) Anotar(s, p.Key, ruta, errores);
            }
        }
        void Anotar(Dictionary<string, object> s, string palabra, List<string> ruta, List<ErrorEsquema> errores)
        {
            ErrorEsquema e = new ErrorEsquema();
            e.Regla = s == null ? null : regla[s]; e.Palabra = palabra; e.Ruta = ruta.ToArray();
            errores.Add(e);
        }
    }
}
