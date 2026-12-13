#!/usr/bin/env python3
"""Checagem de sintaxe Lua/Luau (subconjunto) + nomes globais suspeitos.
Uso: python3 luacheck.py arquivo.lua ..."""
import re, sys

KEYWORDS = {"and","break","do","else","elseif","end","false","for","function","if","in",
            "local","nil","not","or","repeat","return","then","true","until","while","continue"}

class Tok:
    def __init__(s, t, v, line): s.t, s.v, s.line = t, v, line
    def __repr__(s): return f"{s.t}:{s.v}@{s.line}"

def tokenize(src):
    i, n, line = 0, len(src), 1
    out = []
    ops3 = ["...", "..="]
    ops2 = ["==","~=","<=",">=","..","::","+=","-=","*=","/=","%=","^=","//"]
    while i < n:
        c = src[i]
        if c == "\n": line += 1; i += 1; continue
        if c in " \t\r": i += 1; continue
        if src.startswith("--", i):
            m = re.match(r"--\[(=*)\[", src[i:])
            if m:
                close = "]" + m.group(1) + "]"
                j = src.find(close, i)
                if j < 0: raise SyntaxError(f"linha {line}: comentario longo sem fim")
                line += src.count("\n", i, j); i = j + len(close); continue
            j = src.find("\n", i); i = n if j < 0 else j; continue
        m = re.match(r"\[(=*)\[", src[i:])
        if m:
            close = "]" + m.group(1) + "]"
            j = src.find(close, i)
            if j < 0: raise SyntaxError(f"linha {line}: string longa sem fim")
            out.append(Tok("str", src[i:j+len(close)], line))
            line += src.count("\n", i, j); i = j + len(close); continue
        if c in "\"'":
            j = i + 1
            while j < n and src[j] != c:
                if src[j] == "\\": j += 1
                if j < n and src[j] == "\n": raise SyntaxError(f"linha {line}: string sem fechar")
                j += 1
            if j >= n: raise SyntaxError(f"linha {line}: string sem fechar")
            out.append(Tok("str", src[i:j+1], line)); i = j + 1; continue
        if c == "`":
            j = src.find("`", i + 1)
            out.append(Tok("str", src[i:j+1], line)); line += src.count("\n", i, j); i = j + 1; continue
        m = re.match(r"0[xX][0-9a-fA-F_]+|\d[\d_]*(\.\d*)?([eE][+-]?\d+)?|\.\d+([eE][+-]?\d+)?", src[i:])
        if m and (c.isdigit() or (c == "." and i+1 < n and src[i+1].isdigit())):
            out.append(Tok("num", m.group(0), line)); i += len(m.group(0)); continue
        m = re.match(r"[A-Za-z_][A-Za-z0-9_]*", src[i:])
        if m:
            w = m.group(0)
            out.append(Tok("kw" if w in KEYWORDS else "name", w, line)); i += len(w); continue
        if src[i:i+3] in ops3: out.append(Tok("op", src[i:i+3], line)); i += 3; continue
        if src[i:i+2] in ops2: out.append(Tok("op", src[i:i+2], line)); i += 2; continue
        if c in "+-*/%^#<>=(){}[];:,.~|&": out.append(Tok("op", c, line)); i += 1; continue
        raise SyntaxError(f"linha {line}: caractere inesperado {c!r}")
    out.append(Tok("eof", "", line))
    return out

BINPRI = {"or":(1,1),"and":(2,2),"<":(3,3),">":(3,3),"<=":(3,3),">=":(3,3),"~=":(3,3),"==":(3,3),
          "..":(5,4),"+":(6,6),"-":(6,6),"*":(7,7),"/":(7,7),"//":(7,7),"%":(7,7),"^":(10,9)}
UNARY_PRI = 8

class Parser:
    def __init__(s, toks):
        s.toks, s.p = toks, 0
        s.scopes = [set()]
        s.globals_used = {}
        s.globals_set = set()
    def peek(s, k=0): return s.toks[s.p+k]
    def nxt(s):
        t = s.toks[s.p]; s.p += 1; return t
    def check(s, v): return s.peek().v == v and s.peek().t in ("kw","op")
    def accept(s, v):
        if s.check(v): s.p += 1; return True
        return False
    def expect(s, v, ctx=""):
        t = s.peek()
        if not s.check(v):
            raise SyntaxError(f"linha {t.line}: esperava '{v}' {ctx} mas veio '{t.v}'")
        s.p += 1; return t
    def name(s):
        t = s.peek()
        if t.t != "name": raise SyntaxError(f"linha {t.line}: esperava nome, veio '{t.v}'")
        s.p += 1; return t.v
    # escopos
    def declare(s, n): s.scopes[-1].add(n)
    def use(s, n, line):
        for sc in reversed(s.scopes):
            if n in sc: return
        s.globals_used.setdefault(n, line)
    def push(s): s.scopes.append(set())
    def pop(s): s.scopes.pop()

    def block_end(s):
        t = s.peek()
        return t.t == "eof" or (t.t == "kw" and t.v in ("end","else","elseif","until"))
    def block(s):
        while not s.block_end():
            if s.check("return"):
                s.nxt()
                if not s.block_end() and not s.check(";"):
                    s.exprlist()
                s.accept(";")
                if not s.block_end():
                    t = s.peek(); raise SyntaxError(f"linha {t.line}: codigo depois de return")
                return
            s.statement()
    def statement(s):
        t = s.peek()
        if s.accept(";"): return
        if t.t == "kw":
            v = t.v
            if v == "if":
                s.nxt(); s.expr(); s.expect("then", "no if")
                s.push(); s.block(); s.pop()
                while s.check("elseif"):
                    s.nxt(); s.expr(); s.expect("then", "no elseif"); s.push(); s.block(); s.pop()
                if s.accept("else"):
                    s.push(); s.block(); s.pop()
                s.expect("end", f"(if da linha {t.line})"); return
            if v == "while":
                s.nxt(); s.expr(); s.expect("do"); s.push(); s.block(); s.pop(); s.expect("end", f"(while da linha {t.line})"); return
            if v == "do":
                s.nxt(); s.push(); s.block(); s.pop(); s.expect("end", f"(do da linha {t.line})"); return
            if v == "for":
                s.nxt(); n1 = s.name(); s.push()
                if s.accept("="):
                    s.expr(); s.expect(","); s.expr()
                    if s.accept(","): s.expr()
                    s.declare(n1)
                else:
                    names = [n1]
                    while s.accept(","): names.append(s.name())
                    s.expect("in"); s.exprlist()
                    for x in names: s.declare(x)
                s.expect("do"); s.block(); s.pop(); s.expect("end", f"(for da linha {t.line})"); return
            if v == "repeat":
                s.nxt(); s.push(); s.block(); s.expect("until"); s.expr(); s.pop(); return
            if v == "function":
                s.nxt(); n = s.name(); line = t.line
                isg = True
                for sc in reversed(s.scopes):
                    if n in sc: isg = False
                if isg: s.globals_set.add(n)
                s.use(n, line) if not isg else None
                method = False
                while s.check(".") or s.check(":"):
                    if s.nxt().v == ":": method = True
                    s.name()
                    if method: break
                s.funcbody(method); return
            if v == "local":
                s.nxt()
                if s.accept("function"):
                    n = s.name(); s.declare(n); s.funcbody(False); return
                names = [s.name()]
                s.attrib()
                while s.accept(","): names.append(s.name()); s.attrib()
                if s.accept("="): s.exprlist()
                for x in names: s.declare(x)
                return
            if v == "break" or v == "continue":
                s.nxt(); return
            if v == "return":
                raise SyntaxError(f"linha {t.line}: return no meio do bloco")
        # expressao / atribuicao
        targets = [s.suffixedexp()]
        if s.check("=") or s.check(","):
            while s.accept(","): targets.append(s.suffixedexp())
            s.expect("=")
            s.exprlist()
            for tg in targets:
                if tg[0] == "name":
                    found = any(tg[1] in sc for sc in s.scopes)
                    if not found: s.globals_set.add(tg[1])
                elif tg[0] == "call":
                    raise SyntaxError(f"linha {t.line}: nao pode atribuir a chamada")
            return
        if s.peek().t == "op" and s.peek().v in ("+=","-=","*=","/=","%=","^=","..="):
            s.nxt(); s.expr(); return
        if targets[0][0] != "call":
            raise SyntaxError(f"linha {t.line}: expressao solta (falta '=' ou chamada?) perto de '{s.peek().v}'")
    def attrib(s):
        if s.accept(":"): s.typeexpr()
    def typeexpr(s):
        s.name()
        while s.accept("."): s.name()
        s.accept("?")
    def funcbody(s, method):
        s.expect("(", "na funcao")
        s.push()
        if method: s.declare("self")
        if not s.check(")"):
            while True:
                if s.accept("..."): s.declare("..."); break
                s.declare(s.name())
                if not s.accept(","): break
        s.expect(")", "na funcao")
        s.block(); s.pop()
        s.expect("end", "da funcao")
    def exprlist(s):
        s.expr()
        while s.accept(","): s.expr()
    def primaryexp(s):
        t = s.peek()
        if t.t == "name":
            s.nxt(); s.use(t.v, t.line); return ("name", t.v)
        if s.accept("("):
            s.expr(); s.expect(")"); return ("paren", None)
        raise SyntaxError(f"linha {t.line}: expressao inesperada '{t.v}'")
    def suffixedexp(s):
        kind = s.primaryexp()
        while True:
            t = s.peek()
            if s.accept("."): s.name(); kind = ("field", None)
            elif s.accept("["): s.expr(); s.expect("]"); kind = ("index", None)
            elif s.accept(":"): s.name(); s.callargs(); kind = ("call", None)
            elif s.check("(") or s.check("{") or t.t == "str":
                s.callargs(); kind = ("call", None)
            else: return kind
    def callargs(s):
        t = s.peek()
        if t.t == "str": s.nxt(); return
        if s.check("{"): s.table(); return
        s.expect("(")
        if not s.check(")"): s.exprlist()
        s.expect(")", "na chamada")
    def table(s):
        s.expect("{")
        while not s.check("}"):
            if s.check("["):
                s.nxt(); s.expr(); s.expect("]"); s.expect("="); s.expr()
            elif s.peek().t == "name" and s.peek(1).v == "=" and s.peek(1).t == "op":
                s.nxt(); s.nxt(); s.expr()
            else:
                s.expr()
            if not (s.accept(",") or s.accept(";")): break
        s.expect("}", "na tabela")
    def simpleexp(s):
        t = s.peek()
        if t.t in ("num","str"): s.nxt(); return
        if t.t == "kw" and t.v in ("nil","true","false"): s.nxt(); return
        if s.accept("..."): return
        if s.check("{"): s.table(); return
        if s.accept("function"): s.funcbody(False); return
        if t.t == "kw" and t.v == "if":
            s.nxt(); s.expr(); s.expect("then"); s.expr()
            while s.accept("elseif"): s.expr(); s.expect("then"); s.expr()
            s.expect("else"); s.expr(); return
        s.suffixedexp()
    def expr(s, limit=0):
        t = s.peek()
        if (t.t == "kw" and t.v == "not") or (t.t == "op" and t.v in ("-","#")):
            s.nxt(); s.expr(UNARY_PRI)
        else:
            s.simpleexp()
        while True:
            t = s.peek()
            op = t.v if t.t in ("op","kw") else None
            if op in BINPRI and BINPRI[op][0] > limit:
                s.nxt(); s.expr(BINPRI[op][1])
            else: break

ROBLOX_GLOBALS = set("""game workspace script Instance Vector3 Vector2 CFrame Color3 UDim UDim2 Enum task math string table
os pairs ipairs print warn error require type typeof tostring tonumber pcall xpcall select next setmetatable getmetatable
rawget rawset tick time wait spawn delay coroutine utf8 bit32 BrickColor PhysicalProperties TweenInfo NumberRange
NumberSequence ColorSequence Ray RaycastParams Rect Region3 debug unpack assert newproxy shared _G""".split())

def check(path):
    src = open(path, encoding="utf-8").read()
    toks = tokenize(src)
    p = Parser(toks)
    p.block()
    if p.peek().t != "eof":
        t = p.peek(); raise SyntaxError(f"linha {t.line}: 'end' ou token sobrando: '{t.v}'")
    sus = {n: l for n, l in p.globals_used.items() if n not in ROBLOX_GLOBALS and n not in p.globals_set}
    return sus, p.globals_set

if __name__ == "__main__":
    ok = True
    for f in sys.argv[1:]:
        try:
            sus, gs = check(f)
            print(f"{f}: sintaxe OK")
            if gs: print("  globais atribuidas:", sorted(gs))
            if sus:
                ok = False
                print("  NOMES NAO DECLARADOS:", ", ".join(f"{n}(linha {l})" for n, l in sorted(sus.items(), key=lambda x: x[1])))
        except SyntaxError as e:
            ok = False
            print(f"{f}: ERRO {e}")
    sys.exit(0 if ok else 1)
