from pathlib import Path
page = Path('site/index.html').read_text()
assert '<title>UC03 Production</title>' in page
assert any(v in page for v in ('BLUE V1','GREEN V2'))
print('PASS: application smoke tests')
