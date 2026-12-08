"""Repair a VoidMarkMarket.lua that WoW refuses with "constant table overflow".

WoW (Lua 5.1) loads a SavedVariables file as one chunk, which can hold at most
262,143 different values. This reads the file with Lua 5.4 (no such limit),
saves the big tables as text blocks exactly like Market 1.26.15+ does at
logout, then checks the result loads on Lua 5.1 and unpacks to the same data.

  python tools/repair_savedvars.py VoidMarkMarket.lua VoidMarkMarket.fixed.lua

Needs: pip install lupa==2.8
"""
from pathlib import Path
import sys
from lupa.lua54 import LuaRuntime as Lua54
from lupa.lua51 import LuaRuntime as Lua51

ROOT = Path(__file__).resolve().parents[1]
NAMES = ('VoidMarkMarketDB', 'TaliaaTradeBetaDB', 'VoidMarkMarketFeedOut')
SHIM = 'loadstring=loadstring or load; setfenv=setfenv or function(f) return f end'


def runtime(cls):
    lua = cls()
    lua.execute(SHIM)
    M = lua.table()
    load = lua.eval('function(p, M) assert(loadfile(p))("VoidMarkMarket", M) end')
    load((ROOT / 'SavedPack.lua').as_posix(), M)
    return lua, M


def main(src, dst):
    text = Path(src).read_text(encoding='utf-8')
    lua, M = runtime(Lua54)
    env = lua.eval('function(t) local env={}; local f=assert(load(t,"saved","t",env)); f(); return env end')(text)
    canon = '''function(v)
      local function c(x)
        local t=type(x)
        if t=="number" then if x~=x then return "nan" end return string.format("%.17g",x) end
        if t~="table" then return t..":"..tostring(x) end
        local keys={}
        for k in pairs(x) do keys[#keys+1]=k end
        local ck={} for i,k in ipairs(keys) do ck[i]={c(k),k} end
        table.sort(ck,function(a,b) return a[1]<b[1] end)
        local o={} for i,p in ipairs(ck) do o[i]=p[1].."="..c(x[p[2]]) end
        return "{"..table.concat(o,",").."}"
      end
      return c(v)
    end'''
    before = {n: (lua.eval(canon)(env[n]) if env[n] is not None else 'nil') for n in NAMES}
    lua.globals().VoidMarkMarketDB = env.VoidMarkMarketDB
    lua.globals().TaliaaTradeBetaDB = env.TaliaaTradeBetaDB
    M.PackSavedData(M)
    out = []
    for name in NAMES:
        v = env[name]
        out.append(name + ' = ' + ('nil' if v is None else M.PackValueText(v)))
    fixed = '\n'.join(out) + '\n'

    # Check on WoW's Lua: it loads, and unpacks to what the original held.
    l51, M51 = runtime(Lua51)
    env51 = l51.eval('function(t) local env={}; local f,e=loadstring(t,"saved"); assert(f,e); setfenv(f,env); f(); return env end')(fixed)
    l51.globals().VoidMarkMarketDB = env51.VoidMarkMarketDB
    l51.globals().TaliaaTradeBetaDB = env51.TaliaaTradeBetaDB
    M51.UnpackSavedData(M51)
    assert M51.unpackFailures == 0, 'a block did not unpack'
    # Compare: original (5.4) vs repaired-then-unpacked (5.1), as canonical text.
    for name in ('VoidMarkMarketDB', 'TaliaaTradeBetaDB', 'VoidMarkMarketFeedOut'):
        a = before[name]
        b = l51.eval(canon)(l51.globals()[name] if name != 'VoidMarkMarketFeedOut' else env51[name])
        b = 'nil' if b is None else b
        assert a == b, name + ' differs after repair'
    Path(dst).write_text(fixed, encoding='utf-8')
    print('Repaired: %d -> %d bytes, loads on Lua 5.1, data identical.' % (len(text.encode('utf-8')), len(fixed.encode('utf-8'))))


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
