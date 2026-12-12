# MILP del problema de dos escalones (2E-LRP): referencia clásica

Código MATLAB para resolver exactamente el problema de localización y ruteo en dos escalones:
**planta → centros de acopio → clientes**. Es la referencia clásica contra la que después se compara la versión QUBO.

## Qué resuelve

- **Decisiones**: qué centros de acopio abrir, qué clientes atiende cada centro y las rutas de ambos escalones.
- **1er escalón**: camiones propios con rutas cerradas planta → centros abiertos → planta.
- **2do escalón**: vehículos (tercerizados) con rutas **abiertas**: centro → clientes, sin regresar. Con `I.abierta2 = false` las rutas son cerradas.
- **Restricciones**: cada cliente se atiende una vez, desde un solo centro. Se respetan las capacidades de centros, camiones y vehículos, y el máximo de vehículos.
- **Objetivo**: un solo objetivo, el costo total. Incluye los costos fijos de centros y vehículos y el costo por km.
- **Origen**: es el modelo de Hajghani et al. (2023), Heliyon 9:e14258, sin los objetivos de CO₂ y social y sin la parte difusa.

## Requisitos

Hace falta **uno** de estos dos solvers:

1. **Optimization Toolbox** (`intlinprog`). No hay que compilar nada; compruébalo con `ver` en MATLAB.
2. **GLPKMEX** (gratis). Se compila una sola vez con `MakeMexWindows.m` o `MakeMexLinux.m` del repositorio GLPKMEX. Hace falta un compilador de C configurado con `mex -setup`. Con Visual Studio 2022 Community, cambiar `msvcVersion` a `MSVC_VERSION_170_COMMUNITY`. Después, copiar `glpk.m` y el archivo `glpkcc.mex*` generado a esta carpeta o al path.

`resolver_milp` elige el solver solo (`'auto'`): usa `intlinprog` si existe y, si no, `glpk`.

El código también corre en **GNU Octave** (gratis), que trae `glpk` incluido. Así se probó.

## Cómo ejecutarlo

En MATLAB, con esta carpeta como carpeta actual:

```matlab
>> ejemplo_rapido        % 6 clientes y 3 centros: resuelve, verifica, imprime y grafica
>> ejecutar_benchmark    % batería de instancias -> resultados_milp.csv
```

Con datos propios:

```matlab
I = leer_instancia_csv('datos_ejemplo/nodos.csv', 'datos_ejemplo/flota.csv');
M = construir_milp(I);
S = resolver_milp(M, struct('tiempo_limite', 600));
sol = decodificar(I, M, S.x);
[ok, costo] = verificar_solucion(I, sol)
imprimir_solucion(I, sol); graficar_solucion(I, sol, 'solucion.png');
```

## Archivos

| Archivo | Función |
| --- | --- |
| `generar_instancia.m` | Instancia sintética reproducible (n clientes, m centros, semilla) |
| `leer_instancia_csv.m` | Carga datos reales desde `nodos.csv`, `flota.csv` y, opcionalmente, `distancias.csv` |
| `matriz_distancias.m` | Distancias euclidianas, en lat/lon (haversine) o desde una matriz externa |
| `construir_milp.m` | Arma el MILP en forma matricial (c, A, b, ctype, vartype) |
| `resolver_milp.m` | Llama a `intlinprog` o a `glpk`; mide el tiempo con tic/toc |
| `decodificar.m` | Convierte la solución en centros abiertos y rutas legibles |
| `verificar_solucion.m` | Revisa la factibilidad y recalcula el costo **sin usar el MILP**. Es el mismo juez que se usará para QUBO |
| `imprimir_solucion.m`, `graficar_solucion.m` | Salida en texto y figura |
| `ejemplo_rapido.m`, `ejecutar_benchmark.m`, `comparar_prototipo.m` | Scripts de prueba y de comparación con QUBO |
| `datos_ejemplo/` | Plantillas CSV con datos **ficticios**, para reemplazar por los de la empresa |

## Alineación con el prototipo QUBO de 8 qubits

Con `>> comparar_prototipo` se corren dos partes:

- **Parte A**: reproduce el prototipo (2 almacenes y 3 mercados) y lo resuelve de tres formas: enumerando los 256 estados, con un MILP gemelo y, si existe el paquete de computación cuántica, con búsqueda tabú.
- **Parte B**: construye la misma QUBO desde una instancia con distancias y evalúa su decisión con rutas reales frente al MILP completo.

| Prototipo QUBO | Este paquete | Nota |
| --- | --- | --- |
| M almacenes, N mercados | `I.m` centros, `I.n` clientes | Nqubits = M + M·N |
| yⱼ (qubits q0…q(M−1)) | `y(s)` en `construir_milp`; `U.iy` en la QUBO | Idénticas |
| xⱼₖ (orden j-mayor) | `z(c,s)` en `construir_milp` (índices traspuestos); `U.ix(j,k)` en la QUBO | Idénticas |
| fⱼ | `I.f` | |
| dₖ | `I.q` | |
| D₀ⱼ, Dⱼₖ | `matriz_distancias(I)`: fila 1 = planta, 2…m+1 = centros, siguientes = clientes | |
| α₁ (tarifa troncal) | `I.c1` | En la QUBO es por unidad·km; en el MILP, por km recorrido por el camión |
| α₂ (tarifa de reparto) | `I.c2` | En la QUBO, envío directo por mercado; en el MILP, rutas compartidas |
| wⱼₖ = α₂Dⱼₖ + α₁D₀ⱼdₖ | `U.W` | No existe en el MILP: el MILP calcula las rutas |
| λ₁, λ₂ | No aplica | En el MILP son restricciones duras |
| No modelado | `I.Q`, `I.C1`, `I.C2`, `I.K1`, `I.NV`, `I.F1`, `I.F2` | Capacidades, flota y rutas. Con `opc.capacidad = true` la QUBO agrega la capacidad mediante bits de holgura |

Archivos de esta parte:

- `construir_qubo_ubicacion.m`: arma la QUBO (Q, c, d), en el formato de `qubo(Q,c,d)` de MATLAB.
- `qubo_a_ising.m`: calcula h, J y el offset, con la convención del prototipo.
- `resolver_qubo.m`: resuelve por enumeración (hasta 26 qubits) o con búsqueda tabú.
- `milp_ubicacion.m`: el gemelo clásico exacto de la QUBO.
- `evaluar_con_rutas.m`: da el costo real, con rutas, de una decisión de apertura y asignación.

## Datos que hay que pedir a la empresa

En `nodos.csv`:

- Planta: ubicación.
- Centros de acopio actuales y candidatos: ubicación, capacidad (jabas/día o kg/día) y costo fijo por día o por periodo.
- Clientes: ubicación y demanda en la misma unidad. Conviene un archivo por día típico, o el promedio.

En `flota.csv`:

- Camiones: capacidad, cantidad, costo fijo por salida y costo por km.
- Vehículos del reparto: capacidad, máximo por centro, costo fijo por viaje y costo por km.

Opcional, pero recomendado: `distancias.csv` con distancias reales por carretera.

**Unidades**: todos los costos deben estar en la misma escala de tiempo, por ejemplo por día. Un costo fijo anual mezclado con un costo de ruta diario sesga la decisión de abrir centros.

## Validación realizada

- **Enumeración exacta**: en 16 instancias de 4 a 7 clientes, con rutas abiertas y cerradas, el óptimo de GLPK coincidió con el obtenido enumerando todas las soluciones posibles en Python. La diferencia fue menor que 10⁻⁶.
- **Verificador**: en todas las corridas, `verificar_solucion` confirmó la factibilidad y recalculó el mismo costo.

## Límites conocidos

- **Tamaño**: es un modelo exacto y su alcance depende del solver. Tiempos medidos en Octave (GLPK 5.0, CPU de 2 núcleos, límite de 120 s, semilla 1):

  | Clientes × centros | Binarias | GLPK | CBC (mismo modelo) |
  | --- | --- | --- | --- |
  | 5 × 2 | — | óptimo en 0,01 s | — |
  | 8 × 3 | — | óptimo en 1,0 s | — |
  | 10 × 3 | — | óptimo en 3,3 s | — |
  | 12 × 4 | 648 | sin solución en 120 s | óptimo en 71 s |
  | 15 × 4 | — | sin solución en 120 s | — |

  Con GLPK, el techo práctico son unos 10 clientes. Con `intlinprog` se espera llegar algo más lejos, de forma parecida a CBC. Para la red real completa harán falta la metaheurística o la descomposición (fases 3–4 del plan).
- **Lo que falta modelar**: ventanas horarias, tiempo máximo de viaje (relevante para pollo vivo), varios productos y varios periodos.
- **GLPKMEX**: su campo `extra.time` se trunca a segundos enteros, por eso el tiempo se mide con tic/toc.
