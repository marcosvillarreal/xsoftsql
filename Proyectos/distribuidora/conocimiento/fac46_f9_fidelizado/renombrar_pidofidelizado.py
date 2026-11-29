d = r'C:\Users\Usuario\AppData\Local\Temp\claude\70cb866b91b3ae0c\93cd0c85-f3e0-495c-8bdd-df76f6fb0b87\scratchpad\fac47' + '\\'
t = open(d + 'pidoasociado.sc2', encoding='cp1252', newline='').read()
for a, b in [('SourceFile="pidoasociado.scx"', 'SourceFile="pidofidelizado.scx"'),
             ('DEFINE CLASS pidoasociado AS baseconector', 'DEFINE CLASS pidofidelizado AS baseconector'),
             ('\t\tName = "PidoAsociado"\r\n', '\t\tName = "PidoFidelizado"\r\n')]:
    assert t.count(a) == 1, a
    t = t.replace(a, b)
open(d + 'pidofidelizado.sc2', 'w', encoding='cp1252', newline='').write(t)

# regfacpub_v1: la llamada
P = r'C:\Users\Usuario\AppData\Local\Temp\claude\70cb866b91b3ae0c\93cd0c85-f3e0-495c-8bdd-df76f6fb0b87\scratchpad\fac46\regfacpub_v1.sc2'
r = open(P, encoding='cp1252', newline='').read()
for a, b in [('\t\tDO FORM pidoasociado WITH loObjeto NAME LobjForm LINKED\r\n', '\t\tDO FORM pidofidelizado WITH loObjeto NAME LobjForm LINKED\r\n'),
             ('* Programa de puntos (GMDash, DISENO_PUNTOS.md 20.32). Abre PidoAsociado y guarda', '* Programa de puntos (GMDash, DISENO_PUNTOS.md 20.32). Abre PidoFidelizado y guarda')]:
    assert r.count(a) == 1, a
    r = r.replace(a, b)
assert 'pidoasociado' not in r.lower()
open(P, 'w', encoding='cp1252', newline='').write(r)
print('ok')
