import sys,struct
d=open(sys.argv[1],'rb').read()
print(len(d), d[:2].hex())
# find BIT
i=d.find(b'\xff\xb8BIT\x00')
print('BIT at',hex(i))
ver,hdr,esz,cnt=struct.unpack_from('<HBBB',d,i+6)[0:4] if False else (0,0,0,0)
hdrsz=d[i+8+0]; 
# BIT header: id(2) sig(4) version(2) hdrsize(1) entrysize(1) entrycount(1) checksum(1)
bver=struct.unpack_from('<H',d,i+6)[0]; hs=d[i+8]; es=d[i+9]; ec=d[i+10]
print('bit ver',bver,'hs',hs,'es',es,'ec',ec)
ents={}
for k in range(ec):
    o=i+hs+k*es
    tok=chr(d[o]); v=d[o+1]; ln=struct.unpack_from('<H',d,o+2)[0]; ptr=struct.unpack_from('<H',d,o+4)[0]
    print(tok,v,ln,hex(ptr))
    ents[tok]=(v,ln,ptr)
import json
for t in 'M':
    if t in ents:
        v,ln,p=ents[t]
        print('M raw',d[p:p+ln].hex(' '))
