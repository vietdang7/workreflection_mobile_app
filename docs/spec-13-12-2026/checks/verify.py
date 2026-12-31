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
# Doc thang tu cac o mau, khong tin co _status dat tay: co luc slots da day
# ma _status van con "not_written", the la canh bao sai.
_written = [t for t in tpl["slots"] if t.get("template")]
if not _written:
    warn("TPL-1", f"chua viet {tpl['count_required']} mau cau Dieu nhan ra, cap do 2 chua chay duoc")
elif tpl.get("_status") == "not_written":
    fail("TPL-1", f"_status con 'not_written' nhung da co {len(_written)} mau trong slots: sua _status cho khop")
else:
    # Kiem tren CAU DA DIEN, khong chi tren khuon mau: tu cam co the nam trong chinh
    # cum tu thay vao bien, luc do khuon mau sach ma cau nguoi dung doc thi khong.
    _bands = (tpl.get("_bien_trang_thai_dieu_kien") or {}).get("cum_tu") or {}
    _absw = sty["blocked_in_system_voice"]["absolute_words"]["words"]
    _absx = sty["blocked_in_system_voice"]["absolute_words"]["exempt_phrases"]
    for _t in tpl["slots"]:
        _tx = _t.get("template") or ""
        for _bk, _bv in _bands.items():
            _full = unicodedata.normalize("NFC", _tx.replace("{trang_thai_dieu_kien}", _bv)).lower()
            for _e in _absx:
                _full = _full.replace(_e, "")
            for _w in _absw:
                if re.search(r"(?<![\w])" + re.escape(_w) + r"(?![\w])", _full):
                    fail("TPL-3", f"mau o{_t['cell']}/{_t['dim']}: tu tuyet doi '{_w}' hien ra khi dien dai '{_bk}'")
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

    # chot ngay 24/12/2026: bon viec duoi day da dung, khong duoc lui lai
    if not re.search(r"\bconst THEME_MIN\b", _src) or not re.search(r"\bconst NEED_MIN\b", _src):
        fail("DSP-8", f"{_mk[0].name} phai co ca hai nguong co ten: NEED_MIN va THEME_MIN")
    if re.search(r"same\.list\.length\s*>=\s*\d", _src):
        fail("DSP-8", f"{_mk[0].name} con viet cung so cho nguong goi ten chu de")
    if "function labelRow(" not in _src or "function guessSit(" not in _src:
        fail("DSP-9", f"{_mk[0].name} thieu buoc xac nhan nhan tinh huong cho Ghi nhanh")
    if not re.search(r"\bconst DIMNOUN\b", _src) or "DIMNOUN[domDim]" not in _src:
        fail("DSP-10", f"{_mk[0].name} con ket luan Goc nhin tong the o muc ba tru")
    if "function openFix(" not in _src or "function fbRow(" not in _src:
        fail("DSP-11", f"{_mk[0].name} nut 'Chua dung lam' chua mo duong sua dau vao")
    if "function themeName(" not in _src:
        fail("DSP-12", f"{_mk[0].name} chua gop cac duong sinh ten chu de ve mot quy tac")
    for _bad in ("Bắt đầu thực hành: ", "Thử khác đi: "):
        if _bad in _src:
            fail("DSP-12", f"{_mk[0].name} con tien to '{_bad.strip()}' trong ten chu de")

# luong Chiem nghiem sau: khong duoc viet cung danh sach tinh huong o buoc 1,
# va khong duoc loc theo tam trang. Day la hai loi da xay ra that.
if _mk:
    if "function deepPool(" not in _src:
        fail("DEEP-1", f"{_mk[0].name} thieu quy tac chon tinh huong o buoc 1, danh sach dang viet cung")
    if re.search(r"pool\s*=\s*\[\s*'[A-Z]\d-", _src):
        fail("DEEP-1", f"{_mk[0].name} con viet cung danh sach ma tinh huong cho buoc 1")
    # DAO LAI 25/12/2026: truoc day cong nay cam deepPool dinh toi tam trang. Sai.
    # Buoc 1 PHAI uu tien tinh huong hop voi cam xuc vua check-in.
    if "MOOD_DIMS" not in _src or not re.search(r"deepPool[\s\S]{0,900}?MOOD_DIMS", _src):
        fail("DEEP-2", f"{_mk[0].name} buoc 1 chua uu tien tinh huong theo cam xuc vua check-in")
    _mdoc = json.loads((ROOT / "rules" / "mood-situations.json").read_text("utf-8"))
    for _mid, _mv in _mdoc["moods"].items():
        if not _mv.get("negative", False) and _mid in ("on_ap", "hao_hung") and _mv["dims"] != ["P"]:
            fail("DEEP-3", f"cam xuc khong tieu cuc '{_mid}' phai chi lay nhom P, dang lay {_mv['dims']}")

# moi cau trong content/ui-copy.json phai co that trong mockup: bat truong hop hai ben troi khoi nhau
_uc = json.loads((ROOT / "content" / "ui-copy.json").read_text("utf-8"))
if _mk:
    for _grp in ("PILLAR_DIFFICULTY", "COND_SHAPE", "DIMNOUN", "GRP_LEAD", "FIXWHAT", "PILLARS"):
        for _k, _v in _uc[_grp]["items"].items():
            _vals = _v.values() if isinstance(_v, dict) else (_v if isinstance(_v, list) else [_v])
            for _t in _vals:
                if _t not in _src:
                    fail("COPY-1", f"ui-copy.json {_grp}.{_k} co cau khong thay trong {_mk[0].name}: {_t[:46]}")
# DIMNOUN va DIMLABEL phai noi ve cung 10 tieu cau phan
_dn = set(_uc["DIMNOUN"]["items"].keys())
if _dn != set(sca["sub_components"].keys() if "sub_components" in sca else _dn):
    fail("COPY-2", f"DIMNOUN lech danh sach tieu cau phan so voi rules/sca.json: {sorted(_dn)}")

# o 3 va o 4 dung chung mot mau nen phai GOP lai mot the, khong moi tieu cau phan mot the
if _mk and not re.search(r"\[3,\s*4\]\.forEach", _src):
    fail("INS-1", f"{_mk[0].name} chua gop the o 3 va o 4: se ra muoi the chu nghia giong het nhau")

# danh sach da loc khong duoc nhac lai ten loai tren tung the
if _mk and not re.search(r"const card\s*=\s*\(e\s*,\s*anLoai\)", _src):
    fail("JRN-1", f"{_mk[0].name} the trong danh sach da loc van nhac lai ten loai")
# tien to bi cam trong tieu de muc Hanh trinh
if _mk:
    for _p in ("Lần nhìn lại: ", "Lần đầu thử một cách khác: "):
        if _p in _src:
            fail("JRN-2", f"{_mk[0].name} con tien to '{_p.strip()}' trong tieu de muc Hanh trinh")

# man Lua chon phai khoa lua chon theo tieu cau phan, khong duoc mot bo chung cho moi chu de.
if _mk:
    if not re.search(r"const optsFor\s*=\s*k\s*=>\s*OPTIONS\[k\]", _src):
        fail("OPT-1", f"{_mk[0].name} man Lua chon khong khoa lua chon theo tieu cau phan")
_o1 = json.loads((ROOT / "content" / "options-cell1.json").read_text("utf-8"))
_need = set(DIMS) if "DIMS" in dir() else {"S1","S2","S3","C1","C2","C3","A1","A2","A3","A4"}
_missing = _need - set(_o1["sets"].keys())
if _missing:
    fail("OPT-2", f"options-cell1.json thieu bo lua chon cho: {sorted(_missing)}")
for _k, _v in _o1["sets"].items():
    for _o in _v:
        if _o.get("f", "").lower().startswith("hợp khi"):
            fail("OPT-3", f"options-cell1.json set {_k}: truong f da mo bang 'Hop khi', se bi lap khi app ghep them tien to")

# moi tinh huong co truong boundary phai tro toi mot MA TINH HUONG co that.
# Sai ma thi bo kiem thu phan loai hong lang le.
_sids = {x["id"] for x in sits["items"]}
for _x in sits["items"]:
    _b = _x.get("boundary")
    if not _b:
        continue
    _refs = re.findall(r"\(([A-Z]\d-[A-Z]?\d+)\)", _b)
    if not _refs:
        fail("BND-1", f"{_x['id']}: boundary khong tro toi ma tinh huong nao, bo kiem thu phan loai khong lay duoc cap")
    for _r in _refs:
        if _r not in _sids:
            fail("BND-1", f"{_x['id']}: boundary tro toi '{_r}' nhung khong co tinh huong nao mang ma do")

# hai nguong phai co ten rieng trong thresholds.json, khong duoc gop lai lam mot
if "theme_name_min" not in thr:
    fail("THR-1", "thresholds.json thieu theme_name_min (chot 24/12/2026)")
elif thr["theme_name_min"]["value"] <= thr["need_min"]["value"]:
    fail("THR-1", "theme_name_min phai lon hon need_min: goi ten can bang chung day hon xep o")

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
        if voice == "internal":
            continue  # truong noi bo (vi du situations.boundary): dev doc, nguoi dung khong.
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
        # Ngoai danh sach cum co san: bat truong hop mot cau he thong vua goi
        # nguoi doc la "ban" vua dung "minh" cho chinh ho. Day la loi tron ngoi.
        # Tha cho cac thanh ngu, nơi "minh" khong phai dai tu chi nguoi doc.
        _low = s.lower()
        if re.search(r"(?<![\w])bạn(?![\w])", _low):
            for m in re.finditer(r"(?<![\w])mình(?![\w])", _low):
                lead = _low[max(0, m.start() - 14): m.end()]
                if any(e in lead for e in ("một mình", "chính mình", "bản thân mình", "thu mình")):
                    continue
                fail("VOI-6", f"{fname}{path}: cau vua goi 'ban' vua dung 'minh' cho ho: {s[:60]}")
                break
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
