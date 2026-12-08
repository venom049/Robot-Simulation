"""Independent FK fixtures from the pinned Xacro, without project MATLAB code."""
import hashlib
import json
import random
import xml.etree.ElementTree as ET
from pathlib import Path
import numpy as np

root = Path(__file__).resolve().parents[1]
source = root / 'assets/abb_irb1600/irb1600_10_145_macro.xacro'
tree = ET.parse(source)
joints = {item.attrib['name']: item for item in tree.iter('joint')}
rng = random.Random(42)
limits = [(-180, 180), (-90, 120), (-245, 65), (-200, 200), (-115, 115), (-400, 400)]
fixtures = []
for index in range(40):
    q = np.deg2rad([rng.uniform(lo, hi) for lo, hi in limits])
    pose = np.eye(4)
    for j in range(6):
        joint = joints['${prefix}joint_' + str(j + 1)]
        xyz = np.fromstring(joint.find('origin').attrib['xyz'], sep=' ')
        axis = np.fromstring(joint.find('axis').attrib['xyz'], sep=' ')
        # Unit quaternion rotation, independently of MATLAB Rodrigues code.
        w = np.cos(q[j] / 2)
        x, y, z = axis * np.sin(q[j] / 2)
        transform = np.eye(4)
        transform[:3, :3] = [[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
                             [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
                             [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]
        transform[:3, 3] = xyz
        pose = pose @ transform
    fixtures.append({'q': q.tolist(), 'flange': pose.tolist()})
destination = root / 'tests/fixtures/abb_fk.json'
destination.parent.mkdir(parents=True, exist_ok=True)
destination.write_text(json.dumps({'source_sha256': hashlib.sha256(source.read_bytes()).hexdigest(),
                                   'fixtures': fixtures}, indent=2), encoding='utf-8')
print(f'{len(fixtures)} original-Xacro reference poses: {destination}')
