"""Run board RTL and the existing two-core regression. Use --icarus for a local pre-check."""
from prepare import ROOT,RTL,prepare
from pathlib import Path
import os,shutil,sys,subprocess,re

def run(argv,cwd,log):
    print('>',*map(str,argv),flush=True)
    p=subprocess.run(argv,cwd=cwd,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
    output=p.stdout.decode(errors='replace')
    log.write(output)
    if p.returncode:
        print(output[-3500:])
        raise SystemExit(f'failed with status {p.returncode}')
    return output

def windows_ivl(top,src,work,log):
    # MSYS2's iverilog driver can crash after spawning the compiler on Windows.
    # Run the actual Icarus 13 stages, checking each exit code independently.
    lib=Path(shutil.which('iverilog')).resolve().parents[1]/'lib'/'ivl'
    modules=['system','vhdl_sys','vhdl_textio','v2005_math','va_math','v2009']
    config=['root:'+top,'basedir:'+lib.as_posix()]
    config+=['module:'+(lib/(m+'.vpi')).as_posix() for m in modules]
    config+=['generation:2012','generation:no-specify','generation:assertions',
             'generation:xtypes','generation:io-range-error','generation:no-strict-ca-eval',
             'generation:no-strict-expr-width','generation:shared-loop-index',
             'generation:no-verilog-ams','generation:icarus-misc','warnings:n',
             'ignore_missing_modules:false','out:dut.vvp','iwidth:32','widthcap:65536']
    (work/'conf').write_bytes(('\n'.join(config)+'\n').encode())
    with (work/'design.sv').open('wb') as f:
        subprocess.run([lib/'ivlpp.exe','-L',*src],cwd=work,stdout=f,check=True)
    run([lib/'ivl.exe','-Cconf','-C'+(lib/'vvp.conf').as_posix(),'--','design.sv'],work,log)

def simulate(top,src,image=None):
    work=ROOT/'build'/'sim'/sim/top
    work.mkdir(parents=True,exist_ok=True)
    if image: shutil.copyfile(image,work/'program.hex')
    with (work/'run.log').open('w',encoding='utf8') as log:
        if sim=='iverilog':
            src=[os.path.relpath(p,work).replace(chr(92),'/') for p in src]
            if '--msys-ivl' in sys.argv:
                windows_ivl(top,src,work,log)
            else:
                run(['iverilog','-g2012','-s',top,'-o','dut.vvp',*src],work,log)
            cmd=['vvp','dut.vvp']
        else:
            run(['verilator','--binary','--timing','-Wno-fatal','--top-module',top,*src],work,log)
            cmd=['./obj_dir/V'+top]
        output=run(cmd,work,log)
        passed=[s for s in output.splitlines() if s.startswith('PASS ')]
        if not passed: raise SystemExit('No PASS; inspect '+str(work/'run.log'))
        print(*passed,sep='\n')

if __name__=='__main__':
    sim='iverilog' if {'--icarus','--msys-ivl'}.intersection(sys.argv) else 'verilator'
    if not shutil.which(sim): sys.exit(sim+' missing from PATH')
    if sim=='verilator':
        version=subprocess.check_output([sim,'--version'],text=True)
        if tuple(map(int,re.search(r'(\d+)\.(\d+)',version).groups())) < (5,20):
            sys.exit('Need Verilator >= 5.020')
        print(version.strip())
    prepare()
    subprocess.run([sys.executable,'run.py','--asm-only'],cwd=RTL,check=True)
    simulate('tb',[RTL/'cpu.sv',RTL/'tb.sv'],RTL/'program.hex')
    common=[ROOT/'inputs.sv',ROOT/'tb_board.sv']
    simulate('tb_smoke',common+[ROOT/'smoke.sv'])
    for name in ('result','interactive'):
        simulate('tb_'+name,common+[RTL/'cpu.sv',ROOT/'board.sv'],ROOT/(name+'.hex'))
    print('PASS all RTL checks with',sim)
