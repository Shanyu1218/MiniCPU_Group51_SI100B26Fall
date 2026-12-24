"""Optional structural check. Does not implement, time or generate a bitstream."""
import os,sys,shutil,subprocess,re
from prepare import prepare,ROOT,RTL

def synth(name):
    out=ROOT/'build'/'yosys'/name
    out.mkdir(parents=True,exist_ok=True)
    sources=[ROOT/'inputs.sv']
    if name=='smoke':
        sources+=[ROOT/'smoke.sv']
        top='smoke_top'
    else:
        sources+=[RTL/'cpu.sv',ROOT/'board.sv']
        shutil.copyfile(ROOT/(name+'.hex'),out/'program.hex')
        top='board_top'
    for s in sources: shutil.copyfile(s,out/s.name)
    script='read_verilog -sv -DEGO1_XILINX '+' '.join(s.name for s in sources)
    script+=f'; synth_xilinx -family xc7 -top {top}; check -assert; stat'
    args=['-Q','-q','-l','synth.log','-p',script]
    if '--wasm' in sys.argv:
        import yowasp_yosys
        os.chdir(out)
        if yowasp_yosys.run_yosys(args): sys.exit(1)
        os.chdir(ROOT)
    else:
        subprocess.run(['yosys',*args],cwd=out,check=True)
    log=(out/'synth.log').read_text(encoding='utf8')
    if 'Found and reported 0 problems' not in log: raise RuntimeError(name)
    if name!='smoke' and not re.search(r'1\s+MMCME2_BASE\b',log): raise RuntimeError('missing MMCM')
    print('PASS xc7 structural check',name,'estimated LCs',re.findall(r'Estimated number of LCs:\s+(\d+)',log)[-1])

if __name__=='__main__':
    prepare()
    for target in ['smoke','result','interactive']: synth(target)
