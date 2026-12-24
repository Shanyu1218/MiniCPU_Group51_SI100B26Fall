# All 13 base operations. LED high byte = sum, low byte = twice the sum.
addi x1,x0,5
addi x2,x0,0
loop: add x2,x2,x1
addi x1,x1,-1
bne x1,x0,loop
sw x2,0(x0)
lw x3,0(x0)
add x4,x3,x2
sub x5,x4,x3
bne x5,x2,fail
addi x6,x0,15
bne x2,x6,fail
slt x7,x2,x4
slti x8,x4,31
and x9,x7,x8
addi x10,x0,1
bne x9,x10,fail
ori x11,x9,16
andi x11,x11,17
addi x12,x0,17
bne x11,x12,fail
slli x13,x2,8
or x14,x13,x4
jal x0,show
sw x0,252(x0)
sw x0,252(x0)
show: sw x14,252(x0)
done: jal x0,done
fail: addi x14,x0,-1
sw x14,252(x0)
jal x0,done
