"""Leaves files out of the Windows build that nothing in the game uses. It deletes nothing: the files stay in the repo.
Run it before every build, from the folder of the game:  python3 tools/build/not_in_the_zip.py [path of godot]
It looks for every asset that a scene, a script or a setting names, then for everything that these assets need. The rest goes
into export_presets.cfg as "not in the zip". After the build, play the packed game to the end (CODE-GUIDE.md)."""
import re, os, glob, json, subprocess, sys, tempfile
godot = sys.argv[1] if len(sys.argv) > 1 else 'godot'
skip = ('.git', '.godot', 'tests', 'tools', 'docs', 'art_source')
txt = ''
for d, _, fs in os.walk('.'):
    if os.path.relpath(d, '.').split('/')[0] in skip: continue
    for f in fs:
        if f.endswith(('.gd', '.tscn', '.tres', '.gdshader', '.gdshaderinc', '.godot')): txt += open(os.path.join(d, f), errors='ignore').read() + '\n'
files = sorted(f for f in glob.glob('assets/**/*', recursive=True) if os.path.isfile(f) and not f.endswith(('.import', '.uid')))
words = set(re.findall(r'"([^"\n]{3,200})"', txt))
patterns = [re.compile(re.sub(r'%(s|d|02d)', '[^/]*', re.escape(w.replace('res://', ''))) + '$') for w in words if w.startswith('res://assets') and '%' in w and 'props/' not in w and 'textures/' not in w]
def named(f):
    b = os.path.basename(f); st, ext = os.path.splitext(b)
    if b in txt: return True
    if f.startswith('assets/environment/props/'): return ext == '.glb' and (st in words or st.replace('prop_', '', 1) in words)
    p = f.split('/')
    if f.startswith('assets/environment/textures/') and len(p) > 4: return p[3] in words or p[3] + '/' in txt
    return any(r.match(f) for r in patterns)
work = tempfile.mkdtemp(); first = os.path.join(work, 'first.json'); need = os.path.join(work, 'need.json'); gd = os.path.join(work, 'needs.gd')
json.dump(['res://' + f for f in files if named(f)], open(first, 'w'))
open(gd, 'w').write('''extends SceneTree
func _initialize() -> void:
	var todo: Array = JSON.parse_string(FileAccess.get_file_as_string("%s"))
	var seen := {}
	while not todo.is_empty():
		var f: String = todo.pop_back()
		if seen.has(f):
			continue
		seen[f] = true
		for d: String in ResourceLoader.get_dependencies(f):
			var p: String = d.get_slice("::", 2) if d.contains("::") else d
			if p == "" and d.contains("::"):
				p = ResourceUID.get_id_path(ResourceUID.text_to_id(d.get_slice("::", 0)))
			if p != "":
				todo.append(p)
	var o := FileAccess.open("%s", FileAccess.WRITE)
	o.store_string(JSON.stringify(seen.keys()))
	o.close()
	quit()
''' % (first, need))
subprocess.run([godot, '--headless', '--path', '.', '--script', gd], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
needed = {p.replace('res://', '') for p in json.load(open(need))}
out = [f for f in files if f not in needed and os.path.exists(f + '.import')]
if len(needed) < 200 or len(out) > 0.7 * len(files): sys.exit('This looks wrong: only %d of %d files are needed. Nothing was changed.' % (len(needed), len(files)))
s = open('export_presets.cfg').read()
s = re.sub(r'export_filter="\w+"(\nexport_files=PackedStringArray\([^)]*\))?', 'export_filter="exclude"\nexport_files=PackedStringArray(' + ', '.join('"res://%s"' % f for f in out) + ')', s, count=1)
open('export_presets.cfg', 'w').write(s)
print('%d files in the game folder, %d stay out of the zip' % (len(files), len(out)))
