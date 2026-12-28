"""Joins the two bake results into wardrobe.json, which the game reads."""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from items import I
OUT = os.environ.get('WARDROBE_OUT', os.path.join(HERE, '../../assets/chars/wardrobe'))
m, f = (json.load(open(os.path.join(OUT, f'fit_{s}.json'))) for s in 'mf')
ref = {**f['ref'], **m['ref']}
items = {i[0]: ref[i[0]] for i in I}
json.dump(dict(items=items, fit=dict(m=m['fit'], f=f['fit'])), open(os.path.join(OUT, 'wardrobe.json'), 'w'), separators=(',', ':'))
for s in 'mf':
    os.remove(os.path.join(OUT, f'fit_{s}.json'))
