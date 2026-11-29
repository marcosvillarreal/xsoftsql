# Lanza la prueba VFP con la cadena de conexión en una variable de entorno (no se escribe en disco ni se imprime).
import os, subprocess, sys
sys.path.insert(0, r'C:/Users/Usuario/AppData/Local/Temp/claude/70cb866b91b3ae0c/93cd0c85-f3e0-495c-8bdd-df76f6fb0b87/scratchpad')
from gm_conexion import config_erp
e = config_erp('juma')
env = dict(os.environ)
env['GM_CONN'] = f"Provider=SQLOLEDB.1;Persist Security Info=False;User ID={e['username']};Password={e['password']};Initial Catalog={e['database']};Data Source={e['server']};"
here = os.path.dirname(os.path.abspath(__file__))
env['GM_LOG'] = os.path.join(here, 't.log')
if os.path.exists(env['GM_LOG']):
    os.remove(env['GM_LOG'])
try:
    subprocess.run([r'C:\Program Files (x86)\Microsoft Visual FoxPro 9\vfp9.exe', '-t', os.path.join(here, 't.prg')], env=env, timeout=300)
except subprocess.TimeoutExpired:
    print('VFP no terminó en 300 s (se cerró)')
print(open(env['GM_LOG'], encoding='cp1252').read() if os.path.exists(env['GM_LOG']) else 'sin log')
