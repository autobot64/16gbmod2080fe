import sys,re,hashlib
roms={'TU104(ours)':'/mnt/user-data/uploads/2080mod/TU104.rom','Dell5000':'/mnt/user-data/uploads/Downloads/271107.rom','RazerMaxQ':'/mnt/user-data/uploads/Downloads/243357.rom'}
VEND={1:'Samsung',0xf:'Micron',6:'Hynix',0:'?'}
for name,p in roms.items():
    b=open(p,'rb').read()
    print('==',name,len(b))
    # memory configuration table: 8-byte records, byte0 = strap<<4 | 9
    best=None
    for off in range(0,len(b)-8*8):
        n=0
        while off+8*(n+1)<=len(b) and b[off+8*n]==((n<<4)|9) and n<16: n+=1
        if n>=6 and (best is None or n>best[1]): best=(off,n)
    if best:
        off,n=best
        print(' mem cfg table @0x%x entries=%d'%(off,n))
        for i in range(n):
            r=b[off+8*i:off+8*i+8]
            print('  strap',i,r.hex(),'vendor',VEND.get(r[1]>>4,hex(r[1]>>4)))
    # timing table by tail signature
    sig=bytes.fromhex('9391144444032b078000')
    hits=[m.start() for m in re.finditer(re.escape(sig),b)]
    print(' timing sig hits',len(hits),[hex(h) for h in hits[:3]])
    if len(hits)>1:
        strides=set(hits[i+1]-hits[i] for i in range(len(hits)-1)); print(' strides',sorted(strides)[:5])
