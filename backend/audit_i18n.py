# -*- coding: utf-8 -*-
"""全量语言同步审计：所有模型 × 9 外语 × 结论/标签/用途/耦合报告 扫描中文残留。"""
import io, json, re, time, urllib.request

MAIN = r"C:\Users\zhang\Desktop\Codex\bin\scripts\main.gd"
SVC = r"C:\Users\zhang\Documents\仿真平台\SimWorkbench\backend\service.py"
OUT = r"C:\Users\zhang\Documents\仿真平台\SimWorkbench\backend\audit_i18n.json"

src = io.open(MAIN, encoding="utf-8").read()
svc = io.open(SVC, encoding="utf-8").read()

def block(name, s):
    i = s.index("const " + name + " := {")
    j = s.index("\n}", i)
    return s[i:j]

def kv_pairs(b):
    return dict(re.findall(r'"([^"]+)":\s*"([^"]*)"', b))

def multi_lang(b):
    out = {}
    for m in re.finditer(r'"([^"]+)":\s*\{(.*?)\}', b):
        out[m.group(1)] = dict(re.findall(r'"([a-z]+)":\s*"((?:[^"\\]|\\.)*)"', m.group(2)))
    return out

model_labels = kv_pairs(block("MODEL_LABELS", src))
model_names = multi_lang(block("MODEL_NAMES", src))
param_names = multi_lang(block("PARAM_NAMES", src))
extra = multi_lang(block("EXTRA_LABELS", src))
disc_names = multi_lang(block("DISC_NAMES", src))
disc_zh = {}
for dk, d in disc_names.items():
    z = d.get("zh")
    if z:
        disc_zh[dk] = z
i = src.index("func _parameter_label")
j = src.index("return names.get(key, key)", i)
param_zh = kv_pairs(src[i:j])

LANGS = ["en", "fr", "de", "es", "ja", "pt", "it", "ru", "ko"]
han = re.compile(r'[\u4e00-\u9fff]')

def build_map(lang):
    lm = {}
    for mid, zh in model_labels.items():
        v = (model_names.get(mid) or {}).get(lang)
        if v and zh:
            lm[zh] = v
    for k, zh in param_zh.items():
        v = (param_names.get(k) or {}).get(lang)
        if v and zh:
            lm[zh] = v
    for zh, d in extra.items():
        v = d.get(lang)
        if v:
            lm[zh] = v
    for dk, z in disc_zh.items():
        v = (disc_names.get(dk) or {}).get(lang)
        if v and z:
            lm[z] = v
    return lm

def request(payload):
    data = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    req = urllib.request.Request("http://127.0.0.1:8765/run", data=data,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=90) as r:
        return json.loads(r.read().decode("utf-8"))

def find_han(obj, path="", hits=None):
    if hits is None:
        hits = []
    if isinstance(obj, dict):
        for k, v in obj.items():
            if isinstance(v, str):
                if han.search(v):
                    hits.append((path + "/" + k, v))
            else:
                find_han(v, path + "/" + k, hits)
    elif isinstance(obj, list):
        for idx, v in enumerate(obj):
            find_han(v, "%s[%d]" % (path, idx), hits)
    return hits

# 提取耦合对（COUPLINGS 每条含 source/target 的 model）
cpl_pairs = []
cpl_block = svc[svc.index("COUPLINGS = ["):svc.index("]", svc.index("COUPLINGS = ["))]
for m in re.finditer(r'\{"id":\s*"([^"]+)".*?"source":\s*\{[^}]*?"model":\s*"([^"]+)"[^}]*\}.*?"target":\s*\{[^}]*?"model":\s*"([^"]+)"', cpl_block, re.S):
    cpl_pairs.append((m.group(1), m.group(2), m.group(3)))
if not cpl_pairs:
    # 宽松模式：逐条提取 model 出现顺序
    for ent in re.finditer(r'\{"id":\s*"([^"]+)"', cpl_block):
        pass

report = {"leaks": [], "tested": 0, "errors": []}
t0 = time.time()
for lang in LANGS:
    lm = build_map(lang)
    payload = {"workflow": [], "parameters": {}, "lang": lang, "label_map": lm}
    for mid in sorted(model_labels):
        payload["workflow"] = [mid]
        payload["parameters"] = {mid: {}}
        try:
            res = request(payload)
            hits = find_han(res)
            if hits:
                for path, text in hits:
                    report["leaks"].append({"lang": lang, "model": mid, "field": path, "text": text})
        except Exception as e:
            report["errors"].append({"lang": lang, "model": mid, "error": str(e)[:120]})
        report["tested"] += 1
    # 耦合对
    for cid, sm, tm in cpl_pairs:
        payload["workflow"] = [sm, tm]
        payload["parameters"] = {sm: {}, tm: {}}
        try:
            res = request(payload)
            hits = find_han(res)
            if hits:
                for path, text in hits:
                    report["leaks"].append({"lang": lang, "model": cid, "field": path, "text": text})
        except Exception as e:
            report["errors"].append({"lang": lang, "model": cid, "error": str(e)[:120]})
        report["tested"] += 1
    print("lang %s done, elapsed %.0fs, tested %d" % (lang, time.time() - t0, report["tested"]), flush=True)

report["elapsed_s"] = round(time.time() - t0, 1)
io.open(OUT, "w", encoding="utf-8").write(json.dumps(report, ensure_ascii=False, indent=1))
print("AUDIT_DONE leaks=%d errors=%d tested=%d" % (len(report["leaks"]), len(report["errors"]), report["tested"]), flush=True)
