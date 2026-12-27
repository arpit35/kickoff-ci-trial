"""ctrl-c.py <pattern> <command ...>: runs the command in a terminal and presses Ctrl+C once its output shows the pattern."""
import os, pty, re, sys

pattern, command = re.compile(sys.argv[1].encode()), sys.argv[2:]
pid, terminal = pty.fork()
if pid == 0:
    os.execvp(command[0], command)
seen, pressed = b'', False
while True:
    try:
        data = os.read(terminal, 65536)
    except OSError:
        break
    if not data:
        break
    os.write(1, data)
    seen = (seen + data)[-20000:]
    if not pressed and pattern.search(seen):
        pressed = True
        os.write(1, b'\n#### Ctrl+C\n')
        os.write(terminal, b'\x03')
_, status = os.waitpid(pid, 0)
print('\n#### pressed' if pressed else '\n#### never pressed')
sys.exit(os.waitstatus_to_exitcode(status) if pressed else 99)
