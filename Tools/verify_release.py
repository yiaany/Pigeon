"""Verify staged GitHub assets against Pigeon's embedded Sparkle public key."""
import argparse
import base64
import hashlib
from pathlib import Path
import plistlib
import re
import subprocess
import tempfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
REPO = "https://github.com/yiaany/Pigeon"
SPARKLE = "{http://www.andymatuschak.org/xml-namespaces/sparkle}"
INFO = plistlib.loads((ROOT / "Info.plist").read_bytes())


def require(condition, message):
    if not condition:
        raise ValueError(message)


def verify(path, signature):
    # OpenSSL takes a SubjectPublicKeyInfo wrapper around the Ed25519 public key.
    public_key = base64.b64decode(INFO["SUPublicEDKey"], validate=True)
    with tempfile.TemporaryDirectory() as temp:
        key = Path(temp) / "key.der"
        sig = Path(temp) / "signature"
        key.write_bytes(bytes.fromhex("302a300506032b6570032100") + public_key)
        sig.write_bytes(base64.b64decode(signature, validate=True))
        subprocess.run(["openssl", "pkeyutl", "-verify", "-pubin", "-rawin", "-keyform", "DER",
                        "-inkey", key, "-in", path, "-sigfile", sig], check=True)


def signed_item(path):
    content, marker, trailer = path.read_bytes().rpartition(b"<!-- sparkle-signatures:\n")
    match = re.fullmatch(rb"edSignature: (\S+)\nlength: (\d+)\n-->\s*", trailer)
    require(marker and match and int(match[2]) == len(content), "Invalid Sparkle trailer")
    with tempfile.TemporaryDirectory() as temp:
        body = Path(temp) / "feed.xml"
        body.write_bytes(content)
        verify(body, match[1])
    channel = ET.fromstring(content).find("channel")
    require(channel.findtext(SPARKLE + "bundleIdentifier") == "dev.yiaany.Wispr", "Unexpected app ID")
    item, = channel.findall("item")
    return item


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("tag")
    parser.add_argument("--previous", type=Path)
    args = parser.parse_args()
    require(re.fullmatch(r"v\d+\.\d+\.\d+", args.tag), "Expected vMAJOR.MINOR.PATCH")
    version = args.tag[1:]
    dmg = args.folder / f"Pigeon-{version}-arm64.dmg"
    feed = args.folder / "appcast.xml"
    expected = "".join(f"{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.name}\n" for p in (dmg, feed))
    require((args.folder / "SHA256SUMS").read_text() == expected, "Invalid release checksums")
    require(INFO["SUFeedURL"] == f"{REPO}/releases/latest/download/appcast.xml", "Wrong feed URL")
    item = signed_item(feed)
    build = int(item.findtext(SPARKLE + "version"))
    require(item.findtext(SPARKLE + "shortVersionString") == version, "Incorrect update version")
    require(item.findtext(SPARKLE + "hardwareRequirements") == "arm64", "Incorrect architecture")
    project = (ROOT / "Pigeon.xcodeproj/project.pbxproj").read_text()
    for setting, value in [("CURRENT_PROJECT_VERSION", str(build)), ("MARKETING_VERSION", version)]:
        require(set(re.findall(rf"\b{setting} = ([^;]+);", project)) == {value}, f"Check {setting}")
    enclosure, = item.findall("enclosure")
    require(enclosure.get("url") == f"{REPO}/releases/download/{args.tag}/{dmg.name}", "Wrong DMG URL")
    require(int(enclosure.get("length")) == dmg.stat().st_size, "Incorrect DMG size")
    verify(dmg, enclosure.attrib[SPARKLE + "edSignature"])
    if args.previous:
        previous = signed_item(args.previous)
        require(build > int(previous.findtext(SPARKLE + "version")), "Increment the build number")
        old_version = previous.findtext(SPARKLE + "shortVersionString")
        require(tuple(map(int, version.split("."))) > tuple(map(int, old_version.split("."))),
                "Release must be newer than the current version")
    print(f"Verified Pigeon {version} (build {build}) and its signed Sparkle feed")


if __name__ == "__main__":
    main()
