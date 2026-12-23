"""Carga de esquemas, validación por esquema con id de regla, y métricas de los esquemas.

Cada error de esquema se atribuye a una regla: la anotación x-regla del subesquema donde falló la
palabra clave o, si no tiene, la del ancestro más cercano dentro del mismo archivo de esquema.
"""
import os

from jsonschema import Draft202012Validator
from referencing import Registry, Resource
from referencing.jsonschema import DRAFT202012

if __package__ in (None, ''):
    from contrato import canonico
else:
    from . import canonico

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DIR_ESQUEMAS = os.path.join(RAIZ, 'catalogo', 'esquema')
CLASES = ['comun', 'atomo', 'lote', 'agrupacion', 'ajustes', 'respaldo', 'ediciones', 'textos', 'proyectos', 'manifiesto']
CONDICIONALES = {'if', 'then', 'else', 'not', 'anyOf', 'oneOf', 'allOf', 'contains', 'dependentSchemas'}


class Esquemas:
    """La anotación x-estado dice qué se congela (ADR 0008): la raíz de cada esquema es candidato o
    congelado y las partes provisional quedan afuera. Se hereda hacia abajo, igual que x-regla."""

    def __init__(self, directorio=DIR_ESQUEMAS):
        self.docs = {}
        for c in CLASES:
            self.docs[c], _ = canonico.leer(os.path.join(directorio, f'{c}.schema.json'))
        recursos = [(d['$id'], Resource(contents=d, specification=DRAFT202012)) for d in self.docs.values()]
        self.registro = Registry().with_resources(recursos)
        self.validadores = {c: Draft202012Validator(d, registry=self.registro) for c, d in self.docs.items()}
        self.regla_de = {}   # id(subesquema) -> regla
        self.reglas = {}     # regla -> (clase, comentario)
        self.estado_regla = {}  # regla -> estado; provisional solo si lo es en todos los lugares
        for c, d in self.docs.items():
            self._mapear(c, d, None, None)

    def _mapear(self, clase, nodo, heredada, estado):
        if isinstance(nodo, dict):
            propia = nodo.get('x-regla')
            estado = nodo.get('x-estado', estado)
            if propia and self.estado_regla.get(propia, 'provisional') == 'provisional':
                self.estado_regla[propia] = estado
            if propia:
                previo = self.reglas.get(propia)
                if previo is None or not previo[1]:
                    self.reglas[propia] = (clase, nodo.get('$comment', ''))
            regla = propia or heredada
            self.regla_de[id(nodo)] = regla
            for v in nodo.values():
                self._mapear(clase, v, regla, estado)
        elif isinstance(nodo, list):
            for v in nodo:
                self._mapear(clase, v, heredada, estado)

    def metaerrores(self):
        """Errores de cada esquema contra el metaesquema 2020-12."""
        salida = []
        for c, d in self.docs.items():
            for e in Draft202012Validator(Draft202012Validator.META_SCHEMA).iter_errors(d):
                salida.append(f'{c}: {e.message}')
        return salida

    def validar(self, clase, doc):
        """Lista ordenada de (regla, ruta_json, mensaje)."""
        salida = []
        for e in self.validadores[clase].iter_errors(doc):
            regla = self.regla_de.get(id(e.schema)) or f'SIN-REGLA:{e.validator}'
            ruta = '/' + '/'.join(str(p) for p in e.absolute_path)
            salida.append((regla, ruta, e.message[:300]))
        return sorted(set(salida))

    def entrada_conocida(self, entrada):
        """True si una entrada de respaldo no trae nada que este contrato no conozca."""
        v = Draft202012Validator({'$ref': self.docs['respaldo']['$id'] + '#/$defs/entrada'}, registry=self.registro)
        return v.is_valid(entrada)

    def cobertura_descripciones(self):
        """(total, sin_descripcion[], provisionales) de campos: cada entrada de 'properties' fuera de
        ramas condicionales, cada entrada de $defs y la raíz de cada esquema."""
        total, faltan, provisionales = 0, [], 0

        def campo(c, ruta, nodo, estado):
            nonlocal total, provisionales
            total += 1
            provisionales += estado == 'provisional'
            if not (isinstance(nodo, dict) and isinstance(nodo.get('description'), str) and nodo['description'].strip()):
                faltan.append(f'{c}:{ruta}')

        def recorrer(c, nodo, ruta, estado):
            if isinstance(nodo, dict):
                estado = nodo.get('x-estado', estado)
                for k, v in nodo.items():
                    if k in CONDICIONALES:
                        continue
                    if k in ('properties', '$defs') and isinstance(v, dict):
                        for nombre, sub in v.items():
                            campo(c, f'{ruta}/{k}/{nombre}', sub, sub.get('x-estado', estado))
                            recorrer(c, sub, f'{ruta}/{k}/{nombre}', estado)
                    else:
                        recorrer(c, v, f'{ruta}/{k}', estado)
            elif isinstance(nodo, list):
                for i, v in enumerate(nodo):
                    recorrer(c, v, f'{ruta}/{i}', estado)

        for c, d in self.docs.items():
            campo(c, '', d, d.get('x-estado'))
            recorrer(c, d, '', None)
        return total, faltan, provisionales

    def enum_tipos(self):
        return list(self.docs['comun']['$defs']['tipo_atomo']['enum'])

    def tipos_provisionales(self):
        """Tipos de átomo que todavía no se congelan: x-estado de reglas_<tipo> (D-05)."""
        defs = self.docs['atomo']['$defs']
        return {t for t in self.enum_tipos() if defs[f'reglas_{t}'].get('x-estado') == 'provisional'}

    def acciones_provisionales(self):
        """{(tipo, accion)} marcadas provisional dentro de un tipo que se congela (D-09)."""
        salida = set()
        for t in set(self.enum_tipos()) - self.tipos_provisionales():
            for regla in self.docs['atomo']['$defs'][f'reglas_{t}']['allOf']:
                for rama in regla.get('properties', {}).get('accion', {}).get('anyOf', []):
                    if rama.get('x-estado') == 'provisional':
                        salida.add((t, rama['const']))
        return salida

    def es_provisional(self, tipo, accion):
        return tipo in self.tipos_provisionales() or (tipo, accion) in self.acciones_provisionales()

    def estados(self):
        return {c: d.get('x-estado') for c, d in self.docs.items()}

    def errores_de_estado(self):
        """x-estado fuera de lugar: la raíz es candidato o congelado; adentro solo se marca provisional."""
        salida = []

        def ver(c, nodo, ruta):
            if isinstance(nodo, dict):
                e = nodo.get('x-estado')
                if ruta == '' and e not in ('candidato', 'congelado') or ruta != '' and e not in (None, 'provisional'):
                    salida.append(f'{c}:{ruta or "/"}: x-estado {e}')
                for k, v in nodo.items():
                    ver(c, v, f'{ruta}/{k}')
            elif isinstance(nodo, list):
                for i, v in enumerate(nodo):
                    ver(c, v, f'{ruta}/{i}')
        for c, d in self.docs.items():
            ver(c, d, '')
        return salida

    def versiones(self):
        return {c: d.get('x-version') for c, d in self.docs.items()}
