.data
bienvenida:              .asciz "\n\033[35mBienvenido al Buscaminas!\n"
pedir_nombre:            .asciz "\033[0mIngrese su nombre: "
nombre:                  .space 11

@NUEVO: Menu para elegir el tamaño del tablero
menu_tamanio:            .asciz "\nSeleccione el tamaño del tablero:\n1 - 8x8\n2 - 12x12\nOpcion: "

menu_dificultad:         .asciz "\nSeleccione dificultad:\n\033[32m1 - Facil (20%)\n\033[33m2 - Medio (30%)\n\033[31m3 - Dificil (50%)\n\033[0mOpcion: "
opcion:                  .space 2
minas:                   .word 0
aciertos:                .word 0
victorias_requeridas:    .word 0

@NUEVO: Variables para el tamaño del tablero
tamanio_tablero:         .word 8     @ Guarda el tamaño (8 o 12)
celdas_totales:          .word 64    @ Guarda el total de celdas (64 o 144)

mensaje_tablero:         .asciz "\n\033[36mTablero inicial:\n\033[0m"
color_rojo:              .asciz "\033[31m"
color_verde:             .asciz "\033[32m"
mensaje_perdiste:        .asciz "\n\033[31m\n¡Perdiste!\n"
mensaje_ganaste:         .asciz "\n\033[32m\n¡Ganaste!\n"
mensaje_error:           .asciz "\nValor Invalido. Ingrese una opcion valida.\n"

archivo_ranking:         .asciz "ranking.txt"
buffer_escritura:        .space 64
buffer_lectura:          .space 128

pedir_fila:              .asciz "\nIngrese fila (1-8): "
pedir_columna:           .asciz "Ingrese columna (1-8): "
@NUEVO: Mensajes para el tablero 12x12
pedir_fila_12:           .asciz "\nIngrese fila (1-12): "
pedir_columna_12:        .asciz "Ingrese columna (1-12): "
input_fila:              .space 3  @ Incrementado por si se ingresan 2 digitos
input_columna:           .space 3

contador_random:         .word 1
suma_random:             .word 31

buffer_fila:             .asciz "1| "
buffer_caracter:         .space 1
buffer_linea:            .space 64
encabezado_columnas:     .asciz "    1 2 3 4 5 6 7 8\n   ----------------\n"
//separador:               .asciz "   --------------------------\n"   @ CORREGIDO: Alineación y longitud
@NUEVO: Cabeceras para el tablero 12x12
encabezado_columnas_12:  .asciz "   1 2 3 4 5 6 7 8 9 10 11 12\n   --------------------------\n"
//separador_12:            .asciz "   ---------------\n"
espacio:                 .asciz " "
salto:                   .asciz "\n"
@NUEVO: Aumentamos el espacio para que quepa un tablero de 12x12 (144)
tablero:                 .space 144
tablero_visible:         .space 144

flags_archivo:      .word 0x241
permisos_archivo:   .word 0x1A4

tiempo_inicio:           .space 8
tiempo_fin:              .space 8
buffer_temp:             .space 256
lineas_archivo:          .space 768
contador_lineas:         .word 0

nivel_text:              .asciz " - nivel: "
segundos_text:           .asciz " - segundos: "
mensaje_ranking:         .asciz "\nUltimos ganadores:\n"
mensaje_progreso:        .asciz "\nCeldas seguras restantes: "
buffer_numero:           .space 4

.text
.global main

main:
    bl inicializar_semilla_aleatoria

    @ Mostrar bienvenida y pedir nombre
    ldr r1, =bienvenida
    mov r2, #33
    bl escribir_stdout
    ldr r1, =pedir_nombre
    mov r2, #26
    bl escribir_stdout
    ldr r1, =nombre
    mov r2, #10
    bl leer_stdin

@NUEVO: Menu para seleccionar tamaño
seleccionar_tamanio:
    ldr r1, =menu_tamanio
    mov r2, #62
    bl escribir_stdout
    ldr r1, =opcion
    mov r2, #2
    bl leer_stdin

    ldr r1, =opcion
    ldrb r0, [r1]
    sub r0, r0, #'0'    @ Convierte caracter a numero

    cmp r0, #1
    beq tamanio_8x8
    cmp r0, #2
    beq tamanio_12x12

    ldr r1, =mensaje_error
    mov r2, #44
    bl escribir_stdout
    b seleccionar_tamanio

tamanio_8x8:
    ldr r1, =tamanio_tablero
    mov r0, #8
    str r0, [r1]
    ldr r1, =celdas_totales
    mov r0, #64
    str r0, [r1]
    b menu_principal

tamanio_12x12:
    ldr r1, =tamanio_tablero
    mov r0, #12
    str r0, [r1]
    ldr r1, =celdas_totales
    mov r0, #144
    str r0, [r1]
    b menu_principal

menu_principal:
    ldr r1, =menu_dificultad
    mov r2, #101
    bl escribir_stdout
    ldr r1, =opcion
    mov r2, #2
    bl leer_stdin

    ldr r1, =opcion
    ldrb r0, [r1]
    sub r0, r0, #'0'

    cmp r0, #1
    beq dificultad_facil
    cmp r0, #2
    beq dificultad_media
    cmp r0, #3
    beq dificultad_dificil

    ldr r1, =mensaje_error
    mov r2, #44
    bl escribir_stdout
    b menu_principal

@NUEVO: Se modifica la lógica para que sea más flexible
@ r2 = porcentaje de minas, r3 = victorias requeridas
dificultad_facil:
    mov r2, #20     @ 20%
    mov r3, #10     @ Requerido para ganar segun consigna
    b configurar_dificultad

dificultad_media:
    mov r2, #30     @ 30%
    mov r3, #20     @ Requerido para ganar segun consigna
    b configurar_dificultad

dificultad_dificil:
    mov r2, #50     @ 50%
    mov r3, #25     @ Requerido para ganar segun consigna

configurar_dificultad:
    @ Calcular número de minas basado en porcentaje y tamaño del tablero
    ldr r4, =celdas_totales
    ldr r4, [r4]
    mul r5, r4, r2      @ r2 tiene el porcentaje
    mov r1, #100
    udiv r2, r5, r1     @ r2 ahora tiene el número de minas (división entera)

    ldr r1, =minas
    str r2, [r1]
    ldr r1, =victorias_requeridas
    str r3, [r1]        @ r3 tiene las victorias requeridas
    b iniciar_juego

iniciar_juego:
    bl inicializar_tableros
    bl generar_minas_aleatorio
    bl obtener_tiempo_inicio
    bl mostrar_tablero_formato

jugar:
    push {lr}
    bl mostrar_progreso
    bl pedir_columna_y_fila

    mov r6, r0
    mov r7, r1

    @ Verificar si la celda ya fue seleccionada
    mov r0, r6
    mov r1, r7
    bl verificar_celda_ya_jugada
    cmp r0, #1
    beq jugar

    @ Verificar si es una mina
    mov r0, r6
    mov r1, r7
    bl verificar_mina
    cmp r0, #1
    beq perdiste

    @ Procesar jugada válida
    mov r8, r6
    mov r9, r7
    mov r0, r6
    mov r1, r7
    bl calcular_minas_cercanas
    add r2, r0, #'0'

    @ Actualizar tablero visible
    ldr r3, =tablero_visible
    ldr r10, =tamanio_tablero
    ldr r4, [r10]          @ r4 = tamaño (8 o 12)
    mul r10, r8, r4
    add r5, r10, r9
    strb r2, [r3, r5]

    bl mostrar_tablero_formato

    @ Incrementar aciertos y verificar victoria
    ldr r3, =aciertos
    ldr r4, [r3]
    add r4, r4, #1
    str r4, [r3]
    ldr r5, =victorias_requeridas
    ldr r6, [r5]
    cmp r4, r6
    bge ganaste

    pop {lr}
    b jugar

perdiste:
    bl mostrar_minas
    ldr r1, =mensaje_perdiste
    mov r2, #23
    bl escribir_stdout
    b fin

ganaste:
    bl obtener_tiempo_fin
    bl calcular_tiempo_transcurrido
    mov r9, r0
    ldr r1, =mensaje_ganaste
    mov r2, #18
    bl escribir_stdout
    bl escribir_nueva_entrada
    bl mostrar_ultimos_ganadores
    b fin

@ Función auxiliar para escritura a stdout
escribir_stdout:
    mov r0, #1
    mov r7, #4
    swi 0
    bx lr

@ Función auxiliar para lectura desde stdin
leer_stdin:
    mov r0, #0
    mov r7, #3
    swi 0
    bx lr

escribir_nueva_entrada:
    @ Esta función lee la opción del menú
    .fnstart
    push {r4-r9, lr}

    ldr r0, =buffer_escritura
    mov r2, #0
    mov r1, #0

    @ Limpiar buffer
limpiar_loop:
    cmp r1, #64
    bge nombre_copy
    strb r2, [r0, r1]
    add r1, r1, #1
    b limpiar_loop

nombre_copy:
    @ Copiar nombre limpio
    ldr r1, =nombre
    mov r4, #0
copy_loop:
    cmp r4, #10
    bge agregar_nivel
    ldrb r3, [r1, r4]
    cmp r3, #'\n'
    beq agregar_nivel
    cmp r3, #0
    beq agregar_nivel
    cmp r3, #32
    blt siguiente_char
    cmp r3, #126
    bgt siguiente_char
    strb r3, [r0, r2]
    add r2, r2, #1
siguiente_char:
    add r4, r4, #1
    b copy_loop

agregar_nivel:
    @ Agregar " - nivel: X - segundos: "
    ldr r1, =nivel_text
    mov r3, #0
nivel_loop:
    ldrb r4, [r1, r3]
    cmp r4, #0
    beq nivel_num
    strb r4, [r0, r2]
    add r2, r2, #1
    add r3, r3, #1
    b nivel_loop

nivel_num:
    ldr r1, =opcion
    ldrb r3, [r1]
    strb r3, [r0, r2]
    add r2, r2, #1

    ldr r1, =segundos_text
    mov r3, #0
segundos_loop:
    ldrb r4, [r1, r3]
    cmp r4, #0
    beq tiempo_conv
    strb r4, [r0, r2]
    add r2, r2, #1
    add r3, r3, #1
    b segundos_loop

tiempo_conv:
    @ Convertir tiempo (3 dígitos)
    mov r3, r9

    @ Centenas
    mov r4, #0
cent_loop:
    cmp r3, #100
    blt cent_done
    sub r3, r3, #100
    add r4, r4, #1
    b cent_loop
cent_done:
    add r4, r4, #'0'
    strb r4, [r0, r2]
    add r2, r2, #1

    @ Decenas
    mov r4, #0
dec_loop:
    cmp r3, #10
    blt dec_done
    sub r3, r3, #10
    add r4, r4, #1
    b dec_loop
dec_done:
    add r4, r4, #'0'
    strb r4, [r0, r2]
    add r2, r2, #1

    @ Unidades
    add r3, r3, #'0'
    strb r3, [r0, r2]
    add r2, r2, #1

    @ Salto de línea
    mov r3, #'\n'
    strb r3, [r0, r2]
    add r2, r2, #1
    mov r8, r2

    @ Escribir al archivo
    mov r7, #5
    ldr r0, =archivo_ranking
    mov r1, #0x441
    mov r2, #0x1A4
    swi 0
    mov r6, r0

    cmp r6, #0
    blt fin_escribir

    mov r0, r6
    ldr r1, =buffer_escritura
    mov r2, r8
    mov r7, #4
    swi 0

    mov r0, r6
    mov r7, #6
    swi 0

fin_escribir:
    pop {r4-r9, lr}
    bx lr
    .fnend

inicializar_semilla_aleatoria:
    @ Esta funcion genera numeros randoms
    .fnstart
    push {r0-r2, lr}
    sub sp, sp, #8
    mov r0, sp
    mov r1, #0
    mov r7, #78
    swi 0
    ldr r1, [sp]
    ldr r2, [sp, #4]
    add r1, r1, r2
    eor r1, r1, r1, lsl #13
    eor r1, r1, r1, lsr #17
    eor r1, r1, r1, lsl #5
    cmp r1, #0
    movne r0, r1
    moveq r0, #12345
    ldr r2, =contador_random
    str r0, [r2]
    add sp, sp, #8
    pop {r0-r2, lr}
    bx lr
    .fnend

inicializar_tableros:
    .fnstart
    push {r0-r3, lr}
    ldr r0, =tablero
    ldr r1, =celdas_totales @NUEVO: Usa el total de celdas
    ldr r1, [r1]
    mov r2, #' '
loop_minas:
    subs r1, r1, #1
    strb r2, [r0, r1]
    bne loop_minas

    ldr r0, =tablero_visible
    ldr r1, =celdas_totales @NUEVO: Usa el total de celdas
    ldr r1, [r1]
    mov r2, #'-'
loop_visible:
    subs r1, r1, #1
    strb r2, [r0, r1]
    bne loop_visible

    pop {r0-r3, lr}
    bx lr
    .fnend

mostrar_tablero_formato:
    .fnstart
    push {r0-r10, lr}

    @NUEVO: Elige que cabecera mostrar
    ldr r0, =tamanio_tablero
    ldr r0, [r0]
    cmp r0, #12
    ldreq r1, =encabezado_columnas_12
    moveq r2, #61
    ldrne r1, =encabezado_columnas
    movne r2, #40
    bl escribir_stdout

    //cmp r0, #12
    //ldreq r7, =separador_12
    //moveq r8, #31  @ CORREGIDO: Tamaño del separador 12x12
    //bl escribir_stdout

    ldr r6, =tablero_visible
    ldr r9, =buffer_linea
    ldr r10, =tamanio_tablero
    ldr r10, [r10] @ r10 tiene el tamaño (8 o 12)
    mov r4, #0 @ r4 es el contador de filas

fila_loop:
    cmp r4, r10 @ Compara con el tamaño del tablero
    beq fin_mostrar

    @NUEVO: Manejo para imprimir 1 o 2 digitos para el numero de fila
    mov r0, r4
    add r0, r0, #1 @ Numero de fila (1-12)
    mov r1, r9     @ Puntero al buffer de línea
    mov r2, #0     @ Indice del buffer
    cmp r0, #10
    blt es_un_digito

es_dos_digitos:
    mov r3, #'1'
    strb r3, [r1, r2]
    add r2, r2, #1
    sub r0, r0, #10
    add r0, r0, #'0'
    strb r0, [r1, r2]
    add r2, r2, #1
    b poner_pipe

es_un_digito:
    mov r3, #' '
    strb r3, [r1, r2] @ Espacio para alinear
    add r2, r2, #1
    add r0, r0, #'0'
    strb r0, [r1, r2]
    add r2, r2, #1

poner_pipe:
    mov r3, #'|'
    strb r3, [r1, r2]
    add r2, r2, #1
    mov r3, #' '
    strb r3, [r1, r2]
    add r2, r2, #1
    mov r7, r2  @ r7 es el offset para los caracteres del tablero

    mov r5, #0 @ r5 es el contador de columnas
col_loop:
    cmp r5, r10 @ Compara con el tamaño del tablero
    beq cerrar_fila

    @ r10 ya tiene el tamaño, no hace falta cargarlo de nuevo
    mul r1, r4, r10 @ r1 = fila_actual * tamaño
    add r8, r1, r5  @ r8 = offset total
    ldrb r2, [r6, r8]
    strb r2, [r9, r7]
    add r7, r7, #1
    mov r3, #' '
    strb r3, [r9, r7]
    add r7, r7, #1
    add r5, r5, #1
    b col_loop

cerrar_fila:
    mov r2, #'\n'
    strb r2, [r9, r7]
    add r7, r7, #1
    mov r2, #0
    strb r2, [r9, r7]

    mov r1, r9
    mov r2, r7
    bl escribir_stdout
    add r4, r4, #1
    b fila_loop

fin_mostrar:
    pop {r0-r10, lr}
    bx lr
    .fnend

mostrar_minas:
    .fnstart
    push {r0-r3, lr}
    ldr r0, =tablero
    ldr r1, =tablero_visible
    ldr r2, =celdas_totales @NUEVO: Usa el total de celdas
    ldr r2, [r2]

copia_loop:
    cmp r2, #0
    beq mostrar_final
    sub r2, r2, #1
    ldrb r3, [r0, r2]
    cmp r3, #'M'
    moveq r3, #'*'
    streqb r3, [r1, r2]
    b copia_loop

mostrar_final:
    bl mostrar_tablero_formato
    pop {r0-r3, lr}
    bx lr
    .fnend


@ mostrar_ultimos_ganadores()
@     → lee archivo → buffer_temp
@     → procesar_lineas_simples()
@         → cuenta líneas
@         → calcula cuáles mostrar
@         → muestra las últimas 3

mostrar_ultimos_ganadores:
    .fnstart
    push {r4-r9, lr}

    ldr r1, =mensaje_ranking
    mov r2, #22
    bl escribir_stdout

    mov r7, #5
    ldr r0, =archivo_ranking
    mov r1, #0
    mov r2, #0
    swi 0
    mov r6, r0

    mov r0, r6
    ldr r1, =buffer_temp
    mov r2, #255
    mov r7, #3
    swi 0
    mov r5, r0

    mov r0, r6
    mov r7, #6
    swi 0

    ldr r1, =buffer_temp
    mov r2, #0
    strb r2, [r1, r5]

    bl procesar_lineas_simples
    pop {r4-r9, lr}
    bx lr
    .fnend

procesar_lineas_simples:
    .fnstart
    push {r4-r9, lr}

    ldr r4, =buffer_temp
    mov r5, #0
    mov r6, #0

contar_loop:
    ldrb r0, [r4, r5]
    cmp r0, #0
    beq mostrar_ultimas
    cmp r0, #'\n'
    addeq r6, r6, #1
    add r5, r5, #1
    b contar_loop

mostrar_ultimas:
    cmp r6, #0
    beq fin_proc

    cmp r6, #3
    movgt r8, #3
    movle r8, r6
    sub r9, r6, r8

    mov r5, #0
    mov r0, #0

buscar_loop:
    cmp r0, r9
    beq mostrar_desde
    ldrb r1, [r4, r5]
    cmp r1, #0
    beq fin_proc
    cmp r1, #'\n'
    addeq r0, r0, #1
    add r5, r5, #1
    b buscar_loop

mostrar_desde:
    add r1, r4, r5
    mov r2, #0
calc_long:
    ldrb r3, [r1, r2]
    cmp r3, #0
    beq mostrar_resto
    add r2, r2, #1
    b calc_long

mostrar_resto:
    cmp r2, #0
    beq fin_proc
    bl escribir_stdout

fin_proc:
    pop {r4-r9, lr}
    bx lr
    .fnend

pedir_columna_y_fila:
    .fnstart
    push {lr}
    ldr r10, =tamanio_tablero
    ldr r10, [r10] @ r10 = tamaño (8 o 12)

pedir_f:
    @NUEVO: Elige el mensaje correcto
    cmp r10, #12
    ldreq r1, =pedir_fila_12
    moveq r2, #22
    ldrne r1, =pedir_fila
    movne r2, #21
    bl escribir_stdout

    ldr r1, =input_fila
    mov r2, #3
    bl leer_stdin

    ldr r1, =input_fila
    ldrb r2, [r1]
    sub r2, r2, #'0'
    @NUEVO: Maneja entrada de dos dígitos
    ldrb r3, [r1, #1]
    cmp r3, #'\n'
    beq f_un_digito
    cmp r3, #0
    beq f_un_digito
    sub r3, r3, #'0'
    mov r0, #10
    mul r0, r2, r0     @CORREGIDO: r0 = r2 * 10
    add r2, r0, r3     @CORREGIDO: r2 = (r2*10) + r3

f_un_digito:
    cmp r2, #1
    blt pedir_f
    cmp r2, r10 @ Compara con el tamaño del tablero
    bgt pedir_f
    sub r4, r2, #1

pedir_c:
    @NUEVO: Elige el mensaje correcto
    cmp r10, #12
    ldreq r1, =pedir_columna_12
    moveq r2, #24
    ldrne r1, =pedir_columna
    movne r2, #23
    bl escribir_stdout

    ldr r1, =input_columna
    mov r2, #3
    bl leer_stdin

    ldr r1, =input_columna
    ldrb r3, [r1]
    sub r3, r3, #'0'
    @NUEVO: Maneja entrada de dos dígitos
    ldrb r2, [r1, #1]
    cmp r2, #'\n'
    beq c_un_digito
    cmp r2, #0
    beq c_un_digito
    sub r2, r2, #'0'
    mov r0, #10
    mul r0, r3, r0     @CORREGIDO: r0 = r3 * 10
    add r3, r0, r2     @CORREGIDO: r3 = (r3*10) + r2

c_un_digito:
    cmp r3, #1
    blt pedir_c
    cmp r3, r10 @ Compara con el tamaño del tablero
    bgt pedir_c
    sub r5, r3, #1

    mov r0, r4
    mov r1, r5
    pop {lr}
    bx lr
    .fnend

generar_minas_aleatorio:
    .fnstart
    push {r4-r9, lr}

    ldr r4, =minas
    ldr r5, [r4]
    mov r6, #0

gen_loop:
    cmp r6, r5
    bge fin_gen
    mov r8, #0

intentar:
    add r8, r8, #1
    cmp r8, #500
    bge colocar_forzado

    bl generar_posicion_aleatoria
    mov r7, r0
    mov r9, r1

    mov r0, r7
    mov r1, r9
    bl verificar_mina
    cmp r0, #1
    beq intentar

    cmp r6, #100
    bge colocar

    mov r0, r7
    mov r1, r9
    bl verificar_minas_contiguas
    cmp r0, #1
    beq intentar

colocar:
    mov r0, r7
    mov r1, r9
    bl colocar_mina_en
    add r6, r6, #1
    b gen_loop

colocar_forzado:
    bl generar_posicion_aleatoria
    mov r7, r0
    mov r9, r1
    mov r0, r7
    mov r1, r9
    bl verificar_mina
    cmp r0, #1
    beq colocar_forzado
    mov r0, r7
    mov r1, r9
    bl colocar_mina_en
    add r6, r6, #1
    b gen_loop

fin_gen:
    pop {r4-r9, lr}
    bx lr
    .fnend

verificar_minas_contiguas:
    .fnstart
    push {r4-r9, lr}
    mov r8, r0          @ r8 = fila recibida
    mov r9, r1          @ r9 = columna recibida

    ldr r3, =tamanio_tablero
    ldr r3, [r3]
    sub r3, r3, #1      @ r3 = tamaño - 1 (índice máximo válido)

    @ VERIFICAR ARRIBA
    cmp r8, #0          @ ¿Está en la fila 0?
    beq skip_arriba     @ Si sí, no puede ir arriba
    sub r0, r8, #1      @ r0 = fila - 1
    mov r1, r9          @ r1 = misma columna
    bl verificar_mina   @ ¿Hay mina arriba?
    cmp r0, #1          @ ¿Encontró mina?
    beq hay_cont        @ ¡SÍ! Retorna inmediatamente

skip_arriba:
    @ VERIFICAR ABAJO
    cmp r8, r3          @ ¿Está en la última fila?
    beq skip_abajo      @ Si sí, no puede ir abajo
    add r0, r8, #1      @ r0 = fila + 1
    mov r1, r9          @ r1 = misma columna
    bl verificar_mina   @ ¿Hay mina abajo?
    cmp r0, #1          @ ¿Encontró mina?
    beq hay_cont        @ ¡SÍ! Retorna inmediatamente

skip_abajo:
    @ VERIFICAR IZQUIERDA
    cmp r9, #0          @ ¿Está en la columna 0?
    beq skip_izq        @ Si sí, no puede ir a la izquierda
    mov r0, r8          @ r0 = misma fila
    sub r1, r9, #1      @ r1 = columna - 1
    bl verificar_mina   @ ¿Hay mina a la izquierda?
    cmp r0, #1          @ ¿Encontró mina?
    beq hay_cont        @ ¡SÍ! Retorna inmediatamente

skip_izq:
    @ VERIFICAR DERECHA
    cmp r9, r3          @ ¿Está en la última columna?
    beq no_cont         @ Si sí, termina (no hay contiguas)
    mov r0, r8          @ r0 = misma fila
    add r1, r9, #1      @ r1 = columna + 1
    bl verificar_mina   @ ¿Hay mina a la derecha?
    cmp r0, #1          @ ¿Encontró mina?
    beq hay_cont        @ ¡SÍ! Retorna inmediatamente

no_cont:
    mov r0, #0          @ No hay minas contiguas
    b fin_cont
hay_cont:
    mov r0, #1          @ SÍ hay minas contiguas
fin_cont:
    pop {r4-r9, lr}
    bx lr
    .fnend

obtener_tiempo_inicio:
    ldr r0, =tiempo_inicio
    mov r1, #0
    mov r7, #78
    swi 0
    bx lr

obtener_tiempo_fin:
    ldr r0, =tiempo_fin
    mov r1, #0
    mov r7, #78
    swi 0
    bx lr

calcular_tiempo_transcurrido:
    push {r1-r3, lr}
    ldr r1, =tiempo_inicio
    ldr r2, [r1]
    ldr r1, =tiempo_fin
    ldr r3, [r1]
    sub r0, r3, r2
    pop {r1-r3, lr}
    bx lr

generar_posicion_aleatoria:
    .fnstart
    push {r2-r7, lr} @CORREGIDO: Push r7 para usarlo como temporal
    ldr r2, =contador_random
    ldr r3, [r2]
    ldr r4, =1664525
    mul r5, r3, r4
    ldr r4, =1013904223
    add r3, r5, r4
    str r3, [r2]

    @NUEVO: Genera aleatorio basado en el tamaño del tablero
    ldr r4, =tamanio_tablero
    ldr r4, [r4] @ r4 tiene el tamaño

    @ Fila = (random >> 16) % tamaño
    lsr r0, r3, #16
    mov r5, r4
    udiv r6, r0, r5
    mul r7, r6, r5     @CORREGIDO: Usamos r7 como temporal
    sub r0, r0, r7     @CORREGIDO: r0 tiene la fila

    @ Columna = (random >> 8) % tamaño
    lsr r1, r3, #8
    mov r5, r4
    udiv r6, r1, r5
    mul r7, r6, r5     @CORREGIDO: Usamos r7 como temporal
    sub r1, r1, r7     @CORREGIDO: r1 tiene la columna

    pop {r2-r7, lr} @CORREGIDO: Pop r7
    bx lr
    .fnend

colocar_mina_en:
    push {r2-r4, lr}
    ldr r2, =tamanio_tablero
    ldr r2, [r2] @ r2 = tamaño
    mul r3, r0, r2
    add r3, r3, r1
    ldr r4, =tablero
    mov r2, #'M'
    strb r2, [r4, r3]
    pop {r2-r4, lr}
    bx lr

verificar_celda_ya_jugada:
    push {r2-r5, lr}
    ldr r2, =tamanio_tablero
    ldr r2, [r2] @ r2 = tamaño
    mul r4, r0, r2
    add r3, r4, r1
    ldr r4, =tablero_visible
    ldrb r5, [r4, r3]
    cmp r5, #'-'
    movne r0, #1
    moveq r0, #0
    pop {r2-r5, lr}
    bx lr

verificar_mina:
    push {r2-r5, lr}
    ldr r2, =tamanio_tablero
    ldr r2, [r2] @ r2 = tamaño
    mul r4, r0, r2
    add r3, r4, r1
    ldr r4, =tablero
    ldrb r5, [r4, r3]
    cmp r5, #'M'
    moveq r0, #1
    movne r0, #0
    pop {r2-r5, lr}
    bx lr

calcular_minas_cercanas:
    .fnstart
    push {r4-r9, lr}
    mov r8, r0          @ r8 = fila recibida
    mov r9, r1          @ r9 = columna recibida
    mov r6, #0          @ r6 = contador de minas (inicializado en 0)

    ldr r3, =tamanio_tablero
    ldr r3, [r3]
    sub r3, r3, #1      @ r3 = tamaño - 1 (índice máximo válido)

    @ VERIFICAR ARRIBA
    cmp r8, #0          @ ¿Está en la fila 0?
    beq skip_up2        @ Si sí, no puede ir arriba
    sub r0, r8, #1      @ r0 = fila - 1
    mov r1, r9          @ r1 = misma columna
    bl verificar_mina   @ ¿Hay mina arriba?
    add r6, r6, r0      @ Suma resultado (0 o 1) al contador

skip_up2:
    @ VERIFICAR ABAJO
    cmp r8, r3          @ ¿Está en la última fila?
    beq skip_down2      @ Si sí, no puede ir abajo
    add r0, r8, #1      @ r0 = fila + 1
    mov r1, r9          @ r1 = misma columna
    bl verificar_mina   @ ¿Hay mina abajo?
    add r6, r6, r0      @ Suma resultado al contador

skip_down2:
    @ VERIFICAR IZQUIERDA
    cmp r9, #0          @ ¿Está en la columna 0?
    beq skip_left2      @ Si sí, no puede ir a la izquierda
    mov r0, r8          @ r0 = misma fila
    sub r1, r9, #1      @ r1 = columna - 1
    bl verificar_mina   @ ¿Hay mina a la izquierda?
    add r6, r6, r0      @ Suma resultado al contador

skip_left2:
    @ VERIFICAR DERECHA
    cmp r9, r3          @ ¿Está en la última columna?
    beq fin_calc        @ Si sí, termina
    mov r0, r8          @ r0 = misma fila
    add r1, r9, #1      @ r1 = columna + 1
    bl verificar_mina   @ ¿Hay mina a la derecha?
    add r6, r6, r0      @ Suma resultado al contador

fin_calc:
    mov r0, r6          @ r0 = total de minas cercanas
    pop {r4-r9, lr}
    bx lr
    .fnend

mostrar_progreso:
    .fnstart
    push {r0-r4, lr}

    @ MOSTRAR MENSAJE BASE
    ldr r1, =mensaje_progreso      @ "Celdas seguras restantes: "
    mov r2, #27                    @ 27 caracteres
    bl escribir_stdout

    @ CALCULAR CELDAS RESTANTES
    ldr r1, =victorias_requeridas  @ Celdas necesarias para ganar
    ldr r2, [r1]
    ldr r1, =aciertos              @ Celdas ya descubiertas
    ldr r3, [r1]
    sub r4, r2, r3                 @ r4 = restantes = requeridas - aciertos

    @ PREPARAR CONVERSIÓN A TEXTO
    ldr r0, =buffer_numero         @ Buffer para el número
    mov r1, #0                     @ Índice del buffer

    @ CONVERTIR DECENAS
    mov r2, #0                     @ Contador de decenas
dec_prog:
    cmp r4, #10                    @ ¿r4 >= 10?
    blt uni_prog                   @ No, ir a unidades
    sub r4, r4, #10                @ r4 = r4 - 10
    add r2, r2, #1                 @ Incrementa contador decenas
    b dec_prog                     @ Repetir

uni_prog:
    @ AGREGAR DECENAS AL BUFFER (si hay)
    cmp r2, #0
    beq solo_uni                   @ Si no hay decenas, solo unidades
    add r2, r2, #'0'               @ Convierte a ASCII
    strb r2, [r0, r1]              @ Guarda en buffer
    add r1, r1, #1                 @ Incrementa índice

solo_uni:
    @ AGREGAR UNIDADES AL BUFFER
    add r4, r4, #'0'               @ Convierte unidades a ASCII
    strb r4, [r0, r1]              @ Guarda en buffer
    add r1, r1, #1                 @ Incrementa índice

    @ AGREGAR SALTO DE LÍNEA
    mov r3, #'\n'
    strb r3, [r0, r1]              @ Guarda salto de línea
    add r1, r1, #1                 @ Incrementa índice

    @ MOSTRAR EL NÚMERO
    mov r2, r1                     @ r2 = longitud total
    ldr r1, =buffer_numero         @ r1 = puntero al buffer
    bl escribir_stdout             @ Escribir el número

    pop {r0-r4, lr}
    bx lr
    .fnend

fin:
    mov r7, #1
    swi 0