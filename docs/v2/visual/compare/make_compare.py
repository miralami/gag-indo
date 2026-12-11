"""Before/after slider page generator (base for design comparisons).

Usage:  python docs/v2/visual/compare/make_compare.py docs/v2/visual/compare/v9_vs_v9_1.json
Config JSON: {"title","subtitle","before_label","after_label","out","pairs":[{"name","before","after","notes":[...]}]}
Image paths are relative to the config file. Before and after of one pair must have the same size.
Output is one self-contained HTML (images embedded as base64): slider, side-by-side toggle, per-screen notes.
"""
import base64, json, sys, pathlib

def b64(p):
    return "data:image/jpeg;base64," + base64.b64encode(p.read_bytes()).decode()

cfg_path = pathlib.Path(sys.argv[1]).resolve()
cfg = json.loads(cfg_path.read_text(encoding="utf-8"))
base = cfg_path.parent
data = {p["name"]: {"a": b64(base / p["before"]), "b": b64(base / p["after"]), "n": p.get("notes", [])} for p in cfg["pairs"]}
tabs = "".join(f'<button class="tab" data-k="{k}">{k}</button>' for k in data)
html = """<!DOCTYPE html><html lang="id"><head><meta charset="utf-8"><title>__TITLE__</title><style>
body{margin:0;background:#1d2418;color:#fff3d2;font-family:system-ui,sans-serif;padding:20px}
h1{font-size:20px;margin:0 0 4px}p.s{margin:0 0 14px;color:#cdbf98;font-size:14px}
.bar{display:flex;gap:8px;margin-bottom:14px;flex-wrap:wrap}
button{background:#3a2a1c;color:#fff3d2;border:2px solid #f2b92c;border-radius:10px;padding:7px 14px;font-weight:700;cursor:pointer}
button.on{background:#f2b92c;color:#2b2118}
.wrap{position:relative;max-width:960px;border:3px solid #2b2118;border-radius:10px;overflow:hidden;user-select:none;touch-action:none}
.wrap img{display:block;width:100%}.top{position:absolute;inset:0;clip-path:inset(0 50% 0 0)}
.hd{position:absolute;top:0;bottom:0;width:4px;background:#ffd23f;left:50%;transform:translateX(-2px);cursor:ew-resize}
.hd:after{content:"\\2194";position:absolute;top:50%;left:50%;transform:translate(-50%,-50%);background:#ffd23f;color:#2b2118;border-radius:50%;width:34px;height:34px;display:flex;align-items:center;justify-content:center;font-weight:900}
.lb{position:absolute;top:10px;padding:3px 10px;border-radius:999px;font-weight:800;font-size:13px;background:#2b2118;color:#ffd23f;border:2px solid #ffd23f}
.side{display:none;grid-template-columns:1fr 1fr;gap:12px;max-width:1500px}.side img{width:100%;border:3px solid #2b2118;border-radius:10px}.side h3{margin:0 0 6px;font-size:14px}
ul{margin:14px 0 0;padding-left:20px;max-width:900px;line-height:1.6}
</style></head><body><h1>__TITLE__</h1><p class="s">__SUB__</p>
<div class="bar">__TABS__<button id="mode">Tampilan berdampingan</button></div>
<div class="wrap" id="w"><img id="ia" alt="after"><div class="top" id="t"><img id="ib" alt="before"></div><span class="lb" style="left:10px">__BL__</span><span class="lb" style="right:10px">__AL__</span><div class="hd" id="h"></div></div>
<div class="side" id="s"><div><h3>__BL__</h3><img id="sb"></div><div><h3>__AL__</h3><img id="sa"></div></div><ul id="n"></ul>
<script>const D=__DATA__;const $=i=>document.getElementById(i);let side=false;
function show(k){const d=D[k];$("ib").src=d.a;$("ia").src=d.b;$("sb").src=d.a;$("sa").src=d.b;$("n").innerHTML=d.n.map(x=>"<li>"+x+"</li>").join("");document.querySelectorAll(".tab").forEach(b=>b.classList.toggle("on",b.dataset.k==k));set(50)}
function set(p){p=Math.max(0,Math.min(100,p));$("t").style.clipPath="inset(0 "+(100-p)+"% 0 0)";$("h").style.left=p+"%"}
let drag=false;const w=$("w");function mv(e){if(!drag)return;const r=w.getBoundingClientRect();set((e.clientX-r.left)/r.width*100)}
w.addEventListener("pointerdown",e=>{drag=true;mv(e)});addEventListener("pointerup",()=>drag=false);addEventListener("pointermove",mv);
document.querySelectorAll(".tab").forEach(b=>b.onclick=()=>show(b.dataset.k));
$("mode").onclick=()=>{side=!side;$("w").style.display=side?"none":"block";$("s").style.display=side?"grid":"none";$("mode").textContent=side?"Tampilan geser":"Tampilan berdampingan"};
show(Object.keys(D)[0]);</script></body></html>"""
for k, v in {"__TITLE__": cfg["title"], "__SUB__": cfg.get("subtitle", ""), "__TABS__": tabs, "__BL__": cfg["before_label"], "__AL__": cfg["after_label"], "__DATA__": json.dumps(data)}.items():
    html = html.replace(k, v)
out = base / cfg["out"]
out.write_text(html, encoding="utf-8")
print("wrote", out, len(html))
