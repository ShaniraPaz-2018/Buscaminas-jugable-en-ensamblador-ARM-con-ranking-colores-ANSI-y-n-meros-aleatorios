.data

@ Códigos de color ANSI
color_rojo:    .asciz "\033[31m"
color_verde:   .asciz "\033[32m"
color_azul:    .asciz "\033[34m"
color_reset:   .asciz "\033[0m"
color_magenta: .asciz "\033[35m"

@MENSAJES
msg_bienvenida:      .asciz "Bienvenido a Buscaminas\n"
nombre_random:       .asciz "/dev/urandom"
mensaje_fila:        .asciz "Ingrese la fila: "
mensaje_columna:     .asciz "Ingrese la columna:  "
mensaje_nombre:      .asciz "Ingrese nombre: "
mensaje_ranking:     .asciz "Ranking de jugadores:\n"
mensaje_guardado:    .asciz "Guardado en ranking:\n"
mensaje_perdio:      .asciz "PERDISTE\n"
mensaje_ganaste:     .asciz "¡G A N A S T E! \n"



dos_puntos:   .asciz ":"
cero_ascii:   .asciz "0"
salto_linea: .asciz "\n"


mensaje_restantes: .asciz "\033[1;32mCasillas restantes por descubrir: \033[0m"


mensaje_salvado:     .asciz "Salvado\n"

mensaje_inicio: .asciz "TABLERO INICIAL:\n"

msg_descripcion: .asciz "EN ESTE JUEGO TENDRÁS QUE DESCUBRIR TODAS LAS CASILLAS SIN MINAS DEL TABLERO.\n"
msg_elegir_nivel: .asciz "ELEGÍ EL NIVEL:\n1: FÁCIL\n2: INTERMEDIO\n3: DIFÍCIL\n"
nombre_archivo:      .asciz "ranking.txt"
mensaje_error: .asciz "Coordenada invalida.\n"



barra_vertical: .ascii "|"
espacio_txt:    .asciz " "
salto:          .asciz "\n"
msg_separador:  .asciz "----------------\n"

descubierto: .space 64

matriz:              .space 64         @ tablero 8x8

buffer_tmp:          .space 1
buffer:              .space 1
buffer_ascii:        .space 1
buffer_salida:       .space 8
.align 2
tiempo_inicio:       .space 4
fila:                .space 2
columna:             .space 2
jugador:             .space 20
espacio_archivo:     .space 100

.text
.global main
main:

    @ Mensajes de bienvenida y setup
    mov r0, #1
    ldr r1, =msg_bienvenida
    bl imprimir_string

    ldr r1, =msg_descripcion
    bl imprimir_string

    bl pedir_nombre

    ldr r1, =msg_elegir_nivel
    bl imprimir_string
    bl elegir_dificultad

    mov   r7, #3           @ sys_read
    mov   r0, #0           @ fd 0 = stdin
    ldr   r1, =buffer_tmp  @ búfer de 1 byte
    mov   r2, #1           @ leer 1 byte
    swi   0                @ consume el '\n' sobrante

      @ — Medir tiempo de inicio —
    mov   r7, #78       @ syscall time(NULL)
    mov   r0, #0
    swi   0
    ldr   r1, =tiempo_inicio
    str   r0, [r1]      @ guardo el tiempo de inicio en memoria

    bl limpiar_matriz
    bl mostrar_mapa_con_descubiertas


    bl pedir_columna_y_fila    @ devuelve r0=fila, r1=columna

    mov r10, r0                @ guardo fila inicial
    mov r12, r1                @ guardo columna inicial

    bl generar_minas

    @ La primera casilla elegida queda descubierta (nunca tiene mina)
    mov r0, r10
    mov r1, r12
    bl marcar_descubierta

    @–– Mostrar mapa inicial ––
    ldr r1, =mensaje_inicio
    bl imprimir_string
    bl mostrar_mapa_con_descubiertas
    bl mostrar_restantes

    bl nueva_jugada
    mov r0, #0
    bx lr



mostrar_restantes:
    push {r0-r2, lr}
 ldr   r1, =mensaje_restantes
    bl    imprimir_string       @ imprime el mensaje

    mov   r0, r9
    sub   r0, r0, r11           @ r0 = r9 – r11

    bl    pasar_numero_a_ascii
    ldr   r1, =buffer_salida
    bl    imprimir_string

    ldr   r1, =salto_linea
    bl    imprimir_string

    pop {r0-r2, lr}
    bx  lr

imprimir_string:
    push {lr}
    mov r0, #1
    mov r2, #0

calcular_largo:
    ldrb r3, [r1, r2]
    cmp r3, #0
    beq imprimir
    add r2, r2, #1
    b calcular_largo

imprimir:
    mov r7, #4
    swi 0
    pop {lr}
    bx lr


escribir_string_archivo:
    push {r1, r2, r3, r7, lr}
    mov  r2, #0
.lenloop:
  ldrb r3, [r1, r2]
    cmp  r3, #0
    beq  .write
    add  r2, r2, #1
    b    .lenloop
.write:
    mov  r0, r4    @ descriptor de archivo en r4
    mov  r7, #4    @ syscall write
    swi   0
    pop  {r1, r2, r3, r7, lr}
    bx   lr



perdio:

     @ Activar color rojo
    ldr r1, =color_rojo
    mov r2, #5
    mov r0, #1
    mov r7, #4
    swi 0
      @ mensaje de perdida

    ldr r1, =mensaje_perdio
    bl imprimir_string

     @ Resetear color
    ldr r1, =color_reset
    mov r2, #4
    mov r0, #1
    mov r7, #4
    swi 0

    b guardar_y_salir

continuar:
    ldr r1, =mensaje_salvado
    bl imprimir_string

  bl mostrar_mapa_con_descubiertas


    bl verificar_victoria
    cmp r0, #1

    beq ganaste
    b nueva_jugada

@ Pedir nueva jugada
nueva_jugada:
    push {r0-r7, lr}

juego_loop:
    bl   pedir_columna_y_fila
    bl   validar_indices

    mov  r0, r4
    mov  r1, r5
    bl   marcar_descubierta

    bl   verificar_mina
    cmp  r0, #1
    beq  perdio

    bl   calcular_minas_cercanas
    bl   mostrar_mapa_con_descubiertas
    bl   mostrar_restantes

    bl   verificar_victoria
    cmp  r0, #1
    beq  ganaste

    b    juego_loop    @ repetir juego

fin_nueva_jugada:
    pop  {r0-r7, lr}
    bx   lr
imprimir_tiempo_min_seg:
    push {r0-r7, lr}

    @ r2 = minutos, r3 = segundos
    ldr r5, =buffer_salida

    @ Convertir minutos a ASCII
    mov r0, r2
    bl pasar_numero_a_ascii
    ldr r4, =buffer_salida

    @ Mostrar minutos (puede ser 1 o 2 dígitos)
    bl imprimir_string

    @ Mostrar ':'
    mov r0, #1
    ldr r1, =dos_puntos
    mov r2, #1
    mov r7, #4
    swi 0

    @ Convertir segundos
    mov r0, r3
    bl pasar_numero_a_ascii
    ldr r4, =buffer_salida

    @ Si segundos < 10, imprimimos '0' antes
    cmp r3, #10
    bge mostrar_segundos_directo
    mov r0, #1
    ldr r1, =cero_ascii
    mov r2, #1
    mov r7, #4
    swi 0

mostrar_segundos_directo:
    bl imprimir_string
    ldr r1, =salto_linea
    bl imprimir_string
  pop {r0-r7, lr}
    bx lr


ganaste:
    push {lr}

    @ Mensaje “¡Ganaste!”
    ldr   r1, =mensaje_ganaste
    bl    imprimir_string

    @ Nombre del jugador
    ldr   r1, =jugador
    bl    imprimir_string
    ldr   r1, =salto_linea
    bl    imprimir_string

    @ — Calcular tiempo de juego en segundos —
    mov   r7, #78
    mov   r0, #0
    swi   0              @ r0 = tiempo_final (Unix)
    ldr   r1, =tiempo_inicio
    ldr   r1, [r1]
    sub   r0, r0, r1     @ duración en segundos

    mov   r1, #60
    udiv  r8, r0, r1     @ r8 = minutos
    mls   r9, r8, r1, r0 @ r9 = segundos = r0 - r8*60

    @ — Escribir nombre + tiempo al archivo —
    bl    escribir_ranking

    @ — Leer e imprimir ranking limpio —
    bl    leer_ranking

    @ — Salir —
    bl    guardar_y_salir

    pop  {lr}
    bx   lr
guardar_y_salir:
push {lr}

    mov r7, #1
    mov r0, #0
    swi 0
pop {lr}
bx lr

@ -----------------------------
limpiar_matriz:
push {lr}
    @ Limpiar matriz principal
    ldr r1, =matriz
    mov r2, #0  @contiene el valor 0
    mov r0, #0  @es el contador desde 0 a 64

limpiar_loop_matriz:
    cmp r0, #64
    beq limpiar_descubierto
    strb r2, [r1, r0]
    add r0, r0, #1
    b limpiar_loop_matriz
@ Limpiar matriz de descubiertas
limpiar_descubierto:
    ldr r1, =descubierto
    mov r0, #0
limpiar_loop_descubierto:
    cmp r0, #64
    beq fin_limpiar
    strb r2, [r1, r0]
    add r0, r0, #1
    b limpiar_loop_descubierto

fin_limpiar:
pop {lr}
    bx lr
@---se reinicio la matriz, para volver a jugar---
elegir_dificultad:
push {lr}
    @ Mostrar mensaje
    @ Pedir un carácter del usuario
elegir_nivel:
    mov r7, #3
    mov r0, #0
    ldr r1, =buffer
    mov r2, #1
    swi 0
    ldrb r0, [r1]

    cmp r0, #'1'
    beq nivel_facil
    cmp r0, #'2'

    beq nivel_medio
    cmp r0, #'3'

    beq nivel_dificil

    @ Si no es válido, volver a pedir
    b elegir_nivel
nivel_facil:

    mov  r6, #8       @ tablero 8×8
    mov  r8, #10      @ 12 minas (20% de 64)
    mov  r9, #10      @ meta: descubrir 10 casillas seguras para ganar
    bl calcular_casillas
   pop {lr}
   bx lr
nivel_medio:

    mov  r6, #8
    mov  r8, #19      @ ≃30% de 64 → 19 minas
    mov  r9, #20      @ meta: 20 seguras
    bl calcular_casillas
    pop {lr}
    bx lr
nivel_dificil:

    mov  r6, #8
    mov  r8, #32      @ 50% de 64 → 32 minas
    mov  r9, #25      @ meta: 25 seguras
    bl calcular_casillas
pop {lr}
bx lr

calcular_casillas:
push {lr}
    mov  r11, #0      @ contador de descubiertas a 0
   pop {lr}
bx   lr

@ -----------------------------
generar_minas:
push {lr}
    ldr r0, =nombre_random
    mov r1, #0
    mov r7, #5
    swi 0
    mov r6, r0

 @ calcular índice lineal prohibido una sola vez fuera del loop
    mov r4, #8
    mul r3, r10, r4       @ r3 = fila_inicial * 8
    add r3, r3, r12       @ r3 = índice de la casilla inicial del jugador


    mov r5, #0  @contador de minas

gen_loop:
    cmp r5, r8
    beq fin_gen

    mov r0, r6
    ldr r1, =buffer
    mov r2, #1
 mov r7, #3
    swi 0

    ldr r0, =buffer
    ldrb r0, [r0]
    and r0, r0, #63     @ limita el índice entre 0–63, en vez de random_byte

 cmp r0, r3
 beq gen_loop



    ldr r1, =matriz
    add r1, r1, r0
    ldrb r2, [r1]
    cmp r2, #1  @compara si hay una mina
    beq gen_loop


    mov r2, #1
    strb r2, [r1]
    add r5, r5, #1
    b gen_loop
fin_gen:
    mov r0, r6
    mov r7, #6
    swi 0
    pop {lr}
    bx lr
@ -----------------------------
mostrar_matriz:
push {lr}
    mov r4, #0  @recorro posiciones de matriz
    ldr r1, =msg_separador
    mov r0, #1
    mov r2, #17
    mov r7, #4
    swi 0
pop {lr}

mov r5, #1@cuento fila de 1 a 8
mostrar_loop_filas:
    cmp r5, #9
    beq fin_mostrar

    push {r0-r4, lr}
    mov r0, r5
    add r0, r0, #'0'
    push {r0}  @guardo el caracter en la pila
    mov r0, #1
    mov r1, sp  @quiero imprimir ese caracter que acabo de guardar
    mov r2, #1
    mov r7, #4
    swi 0
    pop {r0}
    ldr r1, =barra_vertical
    mov r0, #1
    mov r2, #1
    mov r7, #4
    swi 0
    pop {r0-r4, lr}
    mov r6, #0
mostrar_loop_columnas:
    cmp r6, #8
    beq fin_fila
    ldr r1, =matriz
    add r1, r1, r4
    ldrb r2, [r1]
    add r2, r2, #'0'
    push {r0-r3, r5-r6, lr}
    mov r0, #1
    mov r1, sp
    strb r2, [r1]
    mov r2, #1
    mov r7, #4
    swi 0
    pop {r0-r3, r5-r6, lr}
  ldr r1, =espacio_txt
    mov r0, #1
    mov r2, #1
    mov r7, #4
   swi 0
    add r4, r4, #1
    add r6, r6, #1
    b mostrar_loop_columnas
fin_filas:
    ldr r1, =salto
    mov r0, #1
    mov r2, #1
    mov r7, #4
    swi 0
    add r5, r5, #1
    b mostrar_loop_filas
fin_mostrar:
    ldr r1, =msg_separador
    mov r0, #1
    mov r2, #17
    mov r7, #4
    swi 0
    bx lr
@ -----------------------------

@ -----------------------------------
@ Pide el nombre, lo almacena en [jugador],
@ retira el '\n' y pone un terminador '\0'.
@ Entrada:  none
@ Salida:   [jugador] contiene la cadena sin '\n'
@           r0 = longitud de la cadena (sin contar '\0')
@ Clobbers: r1–r2, r7
@ -----------------------------------
pedir_nombre:
    push   {lr}

    @ — Prompt —
    ldr   r1, =mensaje_nombre
    bl    imprimir_string
  mov    r7, #3        @ sys_read
    mov    r0, #0
    ldr    r1, =jugador  @ búfer
    mov    r2, #20       @ hasta 20 bytes
    swi    0             @ al volver, r0 = bytes leídos


    subs   r0, r0, #1    @ r0 = len real (sin '\n')
    add    r1, r1, r0    @ apunta a jugador + len
    mov    r2, #0
    strb   r2, [r1]      @ escribe '\0'

    pop    {lr}
    bx     lr

@ ----------------------
pedir_columna_y_fila:
    push {lr}
    bl pedir_fila
    mov r0, r4
    bl pedir_columna
    mov r1, r5
    pop {lr}
    bx lr

@ -----------------------------
pedir_fila:
    push {lr}
pedir_fila_reintento:

       @ Activar color azul
    ldr r1, =color_azul
    mov r2, #5
    mov r0, #1
    mov r7, #4
    swi 0
@---escribo mensaje---
    mov r7, #4
    mov r0, #1
  ldr r1, =mensaje_fila
    mov r2, #18
    swi 0

    @ Resetear color
    ldr r1, =color_reset
    mov r2, #4
    mov r0, #1
    mov r7, #4
    swi 0



    mov r7, #3
    mov r0, #0
    ldr r1, =fila
    mov r2, #2
    swi 0

@---ignorar el '\n' sin error ni tirar msj de error-----
ldrb  r0, [r1]      @ r0 = carácter leído
cmp   r0, #10       @ ¿es '\n'?
beq   pedir_fila_reintento  @ ignoralo y vuelve a pedir


@---convertir ASCII->NUMERO Y VALIDAR--
    bl    pasar_ascii_a_numero
    cmp   r0, #1         @ debe estar entre 1 y 9
    blt   pedir_fila_error
    cmp   r0, #9
    bgt   pedir_fila_error

     @ — Ajustar índice (0–7) y salir —
    sub   r4, r0, #1
    pop   {lr}
    bx    lr


pedir_fila_error:
  @ — Mensaje “Coordenada inválida” —
    ldr   r1, =salto_linea
    mov   r0, #1
    mov   r2, #1
    mov   r7, #4
    swi   0

    ldr   r1, =mensaje_error
    mov   r0, #1
    mov   r2, #22
    mov   r7, #4
    swi   0

    b     pedir_fila_reintento

@ -----------------------------
pedir_columna:
    push {lr}
pedir_columna_reintento:

    @ Activar color azul
    ldr r1, =color_azul
    mov r2, #5
    mov r0, #1
    mov r7, #4
    swi 0

    @ — Mostrar mensaje —
    mov   r7, #4
    mov   r0, #1
    ldr   r1, =mensaje_columna
    mov   r2, #20
    swi   0

     @ Resetear color
    ldr r1, =color_reset
    mov r2, #4
    mov r0, #1
    mov r7, #4
   swi 0


    @ — Leer 2 byte —
    mov   r7, #3
    mov   r0, #0
    ldr   r1, =columna
    mov   r2, #2
    swi   0

    @ — Ignorar '\n' —
    ldrb  r0, [r1]
    cmp   r0, #10
    beq   pedir_columna_reintento

    @ — Convertir y validar —
    bl    pasar_ascii_a_numero
    cmp   r0, #1
    blt   pedir_columna_error
    cmp   r0, #8
    bgt   pedir_columna_error

    sub   r5, r0, #1
    pop   {lr}
    bx    lr

pedir_columna_error:
    @ — Mensaje inválido y reintento —
    ldr   r1, =salto_linea
    mov   r0, #1
    mov   r2, #1
    mov   r7, #4
    swi   0

    ldr   r1, =mensaje_error
    mov   r0, #1
    mov   r2, #22
    mov   r7, #4
    swi   0
  b     pedir_columna_reintento

@ -----------------------------
@ Verifica que r4 y r5 estén en el rango [0–8]
@ y que no tengan el valor 255 (error de conversión)
@ Si están mal, muestra mensaje y termina
@ -----------------------------
validar_indices:
    push {r0, r1, r2, r7, lr}
    cmp r4, #9
    bge coordenada_invalida
    cmp r5, #9
    bge coordenada_invalida
@--control adicional ppor si no hubo ninguna entrada
    cmp r4, #255
    beq coordenada_invalida
    cmp r5, #255
    beq coordenada_invalida

    @ Verificar si la casilla ya ha sido descubierta
    mov r0, r4
    mov r1, r5
    bl esta_descubierta
    cmp r0, #1
    beq coordenada_valida

    pop {r0, r1, r2, r7, lr}
    bx lr

coordenada_invalida:

ldr r1, =salto_linea     @ ← Este es el salto extra
mov r0, #1
mov r2, #1
mov r7, #4
swi 0


   ldr r1, =mensaje_error
  mov r0, #1
    mov r2, #22
    mov r7, #4
    swi 0
    mov r4,#0
    mov r5,#0 @LIMPIO AMBOS REGISTROOOS
   b pedir_columna_y_fila

coordenada_valida:
    pop {r0, r1, r2, r7, lr}
    bx lr



@ -----------------------------
escribir_ranking:
    push   {r1, r2, r3, r4, r7, lr}


   mov    r7, #5
   ldr    r0, =nombre_archivo
   mov    r1, #1089     @ 1|64|1024
   mov    r2, #420      @ modo 0644
   swi    0
@   cmp    r0, #0
@   blt    .open_fail
   mov    r4, r0

    @ ESCRIBIR nombre
    ldr    r1, =jugador
    mov    r3, #0
.loop_name:
    ldrb   r2, [r1, r3]
    cmp    r2, #0
    beq    .nl_name
    add    r3, r3, #1
    b      .loop_name
.nl_name:
    mov    r2, r3       @ r2 = largo del nombre
    mov    r0, r4
    mov    r7, #4
    swi   0

    @ ESCRIBIR newline
    ldr    r1, =salto_linea
    mov    r2, #1
    mov    r0, r4
    mov    r7, #4
    swi   0

    @ ESCRIBIR minutos (r8)
    mov    r0, r8
    bl     pasar_numero_a_ascii
    ldr    r1, =buffer_salida
    bl     escribir_string_archivo

    @ ESCRIBIR “:”
    mov    r0, r4
    ldr    r1, =dos_puntos
    mov    r2, #1
    mov    r7, #4
    swi    0

    @ ESCRIBIR “0” si segundos < 10
    cmp    r9, #10
    bge    .skip_zero
    mov    r0, r4
    ldr    r1, =cero_ascii
    mov    r2, #1
    mov    r7, #4
    swi    0
.skip_zero:

    @ ESCRIBIR segundos (r9)
    mov    r0, r9
    bl     pasar_numero_a_ascii
    ldr    r1, =buffer_salida
    bl     escribir_string_archivo
   @ ESCRIBIR newline final
    mov    r0, r4
    ldr    r1, =salto_linea
    mov    r2, #1
    mov    r7, #4
    swi    0

    @ Cerrar archivo
    mov    r7, #6
    mov    r0, r4
    swi    0

    pop    {r1, r2, r3, r4, r7, lr}
    bx     lr


@ -----------------------------
leer_ranking:
    push {lr}

    @ Abrir archivo en modo lectura
    mov r7, #5
    ldr r0, =nombre_archivo
    mov r1, #0
    swi 0
    mov r4, r0

    @ Leer contenido
    mov r7, #3
    mov r0, r4
    ldr r1, =espacio_archivo
    mov r2, #100
    swi 0
    mov r5, r0

    @ TERMINADOR \0 al final del string leído
    ldr r6, =espacio_archivo
    add r6, r6, r5
    mov r2, #0
  strb r2, [r6]

    @ Imprimir mensaje
    mov r7, #4
    mov r0, #1
    ldr r1, =mensaje_ranking
    mov r2, #24
    swi 0

    @ USAR imprimir_string (porque el buffer ahora es string terminable)
    ldr r1, =espacio_archivo
    bl imprimir_string

    @ Cerrar archivo
    mov r7, #6
    mov r0, r4
    swi 0

    pop {lr}
    bx lr

@ -----------------------------
pasar_ascii_a_numero:

cmp r0, #'1'
blt fuera_de_rango
cmp r0, #'8'
bgt fuera_de_rango
sub r0, r0, #'0'  @le resto 48='0' y convierto ascii a num
bx lr
fuera_de_rango:
mov r0, #255      @ valor imposible
bx lr

@ -----------------------------

mostrar_r0_como_ascii:
    push {r1, r7, lr}

  add r0, r0, #0
    mov r1, sp
    mov r2, #1
    mov r7, #4
    swi 0

   mov r0, #1
   ldr r1, =salto
   mov r2, #1
   mov r7, #4
   swi 0

    pop {r1, r7, lr}
    bx lr


@ -----------------------------
verificar_mina:
    push {r2, r3, lr}

    mov r2, #8
    mul r3, r0, r2 @r3= fila x 8
    add r3, r3, r1  @posicion= fila x 8 +columna (calculo el indice de la mina)

    ldr r2, =matriz
    add r2, r2, r3  @apunto a la matriz, fila&colum
    ldrb r3, [r2]   @r3=valor de esa poscion( 0 a 1)

    cmp r3, #1 @si hay mina?
    moveq r0, #1
    movne r0, #0 @ sino, devolver 0
    pop {r2, r3, lr}
    bx lr

@ -----------------------------
calcular_minas_cercanas:
    push {r2-r7, lr}
    mov r4, r0    @ fila
    mov r5, r1    @ columna
  mov r6, #0    @ contador

    @ Arriba
    cmp r4, #0
    beq skip_up
    sub r0, r4, #1
    mov r1, r5
    bl verificar_mina
    add r6, r6, r0

skip_up:

    @ celda de  Abajo
    add r0, r4, #1  @r0= fila +1
    cmp r0, #8
    bge skip_down  @saltar si es mayor o igual, osea si llegue a 8 del tablero
    mov r1, r5
    bl verificar_mina
    add r6, r6, r0
skip_down:

    @ Izquierda
    cmp r5, #0   @ comparar el valor de la comlumna(r5) con 0
    beq skip_left  @ si es igual, salta
    mov r0, r4
    sub r1, r5, #1
    bl verificar_mina
    add r6, r6, r0
skip_left:

    @ Derecha
    add r1, r5, #1
    cmp r1, #8
    bge skip_right  @slata si es mayor o igual a 8,osea si llega al final de la fila
    mov r0, r4
    bl verificar_mina
    add r6, r6, r0  @ y suma para seguir recorriendo
skip_right:

    mov r0, r6  @ copio el total de minas de alrededor d euna casilla
    pop {r2-r7, lr}
    bx lr

@ -----------------------------
buscar_elemento_en_posicion:
    push {r2, r3, lr}
@devuelve el valor de la casilla que elige el jugador
@r0 fila deseada, r1 columna deseada

    mov r2, #8
    mul r3, r0, r2   @ r3= filax8
    add r3, r3, r1   @r3= fila x8 columna ->indice

    ldr r2, =matriz
    add r2, r2, r3
    ldrb r0, [r2]

    pop {r2, r3, lr}
    bx lr

@ -----------------------------
calcular_tiempo_de_juego:
    push {lr}
    sub r0, r1, r0
    pop {lr}
    bx lr

@ -----------------------------
verificar_victoria:


    cmp   r11, r9       @ ¿descubiertas (r11) == seguras totales (r9)?
    moveq r0, #1        @ si sí, victoria
    movne r0, #0        @ si no, seguimos
    bx    lr
esta_descubierta:
    push {r2, r3, lr}
@ r0 fila, r1 columna

    mov r2, #8
    mul r3, r0, r2
    add r3, r3, r1

    ldr r2, =descubierto
    add r2, r2, r3
    ldrb r0, [r2]

    pop {r2, r3, lr}
    bx lr


mostrar_mapa_con_descubiertas:
    push   {r0-r7, lr}

    @ | 1 2 3 4 5 6 7 8\n”
    mov    r0, #1
    ldr    r1, =espacio_txt
    mov    r2, #1
    mov    r7, #4
    swi    0

    mov    r0, #1
    ldr    r1, =barra_vertical
    mov    r2, #1
    mov    r7, #4
    swi    0

  mov    r0, #1
    ldr    r1, =espacio_txt
    mov    r2, #1
    mov    r7, #4
    swi    0

   mov    r3, #0
enc_col:
    cmp    r3, #8
    beq    enc_salto
    mov    r0, #1
    add    r4, r3, #'1'
    ldr    r1, =buffer_tmp
    strb   r4, [r1]
    mov    r2, #1
    mov    r7, #4
    swi    0

    mov    r0, #1
    ldr    r1, =espacio_txt
    mov    r2, #1
    mov    r7, #4
    swi    0

    add    r3, r3, #1
    b      enc_col

enc_salto:


    mov    r0, #1
    ldr    r1, =salto
    mov    r2, #1
    mov    r7, #4
    swi    0

    mov    r0, #1
    ldr    r1, =espacio_txt
    mov    r2, #1      @ ← cantidad de espacios deseada
    mov    r7, #4
    swi    0

    mov    r0, #1
    ldr    r1, =msg_separador
  mov    r2, #17
    mov    r7, #4
    swi    0

    @── filas 1–8 ──
    mov    r4, #0
fila_loop:
    cmp    r4, #8
    beq    fin_mapa


    mov    r0, #1
    add    r3, r4, #'1'
    ldr    r1, =buffer_tmp
    strb   r3, [r1]
    mov    r2, #1
    mov    r7, #4
    swi    0

    mov    r0, #1
    ldr    r1, =barra_vertical
    mov    r2, #1
    mov    r7, #4
    swi    0

    mov    r0, #1
    ldr    r1, =espacio_txt
    mov    r2, #1
    mov    r7, #4
    swi    0

    mov    r5, #0
col_loop:
    cmp    r5, #8
    beq    fin_fila

    mov    r0, r4
    mov    r1, r5
    bl     esta_descubierta
  cmp    r0, #1
    bne    impr_guion

    mov    r0, r4
    mov    r1, r5
    bl     verificar_mina
    cmp    r0, #1
    moveq  r0, #'*'
    bne    impr_numero
    b      impr_car

impr_numero:
    mov    r0, r4
    mov    r1, r5
    bl     calcular_minas_cercanas
    add    r0, r0, #'0'
    b      impr_car

impr_guion:
    mov    r0, #'-'

impr_car:
    ldr    r1, =buffer_tmp
    strb   r0, [r1]
    mov    r0, #1
    mov    r2, #1
    mov    r7, #4
    swi    0

    mov    r0, #1
    ldr    r1, =espacio_txt
    mov    r2, #1
    mov    r7, #4
    swi    0

    add    r5, r5, #1
    b      col_loop

fin_fila:
    mov    r0, #1
    ldr    r1, =salto
    mov    r2, #1
    mov    r7, #4
    swi    0

    add    r4, r4, #1
    b      fila_loop

fin_mapa:

mov    r0, #1
    ldr    r1, =espacio_txt
    mov    r2, #1
    mov    r7, #4
    swi    0

    mov    r0, #1
    ldr    r1, =msg_separador
    mov    r2, #17
    mov    r7, #4
    swi    0

    pop    {r0-r7, lr}
    bx     lr



marcar_descubierta:
    push {r0, r1, r2, r3, lr}


    mov r2, #8
    mul r3, r0, r2     @ r3 = fila * 8
    add r3, r3, r1     @ r3 = índice lineal

    ldr r2, =descubierto
    add r2, r2, r3     @ r2 = &decubierto[fila][col]
 ldrb r3, [r2]
    cmp r3, #0
    bne ya_descubierta

    mov r3, #1
    strb r3, [r2]   @marco descubierta
    add r11, r11, #1   @actualoizo contador


ya_descubierta:
    pop   {r0, r1, r2, r3, lr}
    bx lr


pasar_numero_a_ascii:
    push {r1, r2, r3, r4, r5, r6, lr}

    ldr  r1, =buffer_salida
    mov  r3, r0          @ r3 guarda el número original
    mov  r2, #10
    cmp  r0, #10
    blt  un_digito

    udiv r4, r0, r2      @ r4 = número / 10 (decenas)
    add  r5, r4, #'0'    @ r5 = ASCII de decena
    strb r5, [r1], #1

    mov r6, #10
    mul r5, r4, r6       @  r5 = r4 × 10
    sub  r0, r3, r5      @ r0 = número - decena * 10 = unidades
                         @ y seguimos al final
un_digito:
    add  r0, r0, #'0' @convierto a ascii (48)
    strb r0, [r1], #1 @guardo incremento

    mov  r2, #0  @ y lo termino en \0 para que sepa que ya termino
    strb r2, [r1]        @ null terminator

    pop  {r1, r2, r3, r4, r5, r6, lr}
    bx lr



