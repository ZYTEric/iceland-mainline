import fcntl
import struct
import subprocess

INPUT_EVENT = struct.Struct('@llHHi')
EV_KEY = 1
KEY_F24 = 194
EVIOCGRAB = 0x40044590


def set_pen_button(value):
    # Update BTN_STYLUS on the digitizer so the compositor uses pen coordinates.
    subprocess.run(
        ['/usr/bin/nvtctl', 'send', '4e', '56', '54', '00', '02', f'{value:02x}'],
        check=True, timeout=2, stdout=subprocess.DEVNULL,
    )


def main():
    pressed = False
    with open('/dev/input/iceland_pencil_button', 'rb', buffering=0) as device:
        fcntl.ioctl(device, EVIOCGRAB, 1)
        try:
            while data := device.read(INPUT_EVENT.size):
                _, _, event_type, code, value = INPUT_EVENT.unpack(data)
                if event_type == EV_KEY and code == KEY_F24 and value in (0, 1):
                    set_pen_button(value)
                    pressed = bool(value)
        except KeyboardInterrupt:
            pass
        finally:
            if pressed:
                set_pen_button(0)


if __name__ == '__main__':
    main()
