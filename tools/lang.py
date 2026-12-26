#!/usr/bin/env python3
"""The game's texts in Valencian (DEC-043): assets/lang/valencian.po, one entry for each English text in the code
and the maps. Run from the project root:
    python3 tools/lang.py            what is missing, stale or wrong (exit 1 if anything is); CI runs it
    python3 tools/lang.py update     adds the missing texts to the file, empty, and drops the ones no longer used
A text is found by looking at it: a string in scripts/ with a space or a capital in it, or a name in maps/. What looks
like a text and is not (a node's name, an animation) goes in tools/lang_ignore.txt. Standard Valencian, as the AVL's
dictionary and grammar have it: -ix forms, este/esta, seua, per a, xicotet, decimal commas. Keep every %d, %s and
{name}, in the same order for the first two, and every [mark]."""
import glob
import os
import re
import sys

PO = "assets/lang/valencian.po"
IGNORE = "tools/lang_ignore.txt"
STRING = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
HOLE = re.compile(r"%(?:\+)?(?:0\d)?(?:\.\d)?[dsf%]|\{\w+\}")
# Files with nothing a player reads: shapes, sounds, and the names of their parts.
SILENT = re.compile(r"(_models|_model|_look|_rig|rig_fuse|_wear|class_gear|sfx|low_poly|lingo|magitech_aura|body_anim|phone_screen|crash_report|flight_log|title_fleet|far_battle)\.gd$")
CODE = re.compile(r"print\(|push_error|push_warning|preload\(|\bload\(|shader_parameter|OS\.|assert\(")
NAMES = re.compile(r'_part\(|_pivot\(|\.name = "|get_node|find_bone|has_node|_anim\(|\.play\(|set_meta|get_meta|RigFuse|add_theme_stylebox|"anim"|call\("|has_method|shader')
MONTHS = "January February March April May June July August September October November December".split()
WORDS = ["synergy", "synergies", "1 change", "%d changes", "North", "South", "East", "West", "Middle", "north", "south", "east", "west", "middle", "Tail", "Left", "Right", "tail", "left", "right", "Wolf", "%d/%d obols", "%d/%d souls", "%d doubloons and a %s", "%d doubloons and %s", "%s pet", "change", "changes", "LIVE", "DODGE", "English", "Archipelagos of the Forgotten Gods"] + ["%%d %s %%d" % m for m in MONTHS]
NEWS_FROM = "0.23.5" # the notes of this version and of every later one are told in Valencian too, and stay so (a count dropped them, LL-156)


def without_comment(line):
    out, quoted, i = "", False, 0
    while i < len(line):
        c = line[i]
        if c == "\\" and quoted:
            out += line[i:i + 2]
            i += 2
            continue
        if c == '"':
            quoted = not quoted
        if c == "#" and not quoted:
            break
        out += c
        i += 1
    return out


def is_text(s, line):
    if CODE.search(line) and not re.search(r"say\(|text", line):
        return False
    if not re.search(r"[A-Za-z]{2}", re.sub(r"%[ds]|\{\w+\}|\\n", "", s)):
        return False
    if s.startswith(("res://", "user://", "http", "uid:")):
        return False
    if " " in s:
        return True
    if '"name": "%s"' % s in line:
        return s[:1].isupper()
    return bool(re.match(r"^[A-Z][a-z]", s)) and not NAMES.search(line)


def texts():
    """Every text a player may read, in the order it is found."""
    skip = set(open(IGNORE, encoding="utf-8").read().split("\n")) if os.path.exists(IGNORE) else set()
    out = {}
    for path in sorted(glob.glob("scripts/**/*.gd", recursive=True)):
        if SILENT.search(path):
            continue
        for line in open(path, encoding="utf-8").read().split("\n"):
            line = without_comment(line)
            for m in STRING.finditer(line):
                if is_text(m.group(1), line) and m.group(1) not in skip:
                    out.setdefault(m.group(1), path)
    for path in sorted(glob.glob("maps/*.tscn")):
        for m in re.finditer(r'^(?:text|title|label|sign) = "((?:[^"\\]|\\.)*)"', open(path, encoding="utf-8").read(), re.M):
            if m.group(1) and m.group(1) not in skip:
                out.setdefault(m.group(1), path)
    sections = open("CHANGELOG.md", encoding="utf-8").read().split("\n## ")[1:]
    last = next(i for i, section in enumerate(sections) if section.startswith(NEWS_FROM))
    for section in sections[:last + 1]:
        for line in section.split("\n")[1:]:
            line = re.sub(r"^(### |- )", "", line.strip()).replace('"', '\\"')
            if line and line not in skip:
                out.setdefault(line, "CHANGELOG.md")
    for w in WORDS:
        out.setdefault(w, "scripts/workshop_panel.gd")
    return out


def plain(s):
    """As Godot reads the literal: \\u escapes made characters."""
    return re.sub(r"\\u([0-9a-fA-F]{4})", lambda m: chr(int(m.group(1), 16)), s)


def read():
    out = {}
    if os.path.exists(PO):
        for m in re.finditer(r'^msgid "((?:[^"\\]|\\.)*)"\nmsgstr "((?:[^"\\]|\\.)*)"', open(PO, encoding="utf-8").read(), re.M):
            if m.group(1):
                out[m.group(1)] = m.group(2)
    return out


def write(found, have):
    with open(PO, "w", encoding="utf-8") as f:
        f.write('# Botti\'s Last Stand in Valencian. See tools/lang.py.\nmsgid ""\nmsgstr ""\n"Language: ca\\n"\n"Content-Type: text/plain; charset=UTF-8\\n"\n')
        last = ""
        for s, path in found.items():
            if path != last:
                f.write("\n# --- %s\n" % path)
                last = path
            f.write('\nmsgid "%s"\nmsgstr "%s"\n' % (plain(s), have.get(plain(s), "")))


def problems(found, have):
    out = []
    for s, path in found.items():
        s = plain(s)
        t = have.get(s, "")
        if t == "":
            out.append("missing (%s): %s" % (path, s))
            continue
        a, b = HOLE.findall(s), HOLE.findall(t)
        if [x for x in a if x[0] == "%"] != [x for x in b if x[0] == "%"] and not "{" in s or sorted(a) != sorted(b):
            out.append("holes differ: %s | %s" % (s, t))
        if re.findall(r"\[/?\w+\]", s) != re.findall(r"\[/?\w+\]", t):
            out.append("marks differ: %s | %s" % (s, t))
        # A number in one and not in the other is a slip, or a text whose number has changed since.
        x = {n.replace(",", ".") for n in re.findall(r"\d+(?:[.,]\d+)?", s)}
        y = {n.replace(",", ".") for n in re.findall(r"\d+(?:[.,]\d+)?", t)}
        if x != y and not re.search(r"\d(?:st|nd|rd|th)\b", s):
            out.append("numbers differ: %s | %s" % (s, t))
        if re.search(r"\b(aquest|aquesta|aquests|meva|teva|seva|petit|petita|avui|sortir|nen)\b", t.replace("\\n", " "), re.I):
            out.append("not the form we use: %s" % t)
    keys = {plain(s) for s in found}
    out += ["no longer used: %s" % s for s in have if s not in keys]
    return out


if __name__ == "__main__":
    os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
    found = texts()
    if "update" in sys.argv:
        write(found, read())
    bad = problems(found, read())
    print("\n".join(bad[:200]))
    print("%d texts, %d problems" % (len(found), len(bad)))
    sys.exit(1 if bad else 0)
