"""Post-processes build/web: no offline service worker (see flutter_service_worker.js)."""
import re, shutil, sys, pathlib

out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else 'build/web')
boot = out / 'flutter_bootstrap.js'
text = boot.read_text()
text = re.sub(r'_flutter\.loader\.load\(\{.*?\}\s*\}\);', '_flutter.loader.load();', text, flags=re.S)
boot.write_text(text)
shutil.copy(pathlib.Path(__file__).with_name('flutter_service_worker.js'), out / 'flutter_service_worker.js')
print('postbuild: service worker replaced, bootstrap registers none')
