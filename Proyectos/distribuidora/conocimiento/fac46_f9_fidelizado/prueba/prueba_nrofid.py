"""Prueba con ROLLBACK: columna cabefac.nro_fidelizado + vista de comprobantes. Uso: prueba_nrofid.py <empresa>"""
import re, sys
from gm_conexion import conectar

def lotes(p):
    s = open(p, encoding='utf-8').read()
    return [b for b in re.split(r'^\s*GO\s*$', s, flags=re.M | re.I) if b.strip()]

def correr(k, b):
    k.execute(b)
    while True:
        for m in (k.messages or []):
            print('  ', m[1].split(']')[-1])
        if not k.nextset():
            break

def mask(d):
    return (d[:2] + '*' * (len(d) - 4) + d[-2:]) if d else d

empresa = sys.argv[1]
base = r'J:\xsoftai\Proyectos\GMDash\desktop\SQL\puntos'
c, db = conectar(empresa)
c.autocommit = False
k = c.cursor()
k.execute("SET LOCK_TIMEOUT 5000")
try:
    k.execute("SELECT COUNT(*), SUM(total) FROM vw_gm_fidelizados_comprobantes")
    antes = tuple(k.fetchone()); print('vista antes:', antes)
    for b in lotes(base + r'\fidelizados_cuerfac.sql'):
        correr(k, b)
    fuente = lotes(base + r'\fidelizados_fuente_ctacte.sql')
    for b in fuente:
        if 'nro_fidelizado VARCHAR(11)' in b or 'vw_gm_fidelizados_comprobantes' in b or b.strip().startswith('SET '):
            correr(k, b)
    k.execute("SELECT COUNT(*), SUM(total) FROM vw_gm_fidelizados_comprobantes")
    despues = tuple(k.fetchone()); print('vista con la columna vacía:', despues, 'igual' if despues == antes else 'DISTINTA')
    # Una venta reciente de una cuenta sin documento, identificada con un fidelizado existente
    k.execute("""SELECT TOP 1 c.idmaopera FROM cabefac c JOIN maopera m ON m.id = c.idmaopera
                 LEFT JOIN vw_gm_fidelizados_cuentas_doc d ON d.idctacte = c.idctacte
                 WHERE d.nro_fidelizado IS NULL AND m.estado <> '1' ORDER BY c.idmaopera DESC""")
    idm = k.fetchone()[0]
    k.execute("SELECT TOP 1 nro_fidelizado FROM vw_gm_fidelizados WHERE LEN(nro_fidelizado) = 8")
    doc = k.fetchone()[0]
    k.execute("SELECT COUNT(*) FROM vw_gm_fidelizados_comprobantes WHERE idmaopera = ?", idm)
    print('venta', idm, 'en la vista antes de F9:', k.fetchone()[0])
    # Se graba con puntos/espacios como podría venir; la vista lo normaliza
    k.execute("UPDATE cabefac SET nro_fidelizado = ? WHERE idmaopera = ?", doc[:2] + '.' + doc[2:5] + '.' + doc[5:] + ' ', idm)
    k.execute("SELECT nro_fidelizado, cnumero, idctacte FROM vw_gm_fidelizados_comprobantes WHERE idmaopera = ?", idm)
    r = k.fetchone()
    print('después de F9:', (mask(r[0]), r[1], r[2]) if r else None, 'OK' if r and r[0] == doc else 'FALLA')
    # Cuenta con documento + otro documento en la columna: gana la columna
    k.execute("""SELECT TOP 1 c.idmaopera, d.nro_fidelizado FROM cabefac c JOIN vw_gm_fidelizados_cuentas_doc d ON d.idctacte = c.idctacte
                 WHERE d.nro_fidelizado IS NOT NULL AND d.nro_fidelizado <> ? ORDER BY c.idmaopera DESC""", doc)
    idm2, doc_cta = k.fetchone()
    k.execute("UPDATE cabefac SET nro_fidelizado = ? WHERE idmaopera = ?", doc, idm2)
    k.execute("SELECT nro_fidelizado FROM vw_gm_fidelizados_comprobantes WHERE idmaopera = ?", idm2)
    print('cuenta con doc, F9 con otro:', 'OK gana la columna' if k.fetchone()[0] == doc else 'FALLA')
    # Basura en la columna: vuelve al de la cuenta
    k.execute("UPDATE cabefac SET nro_fidelizado = '123' WHERE idmaopera = ?", idm2)
    k.execute("SELECT nro_fidelizado FROM vw_gm_fidelizados_comprobantes WHERE idmaopera = ?", idm2)
    print('columna inválida:', 'OK usa la cuenta' if k.fetchone()[0] == doc_cta else 'FALLA')
    k.execute("SELECT name FROM sys.columns WHERE name = 'nro_fidelizado' AND OBJECT_NAME(object_id) IN ('cabefac','ncabefac','dcabefac','ancabefac')")
    print('columnas:', len(k.fetchall()))
except Exception as e:
    print('ERROR:', e)
finally:
    c.rollback(); print('ROLLBACK en', empresa)
