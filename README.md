# Buscaminas-jugable-en-ensamblador-ARM-con-ranking-colores-ANSI-y-n-meros-aleatorios
Trabajo práctico de Organización del Computador (1.er cuatrimestre de 2025, UNGS). Versión jugable del clásico Buscaminas, escrita íntegramente en lenguaje ensamblador ARM, que se juega en la terminal de Linux.

# Buscaminas en ensamblador ARM

Trabajo práctico de **Organización del Computador** (1.er cuatrimestre de 2025, UNGS).
Versión jugable del clásico **Buscaminas**, escrita íntegramente en **lenguaje ensamblador ARM**, que se juega en la terminal de Linux.

## Cómo se juega

- Tablero de **8×8**.
- Elegís el nivel de dificultad (fácil, intermedio o difícil), que cambia la cantidad de minas.
- Ingresás **fila** y **columna** (de 1 a 8) para destapar una casilla.
- Cada casilla destapada muestra la cantidad de minas en las casillas vecinas.
- Ganás cuando descubrís todas las casillas seguras; perdés si destapás una mina.
- El juego muestra cuántas casillas faltan por descubrir y mide el **tiempo de la partida**.
- Al ganar, tu nombre y tu tiempo se guardan en un **ranking** (`ranking.txt`).

## Características técnicas

- **Minas aleatorias** generadas leyendo bytes de `/dev/urandom`. La primera jugada nunca cae en una mina.
- **Subrutinas** para cada tarea: entrada de datos, validación de coordenadas, cálculo de minas cercanas, dibujo del tablero y manejo del ranking.
- **Llamadas al sistema Linux** (`open`, `read`, `write`, `close`, `time`, `exit`) para toda la entrada y salida, sin librerías.
- **Archivos**: lectura y escritura del ranking en `ranking.txt`.
- **Conversión manual** entre números y texto ASCII.
- **Colores ANSI** en la consola para mejorar la experiencia visual.
- Validación de entradas (coordenadas fuera de rango o no numéricas).

## Contenido

- `tp.asm`: versión final del juego
- `informe-orga-1c-2025.pdf`: informe con la estrategia, los errores encontrados y cómo se resolvieron

## Cómo ejecutarlo

Necesitás una máquina ARM de 32 bits con Linux (por ejemplo, una Raspberry Pi).

```bash
as -o tp.o tp.asm
gcc -o tp tp.o
./tp
```

## Qué aprendí

Depurar en bajo nivel: registros pisados entre subrutinas, violaciones de segmento, diferencia entre coordenadas de pantalla (desde 1) e índices de memoria (desde 0), y manejo manual de cadenas y archivos.

## Autores

Trabajo realizado por Shanira Paz.
