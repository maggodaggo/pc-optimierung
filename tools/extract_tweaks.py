#!/usr/bin/env python3
"""Liest die Maßnahmentabelle (Add-Tweak ...) aus dem PowerShell-Skript.
Ausgabe: res/tweaks_meta.json (für den Mock-Modus und die Übersetzungsprüfung).
Nur einfache Literale werden ausgewertet - genau so, wie sie im Skript stehen."""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PS1 = os.path.join(ROOT, 'script', 'PC_Optimierung_Konsole.ps1')

def ps_str(s, i):
    """liest ein PowerShell-String-Literal ab Position i ('...' oder "...")"""
    q = s[i]; j = i + 1; out = []
    while j < len(s):
        c = s[j]
        if c == q:
            if j + 1 < len(s) and s[j + 1] == q: out.append(q); j += 2; continue
            return ''.join(out), j + 1
        if q == '"' and c == '`': out.append(s[j + 1]); j += 2; continue
        out.append(c); j += 1
    raise ValueError('String ohne Ende')

def main():
    src = open(PS1, encoding='utf-8-sig').read().replace('\r\n', '\n')
    cats = dict(re.findall(r"^\$(Cat\w+)\s*=\s*'([^']*)'", src, re.M))
    tweaks = []
    for m in re.finditer(r'^Add-Tweak\s', src, re.M):
        i = m.end(); end = src.find(' -Do {', i)
        if end < 0: end = src.find('-Do {', i)
        head = src[i:end]
        t = {'On': False, 'Hint': '', 'Choices': []}
        k = 0
        while k < len(head):
            pm = re.match(r"\s*`?\s*-(\w+)\s*", head[k:])
            if not pm: k += 1; continue
            name = pm.group(1); k += pm.end()
            if k >= len(head): break
            c = head[k]
            if c in "'\"":
                v, k = ps_str(head, k); t[name] = v
            elif head.startswith('$true', k): t[name] = True; k += 5
            elif head.startswith('$false', k): t[name] = False; k += 6
            elif c == '$':
                vm = re.match(r'\$(\w+)', head[k:]); t[name] = cats.get(vm.group(1), vm.group(1)); k += vm.end()
            elif head.startswith('@(', k):
                d = 0; j = k
                while True:
                    if head[j] == '(': d += 1
                    elif head[j] == ')':
                        d -= 1
                        if d == 0: break
                    elif head[j] in "'\"": _, j = ps_str(head, j); continue
                    j += 1
                inner = head[k + 2:j]; vals = []; p = 0
                while p < len(inner):
                    if inner[p] in "'\"": v, p = ps_str(inner, p); vals.append(v)
                    else: p += 1
                t[name] = vals; k = j + 1
            elif c == '{':
                d = 0; j = k
                while True:
                    if head[j] == '{': d += 1
                    elif head[j] == '}':
                        d -= 1
                        if d == 0: break
                    elif head[j] in "'\"": _, j = ps_str(head, j); continue
                    j += 1
                t[name] = 'skipif' if name == 'SkipIf' else head[k:j + 1]; k = j + 1
            else: k += 1
        t.pop('SkipIf', None)
        tweaks.append({'Id': t['Id'], 'Cat': t['Cat'], 'Title': t['Title'], 'Hint': t.get('Hint', ''), 'On': bool(t.get('On')), 'Choices': t.get('Choices') or []})
    ver = re.search(r"\$script:Version\s*=\s*'([^']+)'", src).group(1)
    os.makedirs(os.path.join(ROOT, 'res'), exist_ok=True)
    with open(os.path.join(ROOT, 'res', 'tweaks_meta.json'), 'w', encoding='utf-8') as o:
        json.dump({'Version': ver, 'Tweaks': tweaks}, o, ensure_ascii=False, indent=1)
    if '-v' in sys.argv:
        for t in tweaks: print(t['Id'], '|', t['Cat'], '|', t['On'], '|', t['Title'], '|', t['Choices'])
    print('Maßnahmen:', len(tweaks), 'Skriptversion', ver)
    ids = [t['Id'] for t in tweaks]
    if ids[-1] != 'repair': print('FEHLER: Systemreparatur ist nicht die letzte Maßnahme'); sys.exit(1)
    if len(set(ids)) != len(ids): print('FEHLER: doppelte IDs'); sys.exit(1)

if __name__ == '__main__':
    main()
