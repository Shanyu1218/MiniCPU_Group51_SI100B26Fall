from pathlib import Path
import subprocess, sys
from asm import assemble
assert assemble('addi x1,x0,-1\nsw x1,4(x0)\nbeq x0,x0,-4\njal x0,0')==[0xfff00093,0x00102223,0xfe000ee3,0x6f]
for s in ('addi x32,x0,0','slli x1,x0,32','beq x0,x0,2','addi x1,x0,2048','jal x0,missing'):
    try: assemble(s)
    except ValueError: continue
    raise AssertionError(s)
def run(*args): subprocess.run(args,check=True)
assert assemble('loop: addi x1,x0,-0x1 # test\nbne x1,x0,loop\nend: .word 0x00100073')==[0xfff00093,0xfe009ee3,0x00100073]
run(sys.executable,'asm.py','demo.s','demo.txt')
w=Path('demo.txt').read_text().splitlines()
assert len(w)==68 and all(len(x)==8 for x in w)
Path('program.hex').write_text('\n'.join(w+['00000013']*(256-len(w)))+'\n')
print('Assembler checks passed. ROM ready.')
if '--asm-only' in sys.argv: sys.exit(0)
run('verilator','--binary','--timing','-Wno-fatal','--top-module','tb','cpu.sv','tb.sv')
run('./obj_dir/Vtb')
