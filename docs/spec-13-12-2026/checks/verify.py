#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Kiem tra tinh toan ven cua goi dac ta WorkReflection.

Chay:  python3 checks/verify.py
Dung:  sau moi lan sua bat ky file nao trong goi, va truoc moi lan phat hanh.
Thoat 0 = goi nhat quan. Thoat 1 = co loi, KHONG duoc dung lam nen cho he thong chinh thuc.

Bo kiem nay khong doan. No chi doc cac file trong goi va doi chieu chung voi nhau.
"""
import json, re, sys, unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FAIL, WARN = [], []


def load(p):
    return json.loads((ROOT / p).read_text(encoding="utf-8"))


def fail(code, msg):
    FAIL.append(f"[{code}] {msg}")


def warn(code, msg):
    WARN.append(f"[{code}] {msg}")


sits = load("content/situations.json")
surv = load("content/survey-conditions.json")
org = load("content/survey-org.json")
o1 = load("content/options-cell1.json")
o2 = load("content/options-cell2.json")
tpl = load("content/insight-templates.json")
sca = load("rules/sca.json")
thr = load("rules/thresholds.json")
mat = load("rules/matrix.json")
cha = load("rules/chapters.json")
pre = load("rules/premium.json")
ail = load("rules/ai-layers.json")
dsp = load("rules/display.json")
sty = load("voice/style.json")

DIMS = sca["dimensions"]
AAU = sca["aau_scope"]["dimensions"]

# ---------------------------------------------------------------- thu vien
items = sits["items"]
if len(items) != sits["count"]:
    fail("SIT-1", f"so tinh huong khai bao {sits['count']} nhung co {len(items)}")

ids = [s["id"] for s in items]
dup = {i for i in ids if ids.count(i) > 1}
if dup:
    fail("SIT-2", f"ma tinh huong trung: {sorted(dup)}")

allowed = set(DIMS) | {"P", "N"}
for s in items:
    d = s.get("dim")
    if d is None:
        if not s.get("custom"):
            fail("SIT-3", f"{s['id']} khong co dim va khong phai o nhap tu do")
    elif d not in allowed:
        fail("SIT-4", f"{s['id']} co dim '{d}' khong hop le")

for d in DIMS:
    n = sum(1 for s in items if s.get("dim") == d)
    if n == 0:
        fail("SIT-5", f"tieu cau phan {d} khong co tinh huong nao")
    elif n < 3:
        warn("SIT-6", f"tieu cau phan {d} chi co {n} tinh huong")

# tieu de thuc hanh khong duoc trung nhau, va khong duoc trung tieu de lua chon cung bo
pt = {}
for s in items:
    t = s.get("ptitle")
    if not t:
        continue
    if t in pt:
        fail("SIT-7", f"tieu de thuc hanh trung: {s['id']} va {pt[t]} cung la '{t}'")
    pt[t] = s["id"]
    for o in o1["sets"].get(s.get("dim") or "", []):
        if o["t"] == t:
            fail("SIT-8", f"{s['id']} trung tieu de voi mot lua chon trong bo {s.get('dim')}")

# ---------------------------------------------------------------- khao sat
if len(surv["items"]) != 20:
    fail("SUR-1", f"khao sat dieu kien phai co 20 cau, dang co {len(surv['items'])}")
for d in DIMS:
    n = sum(1 for q in surv["items"] if q["dim"] == d)
    if n != 2:
        fail("SUR-2", f"tieu cau phan {d} co {n} cau khao sat, phai la 2")
if set(map(str, (q["id"] for q in surv["items"]))) != set(surv["condition_phrase_by_question"]):
    fail("SUR-3", "cau khao sat va cau dien giai dieu kien khong khop ma")
if len(org["items"]) != 13:
    fail("SUR-4", f"khao sat to chuc chot 13 cau, dang co {len(org['items'])}")

# ---------------------------------------------------------------- lua chon
n1 = sum(len(v) for v in o1["sets"].values())
if n1 != o1["count"]:
    fail("OPT-1", f"o 1 khai bao {o1['count']} lua chon nhung co {n1}")
for d in DIMS:
    if d not in o1["sets"]:
        fail("OPT-2", f"o 1 thieu bo lua chon cho {d}")

branches = [b["k"] for b in o2["_branches"]]
if set(o2["sets"]) != set(AAU):
    fail("OPT-3", f"o 2 phai phu dung {sorted(AAU)}, dang phu {sorted(o2['sets'])}")
for d, b in o2["sets"].items():
    if set(b) != set(branches):
        fail("OPT-4", f"o 2 cua {d} thieu nhanh: {set(branches) - set(b)}")
n2 = sum(len(b) for b in o2["sets"].values())
if n2 != len(AAU) * len(branches):
    fail("OPT-5", f"o 2 phai co {len(AAU) * len(branches)} lua chon, dang co {n2}")

culture = [d for d in DIMS if d.startswith("C")]
for d in culture:
    if d in o2["sets"]:
        fail("OPT-6", f"{d} thuoc Van hoa, khong duoc co bo o 2")

# ---------------------------------------------------------------- mau cau
if tpl.get("_status") == "not_written":
    warn("TPL-1", f"chua viet {tpl['count_required']} mau cau Dieu nhan ra, cap do 2 chua chay duoc")
else:
    miss = [t for t in tpl["slots"] if not t.get("template")]
    if miss:
        fail("TPL-2", f"con {len(miss)} mau cau chua viet")

# ---------------------------------------------------------------- nguong
nums = {k: v for k, v in thr.items() if isinstance(v, dict) and "value" in v}
if nums["need_min"]["value"] != 2:
    fail("THR-1", "need_min phai la 2 theo nguong chot 15/10")
if thr["chapter_create"]["valid_entries"] != 8 or thr["chapter_create"]["min_weeks"] != 6:
    fail("THR-2", "nguong tao chang phai la 8 ghi nhan trong 6 tuan")
if thr["chapter_switch"]["consecutive_valid_entries"] != 3:
    fail("THR-3", "nguong chuyen chang phai la 3 ghi nhan lien tiep")
if thr["label_precision_gate"]["measured_at"] != "tieu cau phan, khong phai tinh huong":
    fail("THR-4", "chi so chan phat hanh phai do o muc tieu cau phan")

# moi nguong ma luat tro toi deu phai ton tai
for name in ["need_min", "repeat_window_days", "condition_weak_threshold",
             "reread_after_disagree", "survey_stale_months", "chapter_create",
             "chapter_switch", "free_active_themes", "label_confidence"]:
    if name not in thr:
        fail("THR-5", f"thieu nguong '{name}' trong rules/thresholds.json")

if pre["free_limits"]["active_practice_themes"] != thr["free_active_themes"]["value"]:
    fail("THR-6", "gioi han chu de mien phi khong khop giua premium.json va thresholds.json")

# ---------------------------------------------------------------- quy tac hien thi
if dsp["list_max"] != 5:
    fail("DSP-1", f"list_max phai la 5, dang la {dsp['list_max']}")
if not dsp["list_rule"]["applies_to"]:
    fail("DSP-2", "list_rule khong liet ke cho nao ap dung")
if dsp["choices_screen"]["source"] != "exactly_practised_themes":
    fail("DSP-3", "man Lua chon phai lay dung chu de da va dang thuc hanh")

# ban mau trong goi phai thoa chinh quy tac tren, khong chi noi suong
_mk = sorted((ROOT / "reference").glob("mockup-*.html"))
if len(_mk) != 1:
    fail("DSP-4", f"thu muc reference phai co dung mot ban mau, dang co {len(_mk)}")
else:
    _src = _mk[0].read_text(encoding="utf-8")
    if re.search(r"\bconst TOPICS\s*=", _src):
        fail("DSP-5", f"{_mk[0].name} van con danh muc chu de viet cung o man Lua chon")
    if "function capList(" not in _src:
        fail("DSP-6", f"{_mk[0].name} chua ap quy tac 5 the moi nhat")
    for _n, _lbl in ((f"'{dsp['items'][3]['doneBadge']}'", "nhan da du 4 buoc"),):
        if _n.strip("'") not in _src:
            fail("DSP-7", f"{_mk[0].name} thieu {_lbl}")

# ---------------------------------------------------------------- may trang thai
sids = [s["id"] for s in cha["states"]]
if sids != ["no_data", "accumulating", "open", "switched"]:
    fail("CHA-1", f"may trang thai chang sai thu tu hoac thieu trang thai: {sids}")
for s in cha["states"][:2]:
    if s["shows_chapter"]:
        fail("CHA-2", f"trang thai '{s['id']}' khong duoc hien chang nao")

# ---------------------------------------------------------------- tang AI
if {l["id"]: l["runs"] for l in ail["layers"]} != {1: "on_device", 2: "on_device", 3: "server"}:
    fail("AI-1", "noi chay cua ba tang AI khong dung quyet dinh 13/12")
if ail["layers"][2]["tier"] != "premium":
    fail("AI-2", "tang viet cau phai la Premium")
for forbidden in ["Xep o ma tran", "Chon phep thu", "Cat chang", "Sinh phep thu moi"]:
    if forbidden not in ail["ai_must_not"]:
        fail("AI-3", f"thieu dieu cam '{forbidden}' trong ai-layers.json")
if not mat["cells"]["3"]["must_not_conclude"]:
    fail("AI-4", "thieu rang buoc khong ket luan o 3 la khong co nhu cau")
for c in ("3", "4"):
    if mat["cells"][c]["generates_practice"]:
        fail("AI-5", f"o {c} co nhu cau thap, khong duoc sinh de xuat thuc hanh")

# ---------------------------------------------------------------- van phong
def strings(obj, voice_map, path=""):
    """Sinh (gia tri, giong, duong dan) cho moi chuoi hien ra giao dien."""
    if isinstance(obj, dict):
        for k, v in obj.items():
            if k.startswith("_") or k in ("id", "dim", "pillar", "key", "k"):
                continue
            yield from strings(v, voice_map, f"{path}.{k}")
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            yield from strings(v, voice_map, f"{path}[{i}]")
    elif isinstance(obj, str):
        field = path.rsplit(".", 1)[-1].split("[")[0]
        yield obj, voice_map.get(field, "system"), path


SCA_RE = re.compile(sty["blocked_everywhere"]["sca_codes"]["regex"])
TOI_RE = re.compile(sty["blocked_in_system_voice"]["system_says_toi"]["regex"])


def norm(s):
    return unicodedata.normalize("NFC", s).lower()


corpus = [
    ("content/situations.json", sits["items"], sits["_voice"]),
    ("content/survey-conditions.json", surv["items"], surv["_voice"]),
    ("content/survey-org.json", org["items"], org["_voice"]),
    ("content/options-cell1.json", o1["sets"], o1["_voice"]),
    ("content/options-cell2.json", o2["sets"], o2["_voice"]),
    ("content/moods.json", load("content/moods.json")["items"], load("content/moods.json")["_voice"]),
    ("rules/display.json", dsp["items"], dsp["_voice"]),
]

for fname, blob, vmap in corpus:
    for s, voice, path in strings(blob, vmap):
        low = norm(s)
        if SCA_RE.search(s):
            fail("VOI-1", f"{fname}{path}: lo ma tieu cau phan trong chuoi hien ra: {s[:60]}")
        if "—" in s:
            fail("VOI-2", f"{fname}{path}: co dau gach ngang dai")
        for wd in sty["blocked_everywhere"]["banned_words"]["words"]:
            if norm(wd) in low:
                fail("VOI-3", f"{fname}{path}: tu bi cam '{wd}'")
        if voice != "system":
            continue
        exempt = [norm(e) for e in sty["blocked_in_system_voice"]["absolute_words"].get("exempt_phrases", [])]
        for wd in sty["blocked_in_system_voice"]["absolute_words"]["words"]:
            for m in re.finditer(r"(?<![\w])" + re.escape(norm(wd)) + r"(?![\w])", low):
                around = low[max(0, m.start() - 24): m.end() + 24]
                if any(e in around for e in exempt):
                    continue
                warn("VOI-4", f"{fname}{path}: tu tuyet doi '{wd}' trong cau he thong: {s[:60]}")
                break
        if TOI_RE.search(low):
            warn("VOI-5", f"{fname}{path}: he thong xung 'toi': {s[:60]}")
        for ph in sty["blocked_in_system_voice"]["minh_chi_nguoi_dung"]["phrases"]:
            if norm(ph) in low:
                fail("VOI-6", f"{fname}{path}: '{ph}' dung 'minh' de chi nguoi dung")
        for ph in sty["blocked_in_system_voice"]["chung_ta_gop_nhom"]["phrases"]:
            if norm(ph) in low:
                fail("VOI-7", f"{fname}{path}: 'chung ta' gop nhom: {s[:60]}")

# ---------------------------------------------------------------- ket qua
print(f"WorkReflection · kiem tra goi dac ta")
print(f"  tinh huong {len(items)} · khao sat {len(surv['items'])} + {len(org['items'])} "
      f"· lua chon {n1} + {n2} · tieu cau phan {len(DIMS)}")
for m in WARN:
    print("  canh bao  " + m)
for m in FAIL:
    print("  LOI       " + m)
print(f"\n{len(FAIL)} loi, {len(WARN)} canh bao")
if FAIL:
    print("Goi KHONG nhat quan. Khong dung lam nen cho he thong chinh thuc.")
sys.exit(1 if FAIL else 0)
