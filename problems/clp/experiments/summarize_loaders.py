#!/usr/bin/env python3
"""
Resumen de run_loaders.sh: por configuracion, instancias, volumen de los ULDs y sin cargar (m3),
ULDs con el CoG fuera de rango (xy) y tiempo medio (s).

uso: summarize_loaders.py <salida de run_loaders.sh>
"""
import re, glob, os, sys

out = sys.argv[1]
bench = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'benchs', 'ULD')
#los nombres se repiten entre training y Final_instances: se usa el conjunto de la corrida
inst = re.search(r'instancias: (\S+)', open(os.path.join(out, 'environment.txt')).read()).group(1)

ULDV = {}
for l in open(os.path.join(bench, 'uld.csv')):
    f = [x for x in l.strip().split(';') if x]
    if len(f) >= 22: ULDV[int(f[21])] = float(f[20]) * 1e-9
TOT = {}
for f in glob.glob(os.path.join(bench, inst, '*.csv')):
    TOT[os.path.basename(f)[:-4]] = 1e-9 * sum(a * b * c for a, b, c in
        (map(float, l.split(';')[:3]) for l in open(f) if l.strip()))

print(f"{'configuracion':28s}   n  vol (m3)  sin cargar  CoG  tiempo")
for done in sorted(glob.glob(os.path.join(out, '*', '.done'))):
    d = os.path.dirname(done)
    vol = unl = T = 0.0; cog = n = 0
    for f in glob.glob(d + '/*.val'):
        k = os.path.basename(f)[:-4]; txt = open(f[:-4] + '.out').read()
        m = re.search(r'feasible (\d) n_ulds \d+ (?:unloaded (\d+) )?cost [\d.]+ cog_violations (\d+)', open(f).read())
        assert m and m.group(1) == '1', f'solucion no valida: {f}'
        ul = re.findall(r'^ULD \d+ type (\d+)[^:]*: boxes \d+ utilization ([\d.]+)%', txt, re.M)
        vol += sum(ULDV[int(t)] for t, u in ul)
        if int(m.group(2) or 0): unl += TOT[k] - sum(ULDV[int(t)] * float(u) / 100 for t, u in ul)
        cog += int(m.group(3)); n += 1
        T += float(re.search(r'^n_ulds.* time ([\d.]+)', txt, re.M).group(1))
    print(f"{os.path.basename(d):28s} {n:3d} {vol:9.1f} {unl:11.1f} {cog:4d} {T/n:7.2f}")
