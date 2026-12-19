"""Independently decode the synthetic card using module run lengths. No camera."""
from itertools import groupby
from pathlib import Path
from xml.etree import ElementTree
import re

root = ElementTree.parse(Path(__file__).with_name("practice-label.svg"))
assert [s.text for s in root.findall(".//{*}text")] == ["ORBIT OATS", "750 mL"]
bars, = root.findall("{*}path")
coords = re.findall(r"M([0-9]+) 435h8v225h-8z", bars.get("d"))
assert "".join(f"M{x} 435h8v225h-8z" for x in coords) == bars.get("d")
pixels = [0] * 95
for x in coords:
    index, remainder = divmod(int(x) - 260, 8)
    assert remainder == 0 and 0 <= index < 95 and pixels[index] == 0
    pixels[index] = 1
assert pixels[:3] == pixels[-3:] == [1, 0, 1]
assert pixels[45:50] == [0, 1, 0, 1, 0]
widths = ["3211", "2221", "2122", "1411", "1132", "1231", "1114", "1312", "1213", "3112"]
code = "0"
for start, first in [(3, 0), (50, 1)]:
    for i in range(6):
        digit = pixels[start + 7*i:start + 7*i + 7]
        assert digit[0] == first and digit[-1] != first
        runs = "".join(str(len(list(group))) for _, group in groupby(digit))
        code += str(widths.index(runs))
assert code == "0200000000011"
assert (sum(map(int, code[::2])) + 3*sum(map(int, code[1::2]))) % 10 == 0
print("Verified synthetic label, 95 modules, EAN-13", code)
