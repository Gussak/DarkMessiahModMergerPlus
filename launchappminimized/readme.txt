This utility manage processes and windows.

This tool is meant to provide interactive multithreading jobs using xterm windows as active thread holder on Linux without messing normal system usage by avoiding their focus grab.

What it tries to do is equivalent to options like --start-minimized --start-hidden that all terminals in Linux (that I tried) fail to provide properly (with full proper no focus grab).

Allowing grabbing focus breaks: text typing really bad and window navigation too.

It works well like 99% of the time (preventing focus grab).
