P = r'C:\Users\Usuario\AppData\Local\Temp\claude\70cb866b91b3ae0c\93cd0c85-f3e0-495c-8bdd-df76f6fb0b87\scratchpad\fac46\regfacpub_v1.sc2'
t = open(P, encoding='cp1252', newline='').read()
a = "\t\tIF VARTYPE(oCa) = 'O' AND ATC('NRO_FIDELIZADO', oCa.UpdatableFieldList) = 0\r\n"
assert t.count(a) == 1
t = t.replace(a, "\t\tIF VARTYPE(oCa) = 'O' AND TYPE('CsrCabefac.nro_fidelizado') <> 'U' AND ATC('NRO_FIDELIZADO', oCa.UpdatableFieldList) = 0\r\n")
open(P, 'w', encoding='cp1252', newline='').write(t)
print('ok')
