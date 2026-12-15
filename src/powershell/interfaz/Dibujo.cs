// SPDX-License-Identifier: GPL-3.0-or-later
// Escribe un renglón de la consola celda por celda. La escritura común reserva dos celdas para letras como
// á, é y ó con algunas fuentes de la consola clásica, y corre las columnas. C# 5: lo compila Add-Type.
using System;
using System.IO;
using System.Runtime.InteropServices;

namespace OptimizerRebuild {
    public static class Dibujo {
        [StructLayout(LayoutKind.Sequential)] struct Punto { public short X, Y; }
        [StructLayout(LayoutKind.Sequential)] struct Zona { public short Izquierda, Arriba, Derecha, Abajo; }
        [StructLayout(LayoutKind.Sequential)] struct Celda { public ushort Letra, Atributos; }
        [StructLayout(LayoutKind.Sequential)] struct Datos { public Punto Tamano, Cursor; public ushort Atributos; public Zona Ventana; public Punto Maximo; }
        [DllImport("kernel32.dll")] static extern IntPtr GetStdHandle(int cual);
        [DllImport("kernel32.dll")] static extern bool GetConsoleScreenBufferInfo(IntPtr consola, out Datos datos);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern bool WriteConsoleOutputW(IntPtr consola, Celda[] celdas, Punto tamano, Punto desde, ref Zona zona);

        // Los colores que tiene ahora la consola: la letra en los 4 bits bajos y el fondo en los 4 siguientes
        public static int Colores() {
            Datos d; if (!GetConsoleScreenBufferInfo(GetStdHandle(-11), out d)) throw new IOException();
            return d.Atributos & 0xFF;
        }
        public static void Renglon(int fila, string texto, int colores) {
            if (texto.Length == 0) return;
            Celda[] celdas = new Celda[texto.Length];
            for (int i = 0; i < celdas.Length; i++) { celdas[i].Letra = texto[i]; celdas[i].Atributos = (ushort)colores; }
            Punto tamano = new Punto(); tamano.X = (short)texto.Length; tamano.Y = 1;
            Zona zona = new Zona(); zona.Arriba = zona.Abajo = (short)fila; zona.Derecha = (short)(texto.Length - 1);
            if (!WriteConsoleOutputW(GetStdHandle(-11), celdas, tamano, new Punto(), ref zona)) throw new IOException();
        }
    }
}
