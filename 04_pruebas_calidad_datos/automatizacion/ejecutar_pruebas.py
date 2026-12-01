"""Ejecuta las pruebas de calidad (carpeta sql/) sin necesidad de MySQL.

Carga los tres respaldos (BK) en bases SQLite temporales, agrega las
funciones de MySQL que usan las pruebas (YEAR, MONTH, DAY, DATEDIFF,
REGEXP, FLOOR, CHAR_LENGTH) y guarda los resultados en la carpeta resultados/.
Las consultas que usan information_schema solo funcionan en MySQL y se omiten.

Uso (desde la raíz del repositorio):
    python 04_pruebas_calidad_datos/automatizacion/ejecutar_pruebas.py
"""
import csv, datetime as dt, math, os, re, sqlite3, sys, tempfile

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, '..', '..'))
sys.path.insert(0, AQUI)
from cargar_bk_sqlite import cargar

BK = {
    'jardineria': '01_base_origen/backup/BK_jardineria.sql',
    'staging_jardineria': '02_EA2_staging/backups/BK_staging_jardineria.sql',
    'datamart_jardineria': '03_EA3_etl_datamart/backups/BK_datamart_jardineria.sql',
}
PRUEBAS = [('Origen', '01_pruebas_origen.sql'), ('Staging', '02_pruebas_staging.sql'), ('Data mart', '03_pruebas_datamart.sql')]
SQL_DIR = os.path.join(AQUI, '..', 'sql')
RES_DIR = os.path.join(AQUI, '..', 'resultados')

def fecha(s): return dt.date.fromisoformat(str(s)[:10])

def conectar(tmp):
    con = sqlite3.connect(':memory:')
    for nombre, ruta in BK.items():
        db = os.path.join(tmp, nombre + '.db')
        cargar(os.path.join(RAIZ, ruta), db)
        con.execute(f"ATTACH DATABASE '{db}' AS {nombre}")
    con.create_function('YEAR', 1, lambda s: fecha(s).year if s else None)
    con.create_function('MONTH', 1, lambda s: fecha(s).month if s else None)
    con.create_function('DAY', 1, lambda s: fecha(s).day if s else None)
    con.create_function('DATEDIFF', 2, lambda a, b: (fecha(a) - fecha(b)).days if a and b else None)
    con.create_function('CHAR_LENGTH', 1, lambda s: len(s) if s is not None else None)
    con.create_function('FLOOR', 1, lambda x: math.floor(x) if x is not None else None)
    con.create_function('REGEXP', 2, lambda p, s: 1 if s is not None and re.search(p, s) else 0)
    return con

def consultas(texto):
    """Divide el archivo en sentencias y toma el comentario previo como título."""
    salida, titulo, buf = [], '', []
    for linea in texto.splitlines():
        if not buf and linea.startswith('-- ') and re.match(r'-- \d', linea):
            titulo = linea[3:].strip()
        if linea.strip().startswith('--') and not buf:
            continue
        buf.append(linea)
        if linea.rstrip().endswith(';'):
            salida.append((titulo, '\n'.join(buf).rstrip().rstrip(';')))
            buf = []
    return salida

def tabla_md(cols, filas):
    def f(v):
        if isinstance(v, float): return f'{v:,.2f}' if v != int(v) else f'{int(v):,}'
        return '' if v is None else str(v)
    out = ['| ' + ' | '.join(cols) + ' |', '|' + '---|' * len(cols)]
    out += ['| ' + ' | '.join(f(v) for v in r) + ' |' for r in filas]
    return '\n'.join(out)

def main():
    os.makedirs(RES_DIR, exist_ok=True)
    md = ['# Resultados de las pruebas de calidad de datos', '',
          f'Ejecución: {dt.datetime.now():%Y-%m-%d %H:%M}. Datos: respaldos (BK) del repositorio.',
          'Ejecutado con `automatizacion/ejecutar_pruebas.py` (SQLite). En MySQL Workbench se obtienen los mismos valores.', '']
    resumen_csv = []
    with tempfile.TemporaryDirectory() as tmp:
        con = conectar(tmp)
        for capa, archivo in PRUEBAS:
            md += [f'## Capa: {capa} (`sql/{archivo}`)', '']
            for titulo, sql in consultas(open(os.path.join(SQL_DIR, archivo), encoding='utf8').read()):
                md += [f'### {titulo}', '']
                if 'information_schema' in sql:
                    md += ['_Consulta solo para MySQL (usa information_schema). Resultado esperado en Workbench: 0 filas._', '']
                    continue
                cur = con.execute(sql)
                cols = [d[0] for d in cur.description]
                filas = cur.fetchall()
                md += [tabla_md(cols, filas), '']
                if cols[:1] == ['prueba']:
                    for r in filas:
                        resumen_csv.append([capa] + list(r))
                    estados = [r[-1] for r in filas]
                    md += ['**Total:** ' + ', '.join(f'{e}: {estados.count(e)}' for e in sorted(set(estados))), '']
    with open(os.path.join(RES_DIR, 'resultados_pruebas.csv'), 'w', newline='', encoding='utf-8-sig') as fh:
        w = csv.writer(fh, delimiter=';')
        w.writerow(['capa', 'prueba', 'dimension', 'regla', 'valor', 'estado'])
        w.writerows(resumen_csv)
    with open(os.path.join(RES_DIR, 'resultados_pruebas.md'), 'w', encoding='utf8') as fh:
        fh.write('\n'.join(md) + '\n')
    for capa in dict.fromkeys(r[0] for r in resumen_csv):
        est = [r[-1] for r in resumen_csv if r[0] == capa]
        print(capa, {e: est.count(e) for e in set(est)})

if __name__ == '__main__':
    main()
