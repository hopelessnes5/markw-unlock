import re, glob

out = []
for f in glob.glob('**/*.md', recursive=True):
    if '.git' in f:
        continue
    s = open(f, encoding='utf-8').read()
    for m in re.finditer(r'[\u4e00-\u9fff\u3040-\u30ff\uac00-\ud7af]', s):
        line = s[:m.start()].count('\n') + 1
        ctx = s[max(0, m.start()-50):m.start()+50].replace('\n', ' ')
        out.append('%s:%d U+%04X [%s] | %s' % (f, line, ord(m.group()), m.group(), ctx))
open('cjk_report.txt', 'w', encoding='utf-8').write('\n'.join(out))
