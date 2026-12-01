"""Carga un respaldo (.sql de mysqldump/MariaDB) en una base SQLite.
Solo lee CREATE TABLE (columnas) e INSERT INTO ... VALUES. Uso:
python3 cargar_bk_sqlite.py BK.sql salida.db"""
import re, sqlite3, sys

def tipo(t):
    t = t.lower()
    if t.startswith(('int', 'tinyint', 'smallint', 'bigint')): return 'INTEGER'
    if t.startswith(('decimal', 'numeric', 'double', 'float')): return 'REAL'
    return 'TEXT'

def valores(s, i):
    """Parsea tuplas (..),(..); desde la posición i; devuelve lista de filas."""
    filas, n = [], len(s)
    while i < n:
        while i < n and s[i] in ' \n\r\t,': i += 1
        if i >= n or s[i] == ';': break
        assert s[i] == '(', s[i:i+40]
        i += 1; fila = []
        while True:
            while s[i] in ' \n\r\t': i += 1
            if s[i] == "'":
                i += 1; buf = []
                while True:
                    c = s[i]
                    if c == '\\':
                        nx = s[i+1]; buf.append({'n': '\n', 'r': '\r', 't': '\t', '0': '\0'}.get(nx, nx)); i += 2
                    elif c == "'" and s[i+1] == "'": buf.append("'"); i += 2
                    elif c == "'": i += 1; break
                    else: buf.append(c); i += 1
                fila.append(''.join(buf))
            else:
                j = i
                while s[j] not in ',)': j += 1
                tok = s[i:j].strip(); i = j
                if tok.upper() == 'NULL': fila.append(None)
                elif re.fullmatch(r'-?\d+', tok): fila.append(int(tok))
                else: fila.append(float(tok))
            while s[i] in ' \n\r\t': i += 1
            if s[i] == ',': i += 1; continue
            if s[i] == ')': i += 1; break
        filas.append(fila)
    return filas

def cargar(ruta_sql, ruta_db):
    s = open(ruta_sql, encoding='utf8').read()
    con = sqlite3.connect(ruta_db)
    for m in re.finditer(r'CREATE TABLE `(\w+)` \((.*?)\n\)', s, re.S):
        tabla, cuerpo = m.group(1), m.group(2)
        cols = re.findall(r'^\s*`(\w+)` (\w+)', cuerpo, re.M)
        con.execute(f'DROP TABLE IF EXISTS "{tabla}"')
        con.execute(f'CREATE TABLE "{tabla}" (' + ', '.join(f'"{c}" {tipo(t)}' for c, t in cols) + ')')
    for m in re.finditer(r'INSERT INTO `(\w+)` VALUES', s):
        filas = valores(s, m.end())
        if filas:
            con.executemany(f'INSERT INTO "{m.group(1)}" VALUES (' + ','.join('?' * len(filas[0])) + ')', filas)
    con.commit(); con.close()

if __name__ == '__main__':
    cargar(sys.argv[1], sys.argv[2])
