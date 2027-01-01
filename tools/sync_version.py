#!/usr/bin/env python3
"""Copy the app version from manifest.xml into resources/strings/version.xml.

Connect IQ gives an app no way to read its own manifest, so Settings > Version
shows this generated string. Run this script after changing the version in
manifest.xml, before building.
"""
import pathlib
import re
import sys
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "resources" / "strings" / "version.xml"
NS = "{http://www.garmin.com/xml/connectiq}"

app = ET.parse(ROOT / "manifest.xml").getroot().find(NS + "application")
version = app.get("version") if app is not None else None
if not version or not re.fullmatch(r"\d+(\.\d+)*", version):
    sys.exit("manifest.xml: <iq:application> needs a version such as 1.1.0")

text = f"""<!-- Generated from manifest.xml by tools/sync_version.py. Do not edit. -->
<strings>
    <string id="AppVersion" translatable="false">{version}</string>
</strings>
"""
if not OUTPUT.exists() or OUTPUT.read_text() != text:
    OUTPUT.write_text(text)
    print(f"Version updated to {version}")
else:
    print(f"Version already {version}")
