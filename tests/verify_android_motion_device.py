import re
import sys
import subprocess as sp
import time
import xml.etree.ElementTree as ET
from pathlib import Path
serial, apk_pkg, folder = sys.argv[1:]
folder = Path(folder)
folder.mkdir(parents=True, exist_ok=True)
def adb(*args):
    return sp.check_output(['adb', '-s', serial, *args], text=True)
def ui(label):
    dest = folder / f'{serial}-{label}.xml'
    for _ in range(3):
        output = adb('shell','uiautomator','dump','/sdcard/faust-motion-ui.xml')
        if 'dumped to:' not in output:
            time.sleep(.5)
            continue
        text = adb('shell','cat','/sdcard/faust-motion-ui.xml')
        if text.startswith('<?xml'):
            dest.write_text(text)
            return [n.attrib for n in ET.fromstring(text).iter('node')]
        time.sleep(.5)
    raise AssertionError('UI hierarchy unavailable')
def node(nodes, label):
    matching = [n for n in nodes if n['text']==label or n['content-desc']==label or n['content-desc'].startswith(label+' ')]
    assert matching, (label,[(n['text'],n['content-desc']) for n in nodes if n['text'] or n['content-desc']])
    return matching[0]
def tap(n, x_fraction=.5, y_fraction=.5):
    x0,y0,x1,y1 = map(int, re.findall(r'\d+', n['bounds']))
    adb('shell','input','tap',str(int(x0+(x1-x0)*x_fraction)),str(int(y0+(y1-y0)*y_fraction)))
def present(nodes, prefix):
    return any(n['text'].startswith(prefix) or n['content-desc'].startswith(prefix) for n in nodes)
def select_tab(label, direction='next'):
    for _ in range(4):
        nodes = ui('tab-search')
        tabs = [n for n in nodes if n['text']==label and n['class']=='android.widget.TextView']
        if tabs:
            tap(tabs[0])
            return ui(label.lower())
        scroll = next(n for n in nodes if n['class']=='android.widget.HorizontalScrollView')
        x0,y0,x1,y1 = map(int, re.findall(r'\d+', scroll['bounds']))
        left, right, y = x0 + (x1-x0)//8, x1 - (x1-x0)//8, (y0+y1)//2
        if direction != 'next':
            left, right = right, left
        adb('shell','input','swipe',str(right),str(y),str(left),str(y),'300')
    raise AssertionError(f'Tab {label} not reachable')

def progress(message):
    print(message, flush=True)

def enter_number(new_value):
    values = ui('number-edit-again')
    field = next(n for n in values if n['class']=='android.widget.EditText')
    tap(field)
    adb('shell','input','keyevent','KEYCODE_MOVE_END')
    adb('shell','input','keyevent', *(['KEYCODE_DEL'] * 12))
    adb('shell','input','text',new_value)
    values = ui('number-input')
    tap(next(v for v in values if v['resource-id']=='android:id/button1'))
    return ui('number-confirmed')

initial = ui('launch')
permission = next((v for v in initial if v['resource-id'].endswith(':id/permission_allow_button')), None)
if permission:
    tap(permission)
n=select_tab('Inputs')
if 'Level -30' not in node(n,'Level')['content-desc']:
    tap(node(n,'Level'))
    n=enter_number('-30')
assert 'Level -30' in node(n,'Level')['content-desc']
tap(node(n,'Level'),.9)
n=ui('step')
assert 'Level -29.5' in node(n,'Level')['content-desc']
tap(node(n,'Level'))
n=ui('number-editor')
tap(next(v for v in n if v['resource-id']=='android:id/button2'))
n=ui('cancel')
assert 'Level -29.5' in node(n,'Level')['content-desc']
tap(node(n,'Level'))
n=enter_number('-23.3')
assert 'Level -23.5' in node(n,'Level')['content-desc']
progress('PASS number steps, cancel and signed decimal quantization')
tap(node(n,'Mode'))
n=ui('menu')
tap(node(n,'Wide'))
n=ui('menu-selected')
assert 'Wide 5' in node(n,'Mode')['content-desc']
tap(node(n,'B'))
n=ui('radio-selected')
assert node(n,'B')['checked']=='true'
def drag(source, target, sy=.5, ty=.5):
    def point(view, y):
        x0,y0,x1,y1 = map(int, re.findall(r'\d+', view['bounds']))
        return str((x0+x1)//2),str(round(y0 + (y1-y0)*y))
    adb('shell','input','swipe',*point(source,sy),*point(target,ty),'400')
gain = node(n,'Gain')
drag(gain, gain, .75, .24)
n=ui('knob')
assert float(node(n,'Gain')['content-desc'].split()[1]) > -12
progress('PASS sparse menu, radio and knob drag')
n=select_tab('Meters')
assert 'Level -23.5' in node(n,'Level')['content-desc']
assert '0.5' in node(n,'Signal')['content-desc']
assert node(n,'Legacy')
progress('PASS LED, numerical readback and legacy meter are visible')
n=select_tab('Cue','previous')
tap(node(n,'Reset Cue'))
n=ui('cue-reset')
assert present(n,'Current Cue: Init')
tap(node(n,'cue'))
n=ui('cue-fired')
assert present(n,'Current Cue: Play')
n=select_tab('Counter','previous')
assert present(n,'Counter_Counter: 0.00')
tap(next(v for v in n if v['content-desc']=='Counter'))
n=ui('counter-increment')
assert present(n,'Counter_Counter: 1.00')
progress('PASS page-scoped counter tip and increment')
n=select_tab('Inputs')
assert not present(n,'Current Cue:')
tap(node(n,'Level'))
assert present(ui('before-home'),'Level')
adb('shell','input','keyevent','KEYCODE_HOME')
time.sleep(.7)
adb('shell','am','start','-W','-n',apk_pkg+'/.MainActivity')
n=ui('after-home')
assert not any(v['class']=='android.widget.EditText' for v in n)
assert 'Level -23.5' in node(n,'Level')['content-desc']
progress('PASS Cue visibility and background editor cancellation with state retained')
n=select_tab('Touch')
drag(node(n,'Momentary'),node(n,'Pad'))
n=ui('momentary-released')
assert float(node(n,'Gate')['content-desc'].split()[1]) == 0
drag(node(n,'Pad'),node(n,'Momentary'))
n=ui('pad-released')
assert float(node(n,'Gate')['content-desc'].split()[1]) == 0
progress('PASS button and pad gates release when dragged outside their bounds')
n=select_tab('Motion','previous')
tap(node(n,'Set reference'))
time.sleep(.6)
adb('shell','input','keyevent','KEYCODE_HOME')
time.sleep(.8)
prefs=adb('shell','run-as',apk_pkg,'cat','shared_prefs/'+apk_pkg+'.xml')
entries={e.attrib['name'].rsplit('/',1)[-1]:float(e.attrib['value']) for e in ET.fromstring(prefs) if e.tag=='float' and '/' in e.attrib['name']}
assert abs(entries['quaternionw'])>.9, entries
assert all(abs(entries[k])<.4 for k in ['quaternionx','quaterniony','quaternionz']), entries
assert all(abs(entries[k])<.5 for k in ['yaw','pitch','roll','useraccx','useraccy','useraccz']), entries
progress(f"PASS physical sensor reference and readback: qw={entries['quaternionw']:.4g}, pitch={entries['pitch']:.4g}")
adb('shell','am','start','-W','-n',apk_pkg+'/.MainActivity')
n=select_tab('Bounds','previous')
assert node(n,'Clipped')
assert not present(n,'Outside')
clipped = list(map(int, re.findall(r'\d+',node(n,'Clipped')['bounds'])))
width = int(re.search(r'(\d+)x\d+', adb('shell','wm','size')).group(1))
assert clipped[2] == width
progress('PASS right-edge clipping and fully outside control omission')
