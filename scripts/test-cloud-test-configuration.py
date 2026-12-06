#!/usr/bin/env python3
"""Check CI action selection and the security boundary without building or signing."""
import itertools
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix="aevora-cloud-config-") as temporary:
    checkout = Path(temporary)
    for relative in ("Configuration", "Aevora/Services", "AevoraWidgets"):
        (checkout / relative).mkdir(parents=True, exist_ok=True)
    for relative in ("Aevora/Services/TimerSurfaceSnapshot.swift", "AevoraWidgets/TimerSurfaceSnapshot.swift"):
        shutil.copy2(root / relative, checkout / relative)
    generated = checkout / "Configuration/Aevora-CloudTests.generated.xcconfig"
    cases = 0
    for cloud, platform, action in itertools.product(
        ("", "FALSE", "TRUE"), ("iOS", "macOS"),
        ("build", "analyze", "archive", "build-for-testing", "test-without-building")
    ):
        # Seed stale state: every nonmatching invocation must remove it.
        generated.write_text("stale\n")
        environment = dict(os.environ, CI_PRIMARY_REPOSITORY_PATH=str(checkout),
                           CI_XCODE_CLOUD=cloud, CI_PRODUCT_PLATFORM=platform,
                           CI_XCODEBUILD_ACTION=action)
        subprocess.run([str(root / "ci_scripts/ci_post_clone.sh")], env=environment,
                       check=True, stdout=subprocess.DEVNULL)
        expected = cloud == "TRUE" and platform == "macOS" and action == "build-for-testing"
        assert generated.exists() == expected, (cloud, platform, action)
        if expected:
            assert generated.read_text() == "AEVORA_MACOS_ENTITLEMENTS = Configuration/Aevora-macOS-CloudTests.entitlements\n"
        cases += 1

production = plistlib.loads((root / "Configuration/Aevora-macOS.entitlements").read_bytes())
test = plistlib.loads((root / "Configuration/Aevora-macOS-CloudTests.entitlements").read_bytes())
restricted = {
    "com.apple.developer.aps-environment",
    "com.apple.developer.icloud-container-environment",
    "com.apple.developer.icloud-container-identifiers",
    "com.apple.developer.icloud-services",
}
assert production.keys() - test.keys() == restricted
assert test == {key: value for key, value in production.items() if key not in restricted}
project = plistlib.loads(subprocess.check_output(["plutil", "-convert", "xml1", "-o", "-", str(root / "Aevora.xcodeproj/project.pbxproj")]))
objects = project["objects"]
app = objects["05007C91DD3072B8E4019D08"]
configs = objects[app["buildConfigurationList"]]["buildConfigurations"]
for identifier in configs:
    config = objects[identifier]
    settings = config["buildSettings"]
    if config["name"] == "Release":
        assert "baseConfigurationReference" not in config
        assert settings["CODE_SIGN_ENTITLEMENTS[sdk=macosx*]"] == "Configuration/Aevora-macOS.entitlements"
    else:
        assert settings["CODE_SIGN_ENTITLEMENTS[sdk=macosx*]"] == "$(AEVORA_MACOS_ENTITLEMENTS)"
        assert objects[config["baseConfigurationReference"]]["path"] == "Configuration/Aevora-Debug.xcconfig"
print(f"PASS: {cases} CI contexts; only iCloud and APNs rights removed; Release independently retains production rights")
