import struct,json
d=open('out/data.glb','rb').read();n=struct.unpack('<I',d[12:16])[0];J=json.loads(d[20:20+n]);f=lambda v,k=3:f'{v:.{k}f}'.rstrip('0').rstrip('.') or '0'
R=[]
for x in J['nodes']:
    a,b,_=x['name'].split('|');R.append(' '.join([a,b]+[f(v) for v in x['translation']]+[f(v,5) for v in x['rotation']]+[f(v) for v in x['scale']]))
S='\n'.join(R);parts=[];cur=[]
for r in R:
    cur.append(r)
    if sum(map(len,cur))>60000:parts.append('\n'.join(cur));cur=[]
if cur:parts.append('\n'.join(cur))
def ints(v):
    p=0;o=[]
    for q in v:t=q-p;p=q;o.append(struct.pack('>I',((t<<1)^(t>>31))&0xffffffff))
    return b''.join(bytes(o[i][c] for i in range(len(o))) for c in range(4))
st=lambda s:struct.pack('<I',len(s.encode()))+s.encode()
ch=lambda n,b:n+struct.pack('<III',0,len(b),0)+b
N=len(parts);refs=list(range(1,N+1))
# satu Folder (ref 0) berisi StringValue
o=b'<roblox!\x89\xff\r\n\x1a\n'+struct.pack('<Hii',0,2,N+1)+b'\0'*8
o+=ch(b'INST',struct.pack('<i',0)+st('Folder')+b'\0'+struct.pack('<i',1)+ints([0]))+ch(b'INST',struct.pack('<i',1)+st('StringValue')+b'\0'+struct.pack('<i',N)+ints(refs))
o+=ch(b'PROP',struct.pack('<i',0)+st('Name')+b'\1'+st('V5_Data2'))+ch(b'PROP',struct.pack('<i',1)+st('Name')+b'\1'+b''.join(st(f'D{i:02}') for i in range(N)))+ch(b'PROP',struct.pack('<i',1)+st('Value')+b'\1'+b''.join(st(p) for p in parts))
o+=ch(b'PRNT',b'\0'+struct.pack('<i',N+1)+ints([0]+refs)+ints([-1]+[0]*N))+ch(b'END\0',b'</roblox>')
open('out/data.rbxm','wb').write(o);print(len(R),N,len(o),R[258])
