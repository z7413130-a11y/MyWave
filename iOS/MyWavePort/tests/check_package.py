"""Verify the two independent tweak filters and filenames in a staged package."""
import plistlib
import sys
from pathlib import Path

root = Path(sys.argv[1])
for name in ('MyWave', 'MyWaveProbe'):
    with (root / f'{name}.plist').open('rb') as f:
        data = plistlib.load(f)
    assert data == {'Filter': {'Bundles': ['com.spotify.client']}}, (name, data)
    assert (root / f'{name}.dylib').stat().st_size > 0
print('Both tweak filters and binaries validated.')
