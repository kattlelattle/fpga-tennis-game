# makes the 3d perspective court (court3d_320_9.mif) and the perspective lookup table (persp_lut.sv)
# game logic stays in flat court units: cx = along the court (player near cx~65, opponent cx~255),
# cy = across the court (sidelines 35 and 225). Camera sits behind the player.
import numpy as np
from PIL import Image
W, H = 320, 240
CAM = 60          # depth D = cx + CAM
A = 20010.0       # screen row: sy = HOR + A / D
HOR = 12.5
SX = 143.75       # screen px per court unit across: s = SX / D
def sy_of(cx): return HOR + A / (cx + CAM)
def s_of(cx): return SX / (cx + CAM)

# lookup table for the hardware
lines = ["// perspective lookup for the 3d view, made by tools/make_3d.py",
         "// cx = court position along the court (0..319)",
         "// sy = screen row of the ground at that cx, s = screen px per court unit across, times 256",
         "module persp_lut(input logic [8:0] cx, output logic [7:0] sy, output logic [9:0] s);",
         "    always_comb begin", "        case (cx)"]
for cx in range(320):
    sy = int(round(min(239, sy_of(cx)))); s = int(round(min(1023, s_of(cx) * 256)))
    lines.append(f"            9'd{cx}: begin sy = 8'd{sy}; s = 10'd{s}; end")
lines += ["            default: begin sy = 8'd239; s = 10'd0; end", "        endcase", "    end", "endmodule", ""]
open('../rtl/persp_lut.sv', 'w').write("\n".join(lines))

# court geometry in court units
BASE0, BASE1, NET = 50, 270, 160
SIDE0, SIDE1 = 11, 249   # doubles lines (alleys are out)
SING0, SING1 = 35, 225   # singles lines, the ball is out past these (ball_datapath OUT_TOP/OUT_BOT)
SVC0, SVC1 = 101, 219
MID = 130
LW = 0.9  # line half width in court units
GRASS = (3, 5, 1); RUNOFF = (2, 4, 1); LINE = (7, 7, 7)
def ground(cx, cy):
    inside_x = BASE0 - LW <= cx <= BASE1 + LW
    def near(v, a): return abs(v - a) <= LW
    if inside_x and SIDE0 - LW <= cy <= SIDE1 + LW:
        if near(cy, SIDE0) or near(cy, SIDE1) or near(cy, SING0) or near(cy, SING1): return LINE
        if near(cx, BASE0) or near(cx, BASE1): return LINE
        if SING0 <= cy <= SING1 and (near(cx, SVC0) or near(cx, SVC1)): return LINE
        if SVC0 <= cx <= SVC1 and near(cy, MID): return LINE
        if near(cx, BASE0) and abs(cy - MID) < 3: return LINE
        return GRASS
    return RUNOFF
rng = np.random.default_rng(7)
img = np.zeros((H, W, 3), dtype=int)
SS = 4
for Y in range(H):
    for X in range(W):
        if Y < 25: img[Y, X] = (0, 0, 0); continue
        acc = np.zeros(3); n = 0
        for sy in range(SS):
            for sx in range(SS):
                yy = Y + (sy + 0.5) / SS; xx = X + (sx + 0.5) / SS
                D = A / (yy - HOR); cx = D - CAM; s = SX / D; cy = MID + (xx - 160) / s
                if cx > 300 or cy < -30 or cy > 290:
                    c = None
                else:
                    c = ground(cx, cy)
                if c is None: c = (-1, -1, -1)
                acc += c; n += 1
        avg = acc / n
        if avg[0] < 0:  # stands with crowd
            base = np.array([1, 1, 2])
            if rng.random() < 0.35: base = rng.choice([(5, 2, 1), (6, 6, 5), (2, 3, 6), (6, 5, 1), (4, 1, 3)])
            img[Y, X] = base
        else:
            img[Y, X] = np.clip(np.rint(avg), 0, 7)
# net: a band standing on cx = NET, 9 court units high, a bit wider than the doubles lines
ny = sy_of(NET); ns = s_of(NET); top = ny - 9 * ns
x0 = 160 + (SIDE0 - 6 - MID) * ns; x1 = 160 + (SIDE1 + 6 - MID) * ns
for Y in range(int(np.floor(top)), int(np.ceil(ny)) + 1):
    for X in range(int(np.floor(x0)), int(np.ceil(x1)) + 1):
        if Y <= int(np.floor(top)) + 1: img[Y, X] = (7, 7, 7)       # white tape
        elif X <= int(x0) + 1 or X >= int(x1) - 1: img[Y, X] = (3, 3, 3)  # posts
        elif (X + Y) % 2 == 0: img[Y, X] = (5, 5, 5)                # mesh
img[:25] = 0
with open('../court3d_320_9.mif', 'w') as f:
    f.write('WIDTH=9;\nDEPTH=76800;\n\nADDRESS_RADIX=UNS;\nDATA_RADIX=HEX;\n\nCONTENT BEGIN\n')
    for Y in range(H):
        for X in range(W):
            r, g, b = img[Y, X]
            f.write(f'{Y * W + X} : {(r << 6) | (g << 3) | b:X};\n')
    f.write('END;\n')
np.save('court3d.npy', img)
Image.fromarray((img * 255 // 7).astype('uint8')).resize((W * 3, H * 3), Image.NEAREST).save('court3d_preview.png')
print('near baseline row', sy_of(BASE0), 'far baseline row', sy_of(BASE1), 'net row', ny)
