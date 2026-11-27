"""Compare actual Android Java policies with read-only iOS C++ policy headers."""
import argparse
import math
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
p = argparse.ArgumentParser(description=__doc__)
p.add_argument('--java-home', type=Path)

a = p.parse_args()
cases = []
ios_root = ROOT / 'install/smartphone/iOS-motion/iOS'
android_root = ROOT / 'install/smartphone/android-motion/app/src/main/java/com/allensmartfaust/faustapi'
java = a.java_home / 'bin/java' if a.java_home else shutil.which('java')
javac = a.java_home / 'bin/javac' if a.java_home else shutil.which('javac')



def style(name, source, valid, fit=False, minimum=-10, maximum=10):
    cases.append((name, '\t'.join(['S', source.encode().hex(), str(minimum), str(maximum)]),
                  ('STYLE', fit) if valid else ('INVALID',)))


for kind in ['menu', 'radio']:
    style(kind + '-explicit', kind + "{'Dry':0;'Drive':2;'Wide':5}", True, True)
    style(kind + '-escape', kind + "{'A\\\'B':-2;'C\\\\D':3e0}", True, True)
    style(kind + '-unicode', kind + "{'低音':0;'Fréquence':1}", True, True)
    for label, text in [('empty', '{}'), ('trailing', "{'A':0;}"), ('duplicate-label', "{'A':0;'A':1}"),
                        ('signed-zero', "{'A':-0;'B':0}"), ('underflow', "{'A':1e-999}"),
                        ('overflow', "{'A':1e999}"), ('hex', "{'A':0x1}"), ('comma', "{'A':0,5}"),
                        ('empty-label', "{'':1}"), ('bad-escape', "{'A\\q':1}")]:
        style(kind + '-' + label, kind + text, False)
    style(kind + '-float-collision', kind + "{'A':16777216;'B':16777217}", True, False, 0, 20000000)
    style(kind + '-out-of-range', kind + "{'A':11}", True, False)
    style(kind + '-equal-range', kind + "{'A':0}", True, False, 0, 0)
    style(kind + '-float-overflow', kind + "{'A':1e39}", True, False, 0, 3e38)
    for count in [128, 129]:
        style(kind + '-options-' + str(count), kind + '{' + ';'.join("'A%d':%d" % (i, i) for i in range(count)) + '}',
              count == 128, count == 128, 0, 200)
    for count in [256, 257]:
        style(kind + '-label-bytes-' + str(count), kind + "{'" + 'A' * count + "':0}", count == 256, count == 256)
    style(kind + '-unicode-bytes-258', kind + "{'" + '中' * 86 + "':0}", False)
style('input-65536', 'menu' + ' ' * (65536 - len("menu{'A':0}")) + "{'A':0}", True, True)
style('input-65537', 'menu' + ' ' * (65537 - len("menu{'A':0}")) + "{'A':0}", False)
for kind in ['led', 'numerical', 'knob']:
    style(kind + '-no-enum-options', kind, True, False)

types = ['button', 'checkbox', 'hslider', 'vslider', 'nentry', 'hbargraph', 'vbargraph',
         'pad', 'trigCue', 'nextCue', 'prevCue', 'trigCounter', 'setRef']
for kind in ['led', 'numerical', 'knob', 'menu', 'radio', 'invalid']:
    source = kind + ("{'A':0;'B':2}" if kind in ['menu', 'radio'] else '')
    allowed = (['hbargraph', 'vbargraph'] if kind in ['led', 'numerical'] else
               ['hslider', 'vslider'] if kind == 'radio' else
               ['hslider', 'vslider', 'nentry'] if kind in ['knob', 'menu'] else [])
    for control in types:
        cases.append(('fits-' + kind + '-' + control, '\t'.join(['F', source.encode().hex(), control]),
                      ('FITS', control in allowed)))

for name, lo, hi, step, value, direction, expected in [
    ('edit-round', -60, 0, .5, '-23.3', 0, -23.5),
    ('edit-tie', -60, 0, .5, '-23.25', 0, -23),
    ('offset-tie', -1, 1, .5, '-.75', 0, -.5),
    ('scientific', -60, 0, .5, '-2.33e1', 0, -23.5),
    ('min', -60, 0, .5, '-60', 0, -60), ('max', -60, 0, .5, '0', 0, 0),
    ('below', -60, 0, .5, '-61', 0, None), ('above', -60, 0, .5, '1', 0, None),
    ('lower-clamp', -60, 0, .5, '-60', -1, -60), ('upper-clamp', -60, 0, .5, '0', 1, 0),
    ('negative-half-increment', -60, 0, .5, '-60.25', -1, -60),
    ('unaligned-max', 10, 20, 3, '20', 0, 19),
    ('zero-step', -60, 0, 0, '-30', 0, None), ('equal-bounds', 0, 0, 1, '0', 0, None),
]:
    cases.append((name, '\t'.join(map(str, ['N', lo, hi, step, value, direction])),
                  ('INVALID',) if expected is None else ('NUMBER', expected)))
for fine in [False, True]:
    for delta in [-1000, -24, 0, 24, 2000]:
        expected = min(1, max(0, .5 + delta / 240 * (.1 if fine else 1)))
        cases.append(('knob-' + str((fine, delta)), '\t'.join(map(str, ['K', .5, delta, 240, str(fine).lower()])), ('NUMBER', expected)))


for name, x, y, w, h, expected in [
    ('canvas', 0, 0, 100, 100, (0, 0, 317, 491)),
    ('lower-edge', 90, 90, 40, 40, (285, 441, 317, 491)),
    ('upper-edge', -10, -20, 35, 45, (0, 0, 79, 122)),
    ('overflow-safe', 99, 0, 2147483647, 2, (313, 0, 317, 9)),
    ('outside', 100, 0, 50, 50, None),
    ('zero-width', 0, 0, 0, 100, None),
    ('negative-height', 0, 0, 100, -5, None),
]:
    cases.append((name, '\t'.join(map(str, ['G', x, y, w, h])),
                  ('GEOMETRY', *expected) if expected else ('INVALID',)))

c = math.sqrt(.5)
for name, command, expected in [
    ('reference', ['P', 1, c, 0, 0, c], (1, 0, 0, 0, 0, 0, 0)),
    ('yaw-quarter-turn', ['P', 0, 0, 0, 0, 1], (c, 0, 0, c, math.pi/2, 0, 0)),
    ('quaternion-sign', ['P', 0, 0, 0, 0, -1], (c, 0, 0, c, math.pi/2, 0, 0)),
    ('invalid-sample', ['P', 0, 0, 0, 0, 0], None),
    ('reset-pose', ['P', 1, 1, 0, 0, 0], (1, 0, 0, 0, 0, 0, 0)),
    ('roll-quarter-turn', ['P', 0, c, c, 0, 0], (c, c, 0, 0, 0, 0, math.pi/2)),
    ('pitch-tilt', ['P', 0, math.cos(.2), 0, math.sin(.2), 0],
     (math.cos(.2), 0, math.sin(.2), 0, 0, .4, 0)),
]:
    cases.append((name, '\t'.join(map(str, command)), ('POSE', *expected) if expected else ('INVALID',)))


def run(cmd, **kwargs):
    output = subprocess.run(list(map(str, cmd)), capture_output=True, text=True, **kwargs)
    if output.returncode:
        raise RuntimeError(output.stderr)
    return output.stdout


def decoded(line):
    parts = line.split('\t')
    if parts[0] == 'INVALID':
        return ('INVALID',)
    if parts[0] in ('NUMBER', 'GEOMETRY', 'POSE'):
        return (parts[0], *map(float, parts[1:]))
    if parts[0] == 'FITS':
        return ('FITS', parts[1] == 'true')
    return ('STYLE', parts[1] == 'true', [(x.split('=')[0], float(x.split('=')[1])) for x in parts[2:]])


with tempfile.TemporaryDirectory(prefix='shcui-contract-') as tmp:
    tmp = Path(tmp)
    cpp = tmp / 'ios-policy'
    run(['xcrun', 'clang++', '-std=c++11', '-I', ios_root, ROOT / 'tests/ShcuiContractRunner.cpp', '-framework', 'CoreGraphics', '-o', cpp])
    sources = [android_root / (name + '.java') for name in ['ShcuiStyleDescriptor', 'ShcuiNumberPolicy', 'ShcuiKnobPolicy', 'ShcuiGeometry', 'ShcMotionPose']]
    run([javac, '-d', tmp, *sources, ROOT / 'tests/ShcuiContractRunner.java'])
    protocol = '\n'.join(c[1] for c in cases) + '\n'
    android = run([java, '-cp', tmp, 'com.allensmartfaust.faustapi.ShcuiContractRunner'], input=protocol).splitlines()
    ios = run([cpp], input=protocol).splitlines()
    assert len(android) == len(ios) == len(cases)
    for (name, _, expected), java_line, cpp_line in zip(cases, android, ios):
        j, c = decoded(java_line), decoded(cpp_line)
        if expected[0] in ('NUMBER', 'POSE', 'GEOMETRY'):
            for actual in (j, c):
                assert actual[0] == expected[0] and len(actual) == len(expected), (name, actual, expected)
                assert all(math.isclose(v, want, abs_tol=1e-9)
                           for v, want in zip(actual[1:], expected[1:])), (name, actual, expected)
        else:
            assert j == c and j[:len(expected)] == expected, (name, j, c, expected)
print(f'PASS: {len(cases)} shared cases for Java and Objective-C++ Motion templates')
