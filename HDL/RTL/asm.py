import re, sys
from pathlib import Path

R='add sll slt sltu xor srl or and'.split()
I='addi slli slti sltiu xori srli ori andi'.split()
L='lb lh lw - lbu lhu'.split()
S='sb sh sw'.split()
B='beq bne - - blt bge bltu bgeu'.split()
def reg(x):
    if not re.fullmatch(r'x([0-9]|[12][0-9]|3[01])',x):
        raise ValueError('register '+x)
    return int(x[1:])
def bits(v,k,align=1):
    if v%align or not -(1<<(k-1))<=v<(1<<(k-1)):
        raise ValueError('range/alignment '+str(v))
    return v&((1<<k)-1)
def encode(pc,line,labels):
    op,*args=re.split(r'[\s,()]+',line.strip().rstrip(')'))
    if op=='.word':
        v=int(args[0],0)
        if len(args)!=1 or not -(1<<31)<=v<1<<32: raise ValueError('word')
        return v&0xffffffff
    def rel(s,k):
        return bits(labels[s]-pc if s in labels else int(s,0),k,4)
    if op in R+['sub','sra']:
        d,a,b=map(reg,args)
        f=0 if op=='sub' else 5 if op=='sra' else R.index(op)
        return (int(op in ['sub','sra'])<<30)|(b<<20)|(a<<15)|(f<<12)|(d<<7)|51
    if op in I+['srai']:
        d,a,n=args
        f=5 if op=='srai' else I.index(op)
        v=int(n,0)
        if f in (1,5):
            if not 0<=v<32: raise ValueError('shift')
            if op=='srai': v+=1024
        return (bits(v,12)<<20)|(reg(a)<<15)|(f<<12)|(reg(d)<<7)|19
    if op in L+S+['jalr'] and op!='-':
        d,n,a=args
        v=bits(int(n,0),12)
        if op in S:
            return ((v>>5)<<25)|(reg(d)<<20)|(reg(a)<<15)|(S.index(op)<<12)|((v&31)<<7)|35
        return (v<<20)|(reg(a)<<15)|(reg(d)<<7)|(103 if op=='jalr' else (L.index(op)<<12)|3)
    if op in B and op!='-':
        a,b,s=args
        v=rel(s,13)
        return ((v>>12)<<31)|(((v>>5)&63)<<25)|(reg(b)<<20)|(reg(a)<<15)|(B.index(op)<<12)|(((v>>1)&15)<<8)|(((v>>11)&1)<<7)|99
    if op=='jal':
        d,s=args
        v=rel(s,21)
        return ((v>>20)<<31)|(((v>>1)&1023)<<21)|(((v>>11)&1)<<20)|(v&0xff000)|(reg(d)<<7)|111
    if op in ('lui','auipc'):
        d,n=args
        v=int(n,0)
        if not -(1<<19)<=v<(1<<20): raise ValueError('upper immediate')
        return ((v&0xfffff)<<12)|(reg(d)<<7)|(55 if op=='lui' else 23)
    raise ValueError(op)
def assemble(source):
    labels,lines={},[]
    for k,line in enumerate(source.splitlines(),1):
        s=line.partition('#')[0].strip()
        if ':' in s:
            label,s=map(str.strip,s.split(':',1))
            if not label.isidentifier() or label in labels: raise ValueError(label)
            labels[label]=4*len(lines)
        if s: lines.append((k,s))

    words=[]
    for k,s in lines:
        try: words.append(encode(4*len(words),s,labels))
        except ValueError as e: raise ValueError(f'line {k}: {s}') from e
    return words
if __name__=='__main__':
    w=assemble(Path(sys.argv[1]).read_text(encoding='utf-8'))
    Path(sys.argv[2]).write_text(''.join(f'{n:08x}\n' for n in w),encoding='ascii')
