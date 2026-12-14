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
CLASES = ['comun', 'atomo', 'lote', 'agrupacion', 'respaldo', 'ediciones', 'textos', 'proyectos']
CONDICIONALES = {'if', 'then', 'else', 'not', 'anyOf', 'oneOf', 'allOf', 'contains', 'dependentSchemas'}


class Esquemas:
    def __init__(self, directorio=DIR_ESQUEMAS):
        self.docs = {}
        for c in CLASES:
            self.docs[c], _ = canonico.leer(os.path.join(directorio, f'{c}.schema.json'))
        recursos = [(d['$id'], Resource(contents=d, specification=DRAFT202012)) for d in self.docs.values()]
        self.registro = Registry().with_resources(recursos)
        self.validadores = {c: Draft202012Validator(d, registry=self.registro) for c, d in self.docs.items()}
        self.regla_de = {}   # id(subesquema) -> regla
        self.reglas = {}     # regla -> (clase, comentario)
        for c, d in self.docs.items():
            self._mapear(c, d, None)

    def _mapear(self, clase, nodo, heredada):
        if isinstance(nodo, dict):
            propia = nodo.get('x-regla')
            if propia:
                previo = self.reglas.get(propia)
                if previo is None or not previo[1]:
                    self.reglas[propia] = (clase, nodo.get('$comment', ''))
            regla = propia or heredada
            self.regla_de[id(nodo)] = regla
            for v in nodo.values():
                self._mapear(clase, v, regla)
        elif isinstance(nodo, list):
            for v in nodo:
                self._mapear(clase, v, heredada)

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

    def cobertura_descripciones(self):
        """(total, sin_descripcion[]) de campos: cada entrada de 'properties' fuera de ramas
        condicionales, cada entrada de $defs y la raíz de cada esquema."""
        total, faltan = 0, []

        def campo(c, ruta, nodo):
            nonlocal total
            total += 1
            if not (isinstance(nodo, dict) and isinstance(nodo.get('description'), str) and nodo['description'].strip()):
                faltan.append(f'{c}:{ruta}')

        def recorrer(c, nodo, ruta):
            if isinstance(nodo, dict):
                for k, v in nodo.items():
                    if k in CONDICIONALES:
                        continue
                    if k in ('properties', '$defs') and isinstance(v, dict):
                        for nombre, sub in v.items():
                            campo(c, f'{ruta}/{k}/{nombre}', sub)
                            recorrer(c, sub, f'{ruta}/{k}/{nombre}')
                    else:
                        recorrer(c, v, f'{ruta}/{k}')
            elif isinstance(nodo, list):
                for i, v in enumerate(nodo):
                    recorrer(c, v, f'{ruta}/{i}')

        for c, d in self.docs.items():
            campo(c, '', d)
            recorrer(c, d, '')
        return total, faltan

    def enum_tipos(self):
        return list(self.docs['comun']['$defs']['tipo_atomo']['enum'])

    def versiones(self):
        return {c: d.get('x-version') for c, d in self.docs.items()}
