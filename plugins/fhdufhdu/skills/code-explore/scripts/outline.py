#!/usr/bin/env python3
"""파일이나 디렉터리의 심볼 개요(클래스·함수·메서드와 줄 범위)를 짧게 출력한다.

본문은 읽지 않고 구조만 보여 준다. 필요한 부분은 출력된 줄 범위로 골라 읽는다.

- Python: 표준 라이브러리 ast 모듈로 정확한 시그니처를 만든다.
- 그 밖의 언어: ast-grep(tree-sitter)으로 선언 노드를 찾는다.
- ast-grep이 없으면 정규식으로 근사한다.
- 디렉터리는 ripgrep(rg --files)으로 훑어 .gitignore를 따른다.

사용:
  outline.py <파일|디렉터리>... [--max-lines N] [--max-files N] [--depth N] [--glob GLOB]
"""
from __future__ import annotations

import argparse
import ast
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from collections import defaultdict

SIG_WIDTH = 140

# ast-grep 언어 이름 -> (확장자, 선언 노드 kind)
LANGS: dict[str, tuple[tuple[str, ...], tuple[str, ...]]] = {
    "typescript": ((".ts", ".mts", ".cts"), (
        "function_declaration", "class_declaration", "abstract_class_declaration",
        "method_definition", "interface_declaration", "type_alias_declaration",
        "enum_declaration")),
    "tsx": ((".tsx",), (
        "function_declaration", "class_declaration", "method_definition",
        "interface_declaration", "type_alias_declaration", "enum_declaration")),
    "javascript": ((".js", ".jsx", ".mjs", ".cjs"), (
        "function_declaration", "generator_function_declaration",
        "class_declaration", "method_definition")),
    "go": ((".go",), ("function_declaration", "method_declaration", "type_spec")),
    "rust": ((".rs",), (
        "function_item", "function_signature_item", "struct_item", "enum_item",
        "trait_item", "impl_item", "mod_item", "macro_definition")),
    "java": ((".java",), (
        "class_declaration", "interface_declaration", "enum_declaration",
        "record_declaration", "method_declaration", "constructor_declaration")),
    "kotlin": ((".kt", ".kts"), (
        "class_declaration", "object_declaration", "function_declaration")),
    "swift": ((".swift",), (
        "class_declaration", "protocol_declaration", "function_declaration",
        "init_declaration")),
    "c": ((".c", ".h"), ("function_definition", "struct_specifier")),
    "cpp": ((".cc", ".cpp", ".cxx", ".hpp", ".hh", ".hxx"), (
        "function_definition", "class_specifier", "struct_specifier",
        "namespace_definition")),
    "csharp": ((".cs",), (
        "class_declaration", "interface_declaration", "struct_declaration",
        "enum_declaration", "record_declaration", "method_declaration",
        "constructor_declaration")),
    "ruby": ((".rb",), ("class", "module", "method", "singleton_method")),
    "php": ((".php",), (
        "class_declaration", "interface_declaration", "trait_declaration",
        "function_definition", "method_declaration")),
}
EXT_TO_LANG = {ext: lang for lang, (exts, _) in LANGS.items() for ext in exts}
PY_EXTS = (".py", ".pyi")

# 화살표 함수를 담은 최상위 const/let (JS·TS 계열)
ARROW_RULE = {"kind": "lexical_declaration",
              "inside": {"any": [{"kind": "program"}, {"kind": "export_statement"}]},
              "has": {"kind": "variable_declarator", "has": {"kind": "arrow_function"}}}

# ast-grep이 없을 때의 정규식 근사
FALLBACK_RE = re.compile(
    r"^\s*(export\s+)?(default\s+)?(pub(\(\w+\))?\s+)?"
    r"((public|private|protected|internal|static|abstract|final|async|override|open|suspend)\s+)*"
    r"(def|class|struct|enum|trait|impl|interface|type|func|fn|function|module|object|protocol|record|mod)\b"
)


def short(text: str) -> str:
    stripped = text.strip()
    line = stripped.splitlines()[0] if stripped else ""
    line = re.sub(r"\s*[{:]\s*$", "", line.rstrip())
    line = re.sub(r"\s+", " ", line)
    return line if len(line) <= SIG_WIDTH else line[: SIG_WIDTH - 1] + "…"


# ---------- Python (ast) ----------

def py_sig(node: ast.FunctionDef | ast.AsyncFunctionDef | ast.ClassDef) -> str:
    if isinstance(node, ast.ClassDef):
        bases = [ast.unparse(b) for b in node.bases]
        return f"class {node.name}" + (f"({', '.join(bases)})" if bases else "")
    prefix = "async def" if isinstance(node, ast.AsyncFunctionDef) else "def"
    sig = f"{prefix} {node.name}({ast.unparse(node.args)})"
    if node.returns is not None:
        sig += f" -> {ast.unparse(node.returns)}"
    return sig


def outline_python(path: str) -> list[tuple[int, int, int, str]]:
    with open(path, encoding="utf-8", errors="replace") as f:
        tree = ast.parse(f.read(), filename=path)
    out: list[tuple[int, int, int, str]] = []

    def walk(body, depth):
        for node in body:
            if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
                deco = "".join(f"@{ast.unparse(d)} " for d in node.decorator_list)
                start = node.decorator_list[0].lineno if node.decorator_list else node.lineno
                out.append((start, node.end_lineno or node.lineno, depth, short(deco + py_sig(node))))
                walk(node.body, depth + 1)

    walk(tree.body, 0)
    return out


# ---------- ast-grep ----------

def build_rules(langs: set[str]) -> str:
    docs = []
    for lang in sorted(langs):
        rules: list[dict] = [{"kind": k} for k in LANGS[lang][1]]
        if lang in ("typescript", "tsx", "javascript"):
            rules.append(ARROW_RULE)
        docs.append(json.dumps({"id": f"outline-{lang}", "language": lang,
                                "severity": "hint", "rule": {"any": rules}}))
    return "\n---\n".join(docs)


def outline_astgrep(paths: list[str]) -> dict[str, list[tuple[int, int, int, str]]]:
    langs = {EXT_TO_LANG[os.path.splitext(p)[1]] for p in paths}
    result: dict[str, list] = defaultdict(list)
    if not langs:
        return result
    # 대상 레포나 상위 디렉터리의 sgconfig.yml(customLanguages의 네이티브 라이브러리 등)을
    # 읽지 않도록, 직접 만든 빈 설정을 -c로 고정하고 빈 임시 디렉터리에서 절대 경로로 실행한다.
    targets = [os.path.abspath(p) for p in paths]
    with tempfile.TemporaryDirectory() as empty:
        cfg = os.path.join(empty, "sgconfig.yml")
        with open(cfg, "w") as f:
            f.write("ruleDirs: []\n")
        cmd = ["ast-grep", "scan", "-c", cfg, "--inline-rules", build_rules(langs),
               "--json=stream", "--", *targets]
        proc = subprocess.run(cmd, capture_output=True, text=True, cwd=empty)
    if proc.returncode != 0 and not proc.stdout:
        raise RuntimeError(proc.stderr.strip()[:500])
    spans: dict[str, list] = defaultdict(list)
    for line in proc.stdout.splitlines():
        m = json.loads(line)
        r = m["range"]
        spans[os.path.realpath(m["file"])].append((r["start"]["line"] + 1, r["end"]["line"] + 1,
                                 r["byteOffset"]["start"], r["byteOffset"]["end"], m["text"]))
    for file, items in spans.items():
        items.sort(key=lambda x: (x[2], -x[3]))
        stack: list[int] = []
        for s, e, bs, be, text in items:
            while stack and stack[-1] <= bs:
                stack.pop()
            result[file].append((s, e, len(stack), short(text)))
            stack.append(be)
    return result


# ---------- 정규식 근사 ----------

def outline_regex(path: str) -> list[tuple[int, int, int, str]]:
    out = []
    with open(path, encoding="utf-8", errors="replace") as f:
        for i, line in enumerate(f, 1):
            if FALLBACK_RE.match(line):
                indent = len(line) - len(line.lstrip())
                out.append((i, i, indent // 4, short(line)))
    return out


# ---------- 파일 모으기 ----------

def collect(targets: list[str], glob: str | None) -> list[str]:
    files: list[str] = []
    for t in targets:
        if os.path.isfile(t):
            files.append(t)
        elif os.path.isdir(t):
            cmd = ["rg", "--files"]
            if glob:
                cmd += ["--glob", glob]
            cmd += ["--", t]
            proc = subprocess.run(cmd, capture_output=True, text=True)
            files += sorted(proc.stdout.splitlines())
        else:
            print(f"! 없음: {t}", file=sys.stderr)
    supported = set(EXT_TO_LANG) | set(PY_EXTS)
    return [os.path.normpath(f) for f in files if os.path.splitext(f)[1] in supported]


def count_lines(path: str) -> int:
    with open(path, "rb") as f:
        return sum(1 for _ in f)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("targets", nargs="+")
    ap.add_argument("--max-lines", type=int, default=250, help="전체 출력 줄 수 상한(기본 250)")
    ap.add_argument("--max-files", type=int, default=60, help="디렉터리에서 볼 파일 수 상한(기본 60)")
    ap.add_argument("--depth", type=int, default=99, help="이 중첩 깊이까지만 출력(0=최상위 선언만)")
    ap.add_argument("--glob", help="디렉터리 입력 시 rg --glob 필터(예: '*.ts', '!**/test/**')")
    args = ap.parse_args()

    if shutil.which("rg") is None and any(os.path.isdir(t) for t in args.targets):
        print("! ripgrep(rg)이 필요합니다. 설치: brew install ripgrep", file=sys.stderr)
        return 2

    files = collect(args.targets, args.glob)
    skipped = max(0, len(files) - args.max_files)
    files = files[: args.max_files]

    have_sg = shutil.which("ast-grep") is not None
    sg_files = [f for f in files if os.path.splitext(f)[1] in EXT_TO_LANG]
    sg_result: dict[str, list] = {}
    if have_sg and sg_files:
        try:
            sg_result = outline_astgrep(sg_files)
        except RuntimeError as e:
            print(f"! ast-grep 실패, 정규식으로 대체: {e}", file=sys.stderr)
            have_sg = False

    printed = 0
    truncated = False
    for f in files:
        ext = os.path.splitext(f)[1]
        try:
            if ext in PY_EXTS:
                try:
                    items = outline_python(f)
                except SyntaxError:
                    items = outline_regex(f)
            elif have_sg:
                items = sg_result.get(os.path.realpath(f), [])
            else:
                items = outline_regex(f)
            header = f"{f} ({count_lines(f)}줄)"
        except OSError as e:
            print(f"! {f}: {e}", file=sys.stderr)
            continue
        items = [it for it in items if it[2] <= args.depth]
        if printed > 0 and printed + 1 + len(items) > args.max_lines:
            truncated = True
            break
        print(header)
        printed += 1
        for s, e, depth, sig in items:
            if printed >= args.max_lines:
                truncated = True
                break
            rng = f"L{s}" if s == e else f"L{s}-{e}"
            print(f"  {'  ' * depth}{rng:<11} {sig}")
            printed += 1
        if truncated:
            break

    if not have_sg and sg_files:
        print("# ast-grep 없음: 정규식 근사 결과입니다. 설치: brew install ast-grep")
    if truncated or skipped:
        note = f", 파일 {skipped}개 생략" if skipped else ""
        print(f"# 잘림: 출력 상한 도달{note}. --glob/--depth로 좁히거나 하위 디렉터리를 지정하세요.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
