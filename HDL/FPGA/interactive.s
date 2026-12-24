# SW7:4 = A, SW3:0 = B. Display [input, A*B] with one atomic store.
sample: lw x1,248(x0)
andi x2,x1,15
srli x3,x1,4
addi x4,x0,0
beq x2,x0,display
again: add x4,x4,x3
addi x2,x2,-1
bne x2,x0,again
display: slli x5,x1,8
or x5,x5,x4
sw x5,252(x0)
jal x0,sample
