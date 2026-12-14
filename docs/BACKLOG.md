# Backlog

> Dueño de este archivo: **sesión orquestadora**. Es la única fuente del estado del proyecto. Las sesiones no lo editan: reportan, y la orquestadora lo actualiza.

Estados: `pendiente` · `en curso` · `en revisión` · `hecha` · `bloqueada`.
Requisitos citados: ver [REQUISITOS](REQUISITOS.md). Etapas: ver [PLAN](PLAN.md).

## Etapa 0 · Fundaciones

| Id | Tarea | Dueño | Depende de | Estado | Criterio de terminado |
|---|---|---|---|---|---|
| T-001 | Contrato v1 borrador (fase A1): arquitectura, esquemas (átomo, agrupación, respaldo, textos, ediciones), ADRs, ejemplos, validador | A | — | en curso | Ejemplos válidos 100% pasan; inválidos 100% fallan por el motivo esperado; cada campo con descripción; ≥1 ejemplo por tipo de átomo; claves de texto y recursos `es` según RF-08 |
| T-002 | Auditoría de licencias de las 15 fuentes | E | — | en curso | 15/15 con SPDX, SHA y URL permanente; cada obligación citada; reglas para el catálogo escritas |
| T-003 | Revisión del contrato por consumidores (PS 5.1 y C# `System.Text.Json`) | R | T-001 | pendiente | Informe en `docs/revisiones/T-003.md`; cada hallazgo con severidad y propuesta; se prueba cargar los ejemplos desde PS 5.1 y desde un programa C# mínimo |
| T-004 | Aplicar la revisión y congelar el contrato v1.0.0 | A | T-003, T-002 | pendiente | 0 hallazgos bloqueantes abiertos; reglas de licencias incorporadas; esquemas marcados como congelados |

## Etapa 1 · Rebanada vertical 1: registro HKCU

| Id | Tarea | Dueño | Depende de | Estado | Criterio de terminado |
|---|---|---|---|---|---|
| T-005 | Lock de fuentes (`fuentes/fuentes.lock.json`) y clonado reproducible de los 15 repos | A | T-004 | pendiente | 15/15 con URL y SHA; el script clona exactamente esos commits; dos corridas, mismo resultado |
| T-006 | Extracción de átomos de registro HKCU de 2–3 fuentes, con textos `es` | A | T-005 | pendiente | 10–30 átomos; 0 inválidos; cobertura por fuente informada; dos corridas con el mismo hash |
| T-007 | Vectores compartidos para los átomos de T-006 | A | T-006 | pendiente | ≥1 vector por átomo y por regla de filtrado (edición, build, alcance) |
| T-008 | Motor PS mínimo: entorno, filtro, estado, aplicar, respaldo, revertir, textos por clave, interfaz mínima | B | T-004 (puede empezar con ejemplos del esquema) | pendiente | 100% de vectores de T-007 en verde en PS 5.1 y 7; 0 literales en la interfaz; Pester en verde |
| T-009 | Laboratorio mínimo (Sandbox o VM Pro) y prueba de punta a punta | D | T-006, T-008 | pendiente | Aplicar → revertir deja el registro idéntico (diff vacío); script de prueba repetible |
| T-010 | Revisión cruzada de la rebanada 1 | R | T-006…T-009 | pendiente | Informe en `docs/revisiones/T-010.md`; 0 hallazgos bloqueantes |

## Etapa 2 · Rebanada vertical 2 (se detalla al cerrar la etapa 1)

| Id | Tarea | Dueño | Depende de | Estado |
|---|---|---|---|---|
| T-011 | Registro HKLM + elevación con SID del usuario original (RF-05) | A, B, D | T-010 | pendiente |
| T-012 | Spike C#: cargar el catálogo y pasar los vectores de T-007 | C | T-010 | pendiente |

## Preguntas abiertas para el usuario

| Id | Pregunta | Afecta a |
|---|---|---|
| P-01 | ¿Español neutro o rioplatense para los textos `es`? | RF-08, T-006 |
| P-02 | ¿Se soporta Windows Server? | RNF-05, T-001 |
| P-03 | ¿El repo queda en OneDrive? OneDrive sincronizando `.git` puede corromperlo. | Git, todas |
