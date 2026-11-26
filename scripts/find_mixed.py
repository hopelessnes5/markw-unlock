import glob, re

out = []
# mixed Cyrillic+Latin inside a word (excluding code identifiers in backticks/urls)
for f in glob.glob('**/*.md', recursive=True):
    if '.git' in f:
        continue
    s = open(f, encoding='utf-8').read()
    for i, line in enumerate(s.split('\n'), 1):
        # strip inline code and links
        clean = re.sub(r'`[^`]*`', '', line)
        clean = re.sub(r'\]\([^)]*\)', '', clean)
        for m in re.finditer(r'[А-Яа-яЁё][A-Za-z]{2,}|[A-Za-z]{2,}[А-Яа-яЁё]', clean):
            out.append('%s:%d | %s | %s' % (f, i, m.group(), clean.strip()[:120]))
open('mixed_report.txt', 'w', encoding='utf-8').write('\n'.join(out))
