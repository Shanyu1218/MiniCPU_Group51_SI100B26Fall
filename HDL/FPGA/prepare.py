"""Assemble CPU ROMs and check the complete EGo1 pin map. No dependencies."""
from pathlib import Path
import re,sys
ROOT=Path(__file__).resolve().parent
RTL=ROOT.parent/'RTL'
sys.path.insert(0,str(RTL))
from asm import assemble

def prepare():
    xdc=(ROOT/'ego1.xdc').read_text()
    pins=re.findall(r'PACKAGE_PIN (\w+) IOSTANDARD LVCMOS33\} \[get_ports \{([^}]+)\}\]',xdc)
    ports=['clk','reset_n']+[f'sw[{j}]' for j in range(8)]+[f'led[{j}]' for j in range(16)]
    sites='P17 P15 R1 N4 M4 R2 P2 P3 P4 P5 K3 M1 L1 K6 J5 H5 H6 K1 K2 J2 J3 H4 J4 G3 G4 F6'.split()
    if pins!=list(zip(sites,ports)) or 'create_clock -name sys100 -period 10.000 [get_ports clk]' not in xdc:
        raise ValueError('Check EGo1 pins or clock against the v2.2 manual')
    print('PASS XDC source check: 26 pins, 10 ns input')
    for name in ('result','interactive'):
        source=(ROOT/(name+'.s')).read_text(encoding='utf8')
        words=assemble(source)
        if not 0<len(words)<=256: raise ValueError('ROM capacity')
        if name=='result':
            ops={s.split('#')[0].split(':')[-1].strip().split()[0] for s in source.splitlines() if s.split('#')[0].strip()}
            missing=set('add sub and or slt addi andi ori slti lw sw bne jal'.split())-ops
            if missing: raise ValueError(missing)
        raw=''.join(f'{w:08x}\n' for w in words)
        (ROOT/(name+'.txt')).write_bytes(raw.encode())
        (ROOT/(name+'.hex')).write_bytes((raw+'00000013\n'*(256-len(words))).encode())
        print(f'ROM {name}: {len(words)} instructions, padded to 256 words')

if __name__=='__main__': prepare()
