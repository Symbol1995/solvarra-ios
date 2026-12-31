#!/usr/bin/env python3
import os, plistlib, sys
from PIL import Image

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

icon_path = os.path.join(root, "Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
im = Image.open(icon_path)
assert im.size == (1024, 1024), f"AppIcon must be 1024x1024, got {im.size}"
assert im.mode == "RGB", f"AppIcon must be RGB without alpha, got {im.mode}"

priv_path = os.path.join(root, "Resources/PrivacyInfo.xcprivacy")
priv = plistlib.loads(open(priv_path, "rb").read())
assert priv["NSPrivacyTracking"] is False
assert "NSPrivacyTrackingDomains" not in priv

info_path = os.path.join(root, "Resources/Info.plist")
info = plistlib.loads(open(info_path, "rb").read())
assert info.get("ITSAppUsesNonExemptEncryption") is False
assert info.get("GADApplicationIdentifier"), "Missing GADApplicationIdentifier"
assert len(info.get("SKAdNetworkItems", [])) >= 10, "Missing SKAdNetworkItems"
assert info.get("UISupportedInterfaceOrientations") == ["UIInterfaceOrientationPortrait"]

for lang in ("en", "de", "ar"):
    p = os.path.join(root, f"Resources/{lang}.lproj/Localizable.strings")
    assert os.path.isfile(p) and os.path.getsize(p) > 2000, f"Missing or tiny {p}"

print("All Solvarra resource, icon, plist and privacy checks passed.")
