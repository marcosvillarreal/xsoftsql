"""Extrae los metodos de logica de frmeditmenu_v1.sc2 a una clase Custom para probarlos sin la interfaz."""
import re, sys

src, dst = sys.argv[1], sys.argv[2]
t = open(src, encoding='cp1252', newline='').read()
nombres = ['armar_doacce', 'codigo_nuevo', 'ejecutar_lote', 'existe_codigo', 'hermano_siguiente',
           'hijo_maximo', 'leer_doacce', 'menu_firma', 'menu_guardar', 'menu_leer', 'nodo_agregar',
           'nodo_borrar', 'nodo_modificar', 'prompt_de', 'renombrar_rama', 'sqltexto', 'tiene_hijos']
partes = []
for n in nombres:
    m = re.search(r'\tPROCEDURE ' + n + r'\r\n(.*?)\tENDPROC\r\n', t, re.S)
    assert m, n
    partes.append('\tPROCEDURE ' + n + '\r\n' + m.group(1) + '\tENDPROC\r\n')
cab = ('DEFINE CLASS TestMenu AS Custom\r\n'
       '\tnidprograma = 1\r\n\tnidtemp = 0\r\n\tcfirma = ""\r\n\tcmensaje = ""\r\n'
       '\tlcambios = .F.\r\n\tldoaccefijo = .F.\r\n')
open(dst, 'wb').write((cab + '\r\n'.join(partes) + 'ENDDEFINE\r\n').encode('cp1252'))
print('ok', len(partes))
