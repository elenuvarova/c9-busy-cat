"""One change in the engine's exported index.js: every playback uses the one decoded copy of a sound.

Godot's web build copies the whole decoded sound for each start (Sample.getAudioBuffer). The two mixes
of the party loop are 26 MB each, so a day with music cost 50 MB, which WebKit on Linux never gave back.
Web Audio lets any number of sources play one AudioBuffer. Usage: python3 tools/share_sounds.py <index.js>
"""
import sys

COPY = "getAudioBuffer(){return this._duplicateAudioBuffer()}"
SHARE = "getAudioBuffer(){return this._audioBuffer}"

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    code = f.read()
if code.count(COPY) != 1:
    sys.exit(f"{path}: the engine's getAudioBuffer looks different; see tools/share_sounds.py")
with open(path, "w", encoding="utf-8") as f:
    f.write(code.replace(COPY, SHARE))
