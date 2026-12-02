#!/usr/bin/env python3
"""출력 예산이 있는 검색. 결과가 많으면 매치 대신 파일별 개수만 보여 준다.

텍스트 검색은 ripgrep, 구조 검색(--ast)은 ast-grep을 쓴다.

사용:
  search.py PATTERN [PATH...] [--budget N] [-C N] [--glob GLOB] [-- rg 추가 인자...]
  search.py --ast PATTERN --lang LANG [PATH...] [--budget N]

예:
  search.py 'def load_config' src
  search.py 'TODO|FIXME' --glob '*.ts' --budget 20
  search.py --ast 'fetch($URL, $$$)' --lang ts src
  search.py 'useEffect' -- -t ts -w
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from collections import Counter

COL = 160


def clip(s: str) -> str:
    s = s.rstrip("\n")
    return s if len(s) <= COL else s[: COL - 1] + "…"


def summarize(counts: Counter, total: int, budget: int, hint: str) -> None:
    print(f"# 매치 {total}개 / 파일 {len(counts)}개: 예산({budget}) 초과라 파일별 개수만 보여 줍니다.")
    for path, n in counts.most_common(30):
        print(f"{n:>5}  {path}")
    if len(counts) > 30:
        print(f"# … 파일 {len(counts) - 30}개 더")
    print(f"# 좁히기: {hint}")


def run_rg(args, extra: list[str]) -> int:
    if shutil.which("rg") is None:
        print("! ripgrep(rg)이 필요합니다. 설치: brew install ripgrep", file=sys.stderr)
        return 2
    base = ["rg", "--no-heading", "--color=never", "--max-columns", str(COL),
            "--max-columns-preview"]
    if args.glob:
        for g in args.glob:
            base += ["--glob", g]
    base += extra
    paths = args.paths or ["."]

    cnt = subprocess.run(base + ["--count-matches", "-e", args.pattern, "--", *paths],
                         capture_output=True, text=True)
    if cnt.returncode == 2:
        print(cnt.stderr.strip(), file=sys.stderr)
        return 2
    counts: Counter = Counter()
    for line in cnt.stdout.splitlines():
        path, _, n = line.rpartition(":")
        if n.isdigit():
            counts[path or "(stdin)"] += int(n)
    total = sum(counts.values())
    if total == 0:
        print("# 매치 없음")
        return 1
    if total > args.budget:
        summarize(counts, total, args.budget,
                  "경로 지정, --glob, -w(단어 단위), -t <언어>, 더 구체적인 패턴, 또는 --budget 상향")
        return 0

    cmd = base + ["-n", "-e", args.pattern]
    if args.context:
        cmd += ["-C", str(args.context)]
    out = subprocess.run(cmd + ["--", *paths], capture_output=True, text=True)
    lines = out.stdout.splitlines()
    limit = args.budget * (1 + 2 * args.context) + 20
    for line in lines[:limit]:
        print(clip(line))
    if len(lines) > limit:
        print(f"# … {len(lines) - limit}줄 생략")
    return 0


def run_ast(args) -> int:
    if shutil.which("ast-grep") is None:
        print("! ast-grep이 필요합니다. 설치: brew install ast-grep", file=sys.stderr)
        return 2
    if not args.lang:
        print("! --ast에는 --lang이 필요합니다(예: ts, tsx, js, py, go, rs, java, kt)", file=sys.stderr)
        return 2
    cmd = ["ast-grep", "run", "-p", args.pattern, "-l", args.lang, "--json=stream"]
    if args.glob:
        for g in args.glob:
            cmd += ["--globs", g]
    # 대상 레포나 상위 디렉터리의 sgconfig.yml(customLanguages의 네이티브 라이브러리 등)을
    # 읽지 않도록, 직접 만든 빈 설정을 -c로 고정하고 빈 임시 디렉터리에서 절대 경로로 실행한다.
    cmd += ["--", *(os.path.abspath(p) for p in (args.paths or ["."]))]
    with tempfile.TemporaryDirectory() as empty:
        cfg = os.path.join(empty, "sgconfig.yml")
        with open(cfg, "w") as f:
            f.write("ruleDirs: []\n")
        cmd[2:2] = ["-c", cfg]
        proc = subprocess.run(cmd, capture_output=True, text=True, cwd=empty)
    if proc.returncode not in (0, 1) and not proc.stdout:
        print(proc.stderr.strip()[:800], file=sys.stderr)
        return 2
    matches = [json.loads(l) for l in proc.stdout.splitlines() if l.strip()]
    for m in matches:
        m["file"] = os.path.relpath(m["file"])
    if not matches:
        print("# 매치 없음")
        return 1
    if len(matches) > args.budget:
        summarize(Counter(m["file"] for m in matches), len(matches), args.budget,
                  "경로 지정, --glob, 더 구체적인 패턴(인자·호출 대상 고정), 또는 --budget 상향")
        return 0
    for m in matches:
        s = m["range"]["start"]["line"] + 1
        e = m["range"]["end"]["line"] + 1
        rng = f"{s}" if s == e else f"{s}-{e}"
        first = m["lines"].splitlines()[0].strip() if m["lines"].strip() else ""
        caps = m.get("metaVariables", {}).get("single", {})
        cap = "  ".join(f"${k}={clip(v['text'])[:60]}" for k, v in caps.items())
        print(clip(f"{m['file']}:{rng}: {first}" + (f"   [{cap}]" if cap else "")))
    return 0


def main() -> int:
    argv = sys.argv[1:]
    extra: list[str] = []
    if "--" in argv:
        i = argv.index("--")
        argv, extra = argv[:i], argv[i + 1:]
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("pattern")
    ap.add_argument("paths", nargs="*")
    ap.add_argument("--budget", type=int, default=40, help="본문을 보여 줄 최대 매치 수(기본 40)")
    ap.add_argument("-C", "--context", type=int, default=0, help="매치 앞뒤 줄 수(rg 전용, 기본 0)")
    ap.add_argument("--glob", action="append", help="파일 필터. 여러 번 지정 가능")
    ap.add_argument("--ast", action="store_true", help="ast-grep 구조 검색")
    ap.add_argument("--lang", help="--ast 대상 언어")
    args = ap.parse_args(argv)
    return run_ast(args) if args.ast else run_rg(args, extra)


if __name__ == "__main__":
    sys.exit(main())
