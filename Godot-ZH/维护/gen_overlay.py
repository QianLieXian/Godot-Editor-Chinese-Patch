"""Check a manually maintained overlay against official Godot 4.8-stable gettext catalogs."""
import csv,json,re,hashlib
from pathlib import Path
import polib
from collections import Counter
fmt=re.compile(r'%(?:%|[-+ #0]*(?:\d+|\*)?(?:\.(?:\d+|\*))?[sdbcoxXufFeEgG])')
markup=re.compile(r'\[[^\]\n]+\]')
def format_tokens(text):
 return [m.group(0) for m in fmt.finditer(text) if not (m.group(0).startswith('% ') and m.start()>0 and text[m.start()-1].isdigit() and m.end()<len(text) and 'a'<=text[m.end()]<='z')]
def key(e):return (e.msgctxt or '',e.msgid)
def loadpo(path):return {key(e):e for e in polib.pofile(path)}
domains={'editor':'editor','properties':'properties','extractable':'extractable','doc':'classes'}
edits=json.loads(Path('edits.json').read_text())
source={d:loadpo(f'templates/{p}.pot') for d,p in domains.items()}
official={d:loadpo(f'{d}-zh.po') for d in domains}
missing=[e for k,e in source['doc'].items() if k not in official['doc']]
blocks=re.split(r'(?m)^@@(\d+)[ \t]*\n',Path('doc_rows.txt').read_text())[1:]
edits['doc']={(lambda e:f'{e.msgctxt}\t{e.msgid}' if e.msgctxt else e.msgid)(missing[int(n)-1]):v.strip() for n,v in zip(blocks[::2],blocks[1::2],strict=True)}
translated_official={
 d:{k:e for k,e in official[d].items() if k in source[d] and e.translated()}
 for d in domains
}
cover={}
remaining=[]
errors=[]
for d,t in source.items():
 final=set(translated_official[d])
 revisions=0
 for s,tr in edits[d].items():
  context,msgid=s.split('\t',1) if d != 'doc' and '\t' in s else ('',s)
  k=context,msgid
  if k not in t or t[k].msgid_plural:errors.append((d,'unknown or plural',s[:60]));continue
  if not tr.strip() or format_tokens(msgid)!=format_tokens(tr):errors.append((d,'format',s[:120]));continue
  a,b=Counter(markup.findall(msgid)),Counter(markup.findall(tr))
  if a!=b: errors.append((d,'markup',s[:90],dict(a-b),dict(b-a)));continue
  revisions+=k in final and official[d][k].msgstr!=tr
  final.add(k)
 remain=set(t)-final
 cover[d]=dict(source=len(t),official=len(translated_official[d]),patched=len(final),revised=revisions,new=len(final)-len(translated_official[d]),remaining=len(remain))
 for k in t:
  if k in remain: remaining.append((d,k[0],k[1]," ".join(r[0] for r in t[k].occurrences)))
if errors:
 for e in errors:print(e)
 raise SystemExit(1)
cover['editor_domain_missing_real_before']=len(set(source['extractable'])-set(translated_official['extractable'])-set(translated_official['editor']))
output=Path('deliver/Godot-ZH/data')
def save(path,data):path.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
save(output/'overlay.json',edits)
save(output/'coverage.json',cover)
with open(output/'未覆盖条目.tsv','w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f,delimiter='\t');w.writerow(['domain','context','source','references']);w.writerows((d,c,s.replace('\n','\\n'),ref) for d,c,s,ref in remaining)
sha=lambda f:hashlib.sha256(Path(f).read_bytes()).hexdigest()
exe=Path('Godot_v4.8-stable_win64.exe')
save(output/'manifest.json',dict(inputSha256=sha(exe),inputSize=exe.stat().st_size,patchDigest=sha(output/'overlay.json')))
print(cover)
