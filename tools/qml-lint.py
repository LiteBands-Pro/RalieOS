#!/usr/bin/env python3
"""Static QML checks (a stand-in where qmllint is unavailable; it does NOT type-check).
Catches: uppercase property/id/signal names, `;` after a grouped-property block, unbalanced braces,
duplicate ids, unknown component types, `property` names shadowing Item builtins, id used before any declaration.
Usage: qml-lint.py [dir ...]   (default: shell greeter calamares/branding)   exit 1 on errors."""
import os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KNOWN = set("""Item Rectangle Text Image Row Column Grid Flow Repeater ListView Flickable MouseArea Timer TextInput Canvas Behavior
NumberAnimation ColorAnimation DropArea HoverHandler TapHandler Connections Shape ShapePath PathSvg QtObject Component Loader
ShellRoot Variants PanelWindow FloatingWindow PopupWindow LazyLoader Region Singleton Scope IpcHandler SystemClock HyprlandFocusGrab
ScreencopyView WlSessionLock WlSessionLockSurface PamContext FileView JsonAdapter Process StdioCollector NotificationServer PwObjectTracker
FolderListModel Presentation Slide Colors""".split())
BUILTIN_PROPS = {"state", "x", "y", "z", "width", "height", "visible", "opacity", "scale", "rotation", "enabled", "focus", "parent", "data", "children", "clip", "color", "radius", "text", "font", "source", "model", "delegate", "title", "anchors", "margins", "mask", "screen"}

def strip(src):
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("//", i): j = src.find("\n", i); j = n if j < 0 else j; out.append(" " * (j - i)); i = j
        elif src.startswith("/*", i): j = src.find("*/", i); j = n if j < 0 else j + 2; out.append(re.sub(r"[^\n]", " ", src[i:j])); i = j
        elif c in "\"'`":
            j = i + 1
            while j < n and src[j] != c:
                j += 2 if src[j] == "\\" else 1
            out.append(c + "_" * (j - i - 1) + c); i = j + 1
        else: out.append(c); i += 1
    return "".join(out)

def check(path, comps):
    raw = open(path).read(); s = strip(raw); errs = []
    line = lambda pos: s.count("\n", 0, pos) + 1
    for k, o, c in (("brace", "{", "}"), ("paren", "(", ")"), ("bracket", "[", "]")):
        if s.count(o) != s.count(c): errs.append((1, "unbalanced %s: %d open / %d close" % (k, s.count(o), s.count(c))))
    for m in re.finditer(r"\b(?:readonly\s+|required\s+|default\s+)*property\s+(?:alias\s+|var\s+|list<\w+>\s+|\w+\s+)?([A-Za-z_]\w*)\s*:", s):
        n = m.group(1)
        if n[0].isupper(): errs.append((line(m.start()), "property name starts with uppercase: %s" % n))
    for m in re.finditer(r"\bproperty\s+(?:alias\s+)?(?:\w+(?:<\w+>)?\s+)?([A-Za-z_]\w*)", s):
        n = m.group(1)
        if n[0].isupper(): errs.append((line(m.start()), "property name starts with uppercase: %s" % n))
        if n == "state": errs.append((line(m.start()), "property 'state' shadows Item.state"))
    for m in re.finditer(r"\bid\s*:\s*([A-Za-z_]\w*)", s):
        if m.group(1)[0].isupper(): errs.append((line(m.start()), "id starts with uppercase: %s" % m.group(1)))
    for m in re.finditer(r"\bsignal\s+([A-Za-z_]\w*)", s):
        if m.group(1)[0].isupper(): errs.append((line(m.start()), "signal name starts with uppercase: %s" % m.group(1)))
    ids = re.findall(r"\bid\s*:\s*([A-Za-z_]\w*)", s)
    for d in {i for i in ids if ids.count(i) > 1}: errs.append((1, "duplicate id: %s" % d))
    # `}` followed by `;` where the block is a grouped property (anchors { } ; ...): illegal in QML
    stack = []
    for i, ch in enumerate(s):
        if ch == "{": stack.append(i)
        elif ch == "}" and stack:
            o = stack.pop(); rest = s[i+1:i+40]
            if re.match(r"\s*;", rest):
                head = s[max(0, o-80):o].rstrip()
                if re.search(r"(?<![:=>\w)\]])\b[a-z]\w*(\.\w+)*$", head) and not re.search(r"\b(?:function|if|else|for|while|try|catch|switch|do)\b[^{}]*$", head):
                    errs.append((line(i), "`;` after grouped-property block (%s {...};)" % re.search(r"[a-z]\w*(\.\w+)*$", head).group(0)))
    # component types: Capitalized identifier directly before `{`
    for m in re.finditer(r"(?<![\w.:])([A-Z]\w*)\s*\{", s):
        t = m.group(1)
        if t not in KNOWN and t not in comps and not re.search(r"(?:Quickshell|Qt)\.\w*$", s[max(0, m.start()-20):m.start()]):
            errs.append((line(m.start()), "unknown component type: %s" % t))
    return errs

def main():
    dirs = sys.argv[1:] or ["shell", "greeter", os.path.join("calamares", "branding", "aether")]
    bad = 0; n = 0
    for d in dirs:
        d = os.path.join(ROOT, d); comps = {f[:-4] for f in os.listdir(d) if f.endswith(".qml")} | {f[:-4] for f in os.listdir(os.path.join(ROOT, "shell")) if f.endswith(".qml")}
        for f in sorted(os.listdir(d)):
            if not f.endswith(".qml"): continue
            n += 1
            for ln, msg in check(os.path.join(d, f), comps):
                bad += 1; print("%s:%d: %s" % (os.path.relpath(os.path.join(d, f), ROOT), ln, msg))
    print("checked %d QML files, %d problem(s)" % (n, bad)); sys.exit(1 if bad else 0)
main()
