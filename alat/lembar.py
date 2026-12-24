# Menggabungkan tangkapan layar: python3 alat/lembar.py hasil.png a.png b.png ...
import sys
from PIL import Image
f=sys.argv[2:]; n=2; a=Image.new('RGB',(n*960,540*((len(f)+n-1)//n)))
for i,p in enumerate(f): a.paste(Image.open(p).convert('RGB').resize((960,540),Image.LANCZOS),(i%n*960,i//n*540))
a.save(sys.argv[1])
