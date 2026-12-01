# makes voice_rom.mif and voice_table.sv from the recorded words (m4a files from a phone)
# usage: python make_voice.py <folder with Love.m4a, Fifteen.m4a, ...>   (needs ffmpeg)
import sys, subprocess, numpy as np
words=["Love","Fifteen","Thirty","Forty","Deuce","Advantage","Game","Set","And","Match","First","Second","All","Human","Computer"]
folder=sys.argv[1] if len(sys.argv)>1 else "."
data=[]; table=[]
for w in words:
    raw=subprocess.run(["ffmpeg","-loglevel","error","-i",f"{folder}/{w}.m4a","-ac","1","-ar","8000","-f","s16le","-"],capture_output=True).stdout
    a=np.frombuffer(raw,dtype=np.int16).astype(float); a-=a.mean()
    env=np.convolve(np.abs(a),np.ones(160)/160,mode='same')
    above=env>env.max()*0.25                       # the spoken part
    s=max(np.argmax(above)-480,0); e=min(len(a)-np.argmax(above[::-1])+960,len(a))  # keep 60 ms before, 120 ms after
    c=a[s:e]; ce=env[s:e]; floor=np.percentile(env,50)
    gate=np.convolve(np.clip((ce-1.5*floor)/(1.5*floor),0.15,1.0),np.ones(80)/80,mode='same')  # turn room noise down
    c=c*gate; c=c/np.max(np.abs(c))*0.95
    c[:80]*=np.linspace(0,1,80); c[-80:]*=np.linspace(1,0,80)
    q=np.clip(np.round(c*127),-127,127).astype(int)
    table.append((len(data),len(q))); data+=list(q)
DEPTH=65536
assert len(data)<=DEPTH
with open('voice_rom.mif','w') as f:
    f.write(f"WIDTH=8;\nDEPTH={DEPTH};\n\nADDRESS_RADIX=UNS;\nDATA_RADIX=HEX;\n\nCONTENT BEGIN\n")
    for i,v in enumerate(data): f.write(f"{i} : {v & 0xFF:02X};\n")
    f.write(f"[{len(data)}..{DEPTH-1}] : 00;\nEND;\n")
L=["// where each recorded word starts in voice_rom.mif and how many 8 kHz samples it has (made by tools/make_voice.py)",
   "// 0 love, 1 fifteen, 2 thirty, 3 forty, 4 deuce, 5 advantage, 6 game, 7 set, 8 and, 9 match,",
   "// 10 first, 11 second, 12 all, 13 human, 14 computer, 15 = end of the call",
   "module voice_table(input logic [3:0] word, output logic [15:0] start, output logic [15:0] len);",
   "    always_comb begin","        case (word)"]
for i,(s0,n) in enumerate(table): L.append(f"            4'd{i}: begin start = 16'd{s0}; len = 16'd{n}; end // {words[i].lower()}")
L+=["            default: begin start = 16'd0; len = 16'd0; end","        endcase","    end","endmodule",""]
open('voice_table.sv','w').write("\n".join(L))
