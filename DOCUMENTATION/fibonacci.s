#Acá un ejemplo de código para copiar y pegar en el editor:


#Algoritmo de Fibbonacci
# ============================================
start:
    addi x10, x0, 0       # a0 = 0 (F(0) = 0)
    addi x11, x0, 1       # a1 = 1 (F(1) = 1)
    addi x5, x0, 500      # t0 = 500 (umbral)
    addi x6, x0, 1        # t1 = 1 (constante para comparación)

loop:
    add x12, x10, x11     # a2 = a0 + a1 (F(n) = F(n-1) + F(n-2))
    bge x12, x5, exit     # Si a2 >= 500, salta a exit
    add x10, x0, x11      # a0 = a1 (F(n-2) = F(n-1))
    add x11, x0, x12      # a1 = a2 (F(n-1) = F(n))
    beq x0, x0, loop      # Salto incondicional a loop (j loop)
exit:
    beq x0, x0, exit
# ============================================
