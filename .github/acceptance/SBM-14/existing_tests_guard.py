#!/usr/bin/env python3
"""Card SBM-14: a lasting guard on existing tests.

Compares every JUnit test method (Java and Scala, under <module>/src/test/java|scala) that exists at --base
with the same test at --head, and names each one that was changed, removed or ignored:

  FAIL changed|removed|ignored <path> <package.Class#method>
  FAIL guard <path> the existing-tests guard itself   (this script or its workflow changed or removed)

Set-up methods, fields, helpers, imports, comments, layout and new tests are free; whitespace inside a string
or character literal is not layout and counts as a change. With --agreed (a person
added the label existing-tests-change-agreed to the pull request) the same lines read "agreed ..." and the
guard passes. The last line is always the summary:

  ok|FAIL existing tests: N on base, N changed, N removed, N ignored[, agreed by label]

Exit 0 when nothing was found or the change was agreed, 1 when an existing test changed without agreement,
2 when the guard could not run. Python 3.8 or later, standard library only.
"""
import argparse
import re
import subprocess
import sys

TEST_FILE = re.compile(r"(^|/)src/test/(java|scala)/.+\.(java|scala)$")
TEST_ANN = re.compile(r"@(?:[\w$]+\.)*Test(?![\w$])")
IGNORE_ANN = re.compile(r"@(?:[\w$]+\.)*(?:Ignore|Disabled)(?![\w$])")
CLASS_DECL = re.compile(r"\b(?:class|object|trait|interface|enum)\s+([A-Za-z_$][\w$]*)")
PACKAGE = re.compile(r"^\s*package\s+([\w.]+)", re.M)
CHAR_LIT = re.compile(r"'(?:\\u[0-9A-Fa-f]{4}|\\.|[^\\'\n])'")
SCALA_MEMBER = re.compile(
    r"(?:@|}|def\b|val\b|var\b|lazy\b|private\b|protected\b|override\b|final\b|implicit\b"
    r"|class\b|object\b|trait\b|type\b|case\b)")


REPO = "."
# The guard's own files. A pull request that changes or removes one could switch the guard off, so such a change
# needs the same agreement as a changed test (blind review of SBM-14). Adding them (the pull request that brings
# the guard in) is free.
GUARD_FILES = (".github/workflows/existing-tests.yml", ".github/acceptance/SBM-14/existing_tests_guard.py")


def git(*args):
    res = subprocess.run(["git", "-C", REPO, *args], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if res.returncode != 0:
        raise RuntimeError("git %s: %s" % (" ".join(args), res.stderr.decode("utf-8", "replace").strip()))
    # surrogateescape, not replace: bytes that are not UTF-8 keep their identity, so two different such bytes
    # never read as the same character, and a path read this way names the same file when passed back to git
    # (third blind review of SBM-14).
    return res.stdout.decode("utf-8", "surrogateescape")


def git_z(*args):
    """git output split on NUL (-z), so paths come raw, never quoted (core.quotePath) or escaped."""
    return [p for p in git(*args).split("\0") if p]


def strip(src):
    """Return (code, mask, lit), each the length of src. code: comments blanked (newlines kept).
    mask: code with the inside of string and character literals blanked too, for finding structure.
    lit: "1" for each character of a string or character literal (quotes included), else "0"."""
    code, mask, lit = [], [], []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("//", i):
            j = src.find("\n", i)
            j = n if j < 0 else j
            blank = " " * (j - i)
            code.append(blank); mask.append(blank); lit.append("0" * len(blank)); i = j
        elif src.startswith("/*", i):
            j = src.find("*/", i + 2)
            j = n if j < 0 else j + 2
            blank = re.sub(r"[^\n]", " ", src[i:j])
            code.append(blank); mask.append(blank); lit.append("0" * len(blank)); i = j
        elif src.startswith('"""', i):
            j = src.find('"""', i + 3)
            j = n if j < 0 else j + 3
            while j < n and src[j] == '"':
                j += 1
            code.append(src[i:j]); mask.append('"' + re.sub(r"[^\n]", "_", src[i + 1:j - 1]) + '"')
            lit.append("1" * (j - i)); i = j
        elif c == '"':
            j = i + 1
            while j < n and src[j] != '"' and src[j] != "\n":
                j += 2 if src[j] == "\\" else 1
            j = min(j + 1, n)
            code.append(src[i:j]); mask.append('"' + "_" * (j - i - 2) + '"' if j - i >= 2 else src[i:j])
            lit.append("1" * (j - i)); i = j
        elif c == "'":
            m = CHAR_LIT.match(src, i)
            if m:  # a character literal; otherwise a Scala symbol such as 'foo, left as it is
                j = m.end()
                code.append(src[i:j]); mask.append("'" + "_" * (j - i - 2) + "'")
                lit.append("1" * (j - i)); i = j
            else:
                code.append(c); mask.append(c); lit.append("0"); i += 1
        else:
            code.append(c); mask.append(c); lit.append("0"); i += 1
    return "".join(code), "".join(mask), "".join(lit)


def normalize(code, lit, start, end):
    """code[start:end] with its layout removed: whitespace outside literals is dropped, or kept as one space
    where it separates two word characters (so "a b" and "ab" stay different). Whitespace inside string and
    character literals is kept as it is, because it is part of what a test asserts."""
    out, gap = [], False
    for i in range(start, end):
        ch = code[i]
        if lit[i] == "0" and ch.isspace():
            gap = True
            continue
        if gap and out and (out[-1].isalnum() or out[-1] in "_$") and (ch.isalnum() or ch in "_$"):
            out.append(" ")
        gap = False
        out.append(ch)
    return "".join(out)


def match_close(mask, i, open_ch, close_ch):
    """mask[i] == open_ch; return the index of its matching close_ch (or len(mask) - 1)."""
    depth = 0
    for j in range(i, len(mask)):
        if mask[j] == open_ch:
            depth += 1
        elif mask[j] == close_ch:
            depth -= 1
            if depth == 0:
                return j
    return len(mask) - 1


def skip_ws(mask, i):
    while i < len(mask) and mask[i].isspace():
        i += 1
    return i


def skip_parens(mask, i):
    i = skip_ws(mask, i)
    if i < len(mask) and mask[i] == "(":
        return match_close(mask, i, "(", ")") + 1
    return i


ONLY_ANNOTATIONS = re.compile(r"^\s*(?:@[\w$.]+\s*(?:\([^()]*\))?\s*)+$")


def block_start(mask, pos):
    """Start of the annotation block a declaration at pos belongs to: the start of pos's line, extended up
    over lines that hold nothing but annotations (so an @Ignore on the line above is part of the test)."""
    start = mask.rfind("\n", 0, pos) + 1
    while start > 0:
        prev = mask.rfind("\n", 0, start - 1) + 1
        line = mask[prev:start - 1]
        if line.strip() == "" or not ONLY_ANNOTATIONS.match(line):
            break
        start = prev
    return start


def classes(mask):
    """[(name, body_open, body_close, annotation_text_start, decl_pos)] for every class-like declaration."""
    out = []
    for m in CLASS_DECL.finditer(mask):
        b = mask.find("{", m.end())
        if b < 0:
            continue
        between = mask[m.end():b]
        if ";" in between or re.search(r"\b(?:class|object|trait|interface|enum)\s", between):
            continue  # no body of its own
        out.append((m.group(1), b, match_close(mask, b, "{", "}"), block_start(mask, m.start()), m.start()))
    return out


def member_end_scala(mask, i):
    """End of a Scala expression body starting at i: the last non-blank character before the next member
    or the closing brace of the enclosing class, counting only text outside brackets."""
    depth, j, n = 0, i, len(mask)
    while j < n:
        ch = mask[j]
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            if depth == 0:
                break
            depth -= 1
        elif ch == "\n" and depth == 0:
            k = skip_ws(mask, j)
            if k >= n or SCALA_MEMBER.match(mask, k):
                break
        j += 1
    while j > i and mask[j - 1].isspace():
        j -= 1
    return j


def tests_in(src, path):
    """{key: (normalized text, ignored)} for the test methods in one file."""
    src = src.replace("\r\n", "\n").replace("\r", "\n")
    code, mask, lit = strip(src)
    scala = path.endswith(".scala")
    pkg = PACKAGE.search(mask)
    pkg = pkg.group(1) + "." if pkg else ""
    cls = classes(mask)
    found = {}
    for m in TEST_ANN.finditer(mask):
        p = m.start()
        # the innermost enclosing class, and its name with its outer classes
        chain = [c for c in cls if c[1] < p < c[2]]
        if not chain:
            continue
        chain.sort(key=lambda c: c[1])
        owner = chain[-1]
        cname = pkg + "$".join(c[0] for c in chain)
        # skip this and any further annotations to the declaration
        i = skip_parens(mask, m.end())
        while True:
            i = skip_ws(mask, i)
            a = re.match(r"@[\w$.]+", mask[i:])
            if not a:
                break
            i = skip_parens(mask, i + a.end())
        name_re = r"\bdef\s+([\w$]+)" if scala else r"([\w$]+)\s*\("
        nm = re.compile(name_re).search(mask, i)
        if not nm:
            continue
        name = nm.group(1)
        j = nm.end() - (0 if scala else 1)
        # parameter lists
        while True:
            k = skip_ws(mask, j)
            if k < len(mask) and mask[k] == "(":
                j = match_close(mask, k, "(", ")") + 1
            else:
                break
        # the body: { ... } or (Scala) = expression
        depth, k = 0, j
        end = None
        while k < len(mask):
            ch = mask[k]
            if ch in "([":
                depth += 1
            elif ch in ")]":
                depth -= 1
            elif depth == 0 and ch == "{":
                end = match_close(mask, k, "{", "}") + 1
                break
            elif depth == 0 and ch == ";":
                end = k + 1
                break
            elif depth == 0 and ch == "=" and scala:
                b = skip_ws(mask, k + 1)
                if b < len(mask) and mask[b] == "{":
                    end = match_close(mask, b, "{", "}") + 1
                else:
                    end = member_end_scala(mask, b)
                break
            elif depth == 0 and ch == "}":
                end = k
                break
            k += 1
        if end is None:
            end = len(mask)
        start = block_start(mask, p)
        text = normalize(code, lit, start, end)
        own_block = mask[start:nm.start()]
        ignored = bool(IGNORE_ANN.search(own_block)) or bool(IGNORE_ANN.search(mask[owner[3]:owner[4]]))
        key = "%s#%s" % (cname, name)
        n = 2
        while key in found:
            key = "%s#%s[%d]" % (cname, name, n)
            n += 1
        found[key] = (text, ignored)
    return found


def tests_at(rev, paths):
    out = {}
    for path in paths:
        for key, val in tests_in(git("show", "%s:%s" % (rev, path)), path).items():
            out[key] = (path, val[0], val[1])
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--base", required=True, help="revision the pull request is compared with")
    ap.add_argument("--head", default="HEAD", help="revision of the pull request")
    ap.add_argument("--agreed", action="store_true", help="a person agreed to the changes (label on the pull request)")
    ap.add_argument("--repo", default=".", help="the git repository (default: the current folder)")
    a = ap.parse_args()
    global REPO
    REPO = a.repo
    # A path or text that is not UTF-8 is printed escaped rather than stopping the guard.
    sys.stdout.reconfigure(errors="backslashreplace")
    try:
        base_files = [p for p in git_z("ls-tree", "-r", "-z", "--name-only", a.base) if TEST_FILE.search(p)]
        changed_base, changed_head, guard_changed = [], [], []
        # With --no-renames and -z each entry is a status then one path, each ending in NUL.
        entries = git_z("diff", "--name-status", "-z", "--no-renames", a.base, a.head)
        for status, path in zip(entries[0::2], entries[1::2]):
            if path in GUARD_FILES and status != "A":
                guard_changed.append(path)
            if not TEST_FILE.search(path):
                continue
            if status != "A":
                changed_base.append(path)
            if status != "D":
                changed_head.append(path)
        all_base = tests_at(a.base, base_files)
        before = {k: v for k, v in all_base.items() if v[0] in set(changed_base)}
        after = tests_at(a.head, changed_head)
    except RuntimeError as e:
        print("FAIL existing tests: the guard could not run: %s" % e)
        return 2
    findings = []
    for key in sorted(before):
        path, text, ignored = before[key]
        if key not in after:
            findings.append(("removed", path, key))
        elif after[key][2] and not ignored:
            findings.append(("ignored", path, key))
        elif after[key][1] != text:
            findings.append(("changed", path, key))
    for path in sorted(guard_changed):
        findings.append(("guard", path, "the existing-tests guard itself"))
    word = "agreed" if a.agreed else "FAIL"
    for kind, path, key in findings:
        print("%s %s %s %s" % (word, kind, path, key))
    counts = {k: sum(1 for f in findings if f[0] == k) for k in ("changed", "removed", "ignored", "guard")}
    ok = a.agreed or not findings
    print("%s existing tests: %d on base, %d changed, %d removed, %d ignored%s%s" % (
        "ok" if ok else "FAIL", len(all_base), counts["changed"], counts["removed"], counts["ignored"],
        ", %d guard files changed" % counts["guard"] if counts["guard"] else "",
        ", agreed by label" if a.agreed else ""))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
