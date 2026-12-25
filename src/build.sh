#!/bin/bash
# 本地构建：把 page.js 内联进 shell.html，生成 Module_temps.asp
set -e
cd "$(dirname "$0")"
python3 - <<'PY'
js=open('page.js',encoding='utf-8').read()
html=open('shell.html',encoding='utf-8').read()
out=html.replace('/*__PAGE_JS__*/', js)
open('Module_temps.asp','w',encoding='utf-8').write(out)
print('Module_temps.asp', len(out), 'bytes')
PY
