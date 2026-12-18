#!/usr/bin/env bash
# 스킬 구조 검사: 프런트매터 키 중복, description 길이, references 문서의 참조 누락과 깨진 참조를 확인한다.
ROOT=$(cd "$(dirname "$0")/.." && pwd)
python3 -I - "$ROOT/skills" <<'PY'
import pathlib, re, sys

skills = pathlib.Path(sys.argv[1])
fails = []
total = 0
texts = {p: p.read_text(encoding="utf-8") for p in skills.rglob("*.md")}

for skill_md in sorted(skills.glob("*/SKILL.md")):
    name = skill_md.parent.name
    parts = texts[skill_md].split("---", 2)
    front = parts[1] if len(parts) == 3 else ""
    for key in ("name", "description"):
        count = len(re.findall(rf"^{key}:", front, re.M))
        if count != 1:
            fails.append(f"{name}: 프런트매터 {key} 키가 {count}개")
    m = re.search(r'^description:\s*"?(.*?)"?\s*$', front, re.M)
    desc = m.group(1) if m else ""
    total += len(desc)
    if len(desc) > 400:
        fails.append(f"{name}: description {len(desc)}자 (한도 400자)")

    for ref in sorted(skill_md.parent.glob("references/*.md")):
        mentioned = any(ref.name in t for p, t in texts.items() if p != ref)
        if not mentioned:
            fails.append(f"{name}: references/{ref.name}를 가리키는 문서가 없음")

for path, text in texts.items():
    for m in re.finditer(r"(?:(?:\.\./)?([a-z-]+)/)?references/([A-Za-z0-9_.-]+\.md)", text):
        owner = skills / m.group(1) if m.group(1) and (skills / m.group(1)).is_dir() else next(
            (p for p in [path.parent, *path.parents] if (p / "SKILL.md").exists()), path.parent)
        if not (owner / "references" / m.group(2)).exists():
            fails.append(f"{path.relative_to(skills)}: 없는 문서를 가리킴 {m.group(0)}")

if total > 3000:
    fails.append(f"description 합계 {total}자 (한도 3000자)")

for f in fails:
    print("FAIL", f)
print(f"description 합계 {total}자")
sys.exit(1 if fails else 0)
PY
rc=$?
[ "$rc" -eq 0 ] && echo "all passed" || echo "failed"
exit "$rc"
