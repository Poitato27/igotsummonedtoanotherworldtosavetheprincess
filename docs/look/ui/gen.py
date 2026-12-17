# Builds the Heraldry mock pages: python3 gen.py, then node shot.js <names>
import pathlib
HEAD='''<!DOCTYPE html><html><head><meta charset="utf-8">
<link href="https://fonts.googleapis.com/css2?family=Grenze+Gotisch:wght@600;800&family=Alegreya+Sans:wght@500;700;800&family=Alegreya+Sans+SC:wght@700;800&display=block" rel="stylesheet">
<link rel="stylesheet" href="her.css"><style>{css}</style></head><body>'''
ICONS=pathlib.Path('icons.svg.txt').read_text()
for src in pathlib.Path('pages').glob('*.html'):
    raw=src.read_text(); css,body=raw.split('<!--BODY-->')
    pathlib.Path(src.stem+'.html').write_text(HEAD.format(css=css)+ICONS+body+'</body></html>')
