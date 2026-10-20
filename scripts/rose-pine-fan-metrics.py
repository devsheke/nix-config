#!/usr/bin/env python3
"""Read fan RPM from the kernel's hardware-monitoring interface."""

import json
from pathlib import Path


def read_text(path):
    try:
        return path.read_text().strip()
    except OSError:
        return ""


def collect(root=Path("/sys/class/hwmon")):
    fans = []
    for device in sorted(root.glob("hwmon*")):
        chip = read_text(device / "name") or device.name
        power_state = read_text(device / "device/power/runtime_status")
        for sensor in sorted(device.glob("fan[0-9]*_input")):
            name = sensor.stem.removesuffix("_input")
            label = read_text(device / (name + "_label")) or "Fan " + name[3:]
            rpm = None
            status = "Unavailable"
            if power_state in {"suspended", "suspending"}:
                status = "Sleeping"
            elif read_text(device / (name + "_fault")) == "1":
                status = "Sensor fault"
            else:
                try:
                    value = int(read_text(sensor))
                    if value >= 0:
                        rpm = value
                        status = ""
                except ValueError:
                    pass
            fans.append({"label": label, "chip": chip, "rpm": rpm, "status": status})
    return {"fans": fans, "message": "" if fans else "Not reported by hardware"}


if __name__ == "__main__":
    print(json.dumps(collect(), allow_nan=False))
