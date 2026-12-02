"""Parità fra codice e impostazioni del telefono (test di repository, senza SDK).

Tre cose non devono divergere:
- le chiavi di `Values.mc` e i picker delle tile in `settings.xml` (50 valori);
- i device del manifest e i device che `scripts/build.sh` compila;
- le pagine di `Config.pageEnabled` e gli interruttori pagina nelle impostazioni.

Gira in CI con `python3 -m unittest discover -s coach/tests`, come gli altri test.
"""
import re
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
VALUES = ROOT / "datafield/source/core/Values.mc"
SETTINGS = ROOT / "datafield/resources/settings/settings.xml"
MANIFEST = ROOT / "datafield/manifest.xml"
BUILD = ROOT / "scripts/build.sh"
CONFIG = ROOT / "datafield/source/Config.mc"
STRINGS = ROOT / "datafield/resources/strings/strings.xml"

CIQ_NS = "http://www.garmin.com/xml/connectiq"


def value_keys():
    text = VALUES.read_text(encoding="utf-8")
    block = text.split("const VALUE_KEYS = [", 1)[1].split("];", 1)[0]
    return re.findall(r'"([a-zA-Z0-9]+)"', block)


def list_entries(property_key):
    root = ET.parse(SETTINGS).getroot()
    for setting in root.findall("setting"):
        if setting.get("propertyKey") != property_key:
            continue
        config = setting.find("settingConfig")
        return [(e.get("value"), (e.text or "").strip())
                for e in config.findall("listEntry")]
    return []


class ValueKeysTest(unittest.TestCase):

    def test_keys_are_unique_and_at_least_forty(self):
        keys = value_keys()
        self.assertGreaterEqual(len(keys), 40)
        self.assertEqual(len(keys), len(set(keys)))

    def test_tile_pickers_match_the_keys(self):
        keys = value_keys()
        for i in range(1, 5):
            entries = list_entries(f"tile{i}")
            self.assertEqual(len(entries), len(keys), f"tile{i} has a different count")
            self.assertEqual([int(v) for v, _ in entries], list(range(len(keys))))
            self.assertTrue(all(label for _, label in entries), f"tile{i} has an empty label")

    def test_tile_defaults_are_keys(self):
        keys = value_keys()
        # Config.load: time, distance, work (kJ), cadence
        for default in (0, 2, 13, 28):
            self.assertLess(default, len(keys))


class DeviceTest(unittest.TestCase):

    def test_manifest_and_build_compile_the_same_devices(self):
        root = ET.parse(MANIFEST).getroot()
        products = {p.get("id") for p in root.iter(f"{{{CIQ_NS}}}product")}
        text = BUILD.read_text(encoding="utf-8")
        match = re.search(r'DEVICES="\$\{DEVICES:-([^}]*)\}"', text)
        self.assertIsNotNone(match, "DEVICES line not found")
        compiled = set(match.group(1).split())
        # the two lists must be the same set: a device added on one side only is a bug
        self.assertEqual(products, compiled)
        self.assertGreaterEqual(len(products), 11)


class PageTest(unittest.TestCase):

    def test_every_page_has_a_switch(self):
        config = CONFIG.read_text(encoding="utf-8")
        pages = re.findall(r':(\w+)\s*=>\s*_getBool\("page(\w+)"', config)
        self.assertEqual(len(pages), 8)
        root = ET.parse(SETTINGS).getroot()
        switches = {s.get("propertyKey") for s in root.findall("setting")
                    if (s.get("propertyKey") or "").startswith("page")}
        expected = {f"page{name[0].upper()}{name[1:]}" for name, _ in pages}
        self.assertEqual(switches, expected)


class LanguageTest(unittest.TestCase):

    def test_every_language_has_the_same_strings(self):
        base = {s.get("id") for s in ET.parse(STRINGS).getroot().findall("string")}
        folders = sorted((ROOT / "datafield").glob("resources-*/strings/strings.xml"))
        self.assertGreaterEqual(len(folders), 4)
        langs = set()
        for path in folders:
            got = {s.get("id") for s in ET.parse(path).getroot().findall("string")}
            self.assertEqual(got, base, str(path))
            langs.add(path.parent.parent.name.split("-", 1)[1])

        root = ET.parse(MANIFEST).getroot()
        declared = {lang.text.strip() for lang in root.iter(f"{{{CIQ_NS}}}language")}
        self.assertEqual(langs | {"eng"}, declared)


if __name__ == "__main__":
    unittest.main()
