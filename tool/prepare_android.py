#!/usr/bin/env python3
"""Prépare le dossier android/ généré par `flutter create`.

- Injecte les permissions (GPS précis, arrière-plan, caméra, Internet,
  service de premier plan).
- Renomme l'application en « Champignons ».
- S'assure que l'APK release est signé (au besoin avec la clé debug,
  suffisant pour une installation personnelle hors Play Store).
- Pose un minSdk d'au moins 24 (exigé par image_picker).

Script idempotent : on peut le relancer sans casser le manifeste.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ANDROID = ROOT / "android"
MANIFEST = ANDROID / "app" / "src" / "main" / "AndroidManifest.xml"

PERMISSIONS = [
    # Réseau : obligatoire dans le manifeste principal pour l'APK release
    # (Flutter ne l'ajoute parfois que dans debug/profile).
    "android.permission.INTERNET",
    "android.permission.ACCESS_NETWORK_STATE",
    # Localisation
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.ACCESS_BACKGROUND_LOCATION",
    # Caméra + lecture de photos (galerie, Android 13+)
    "android.permission.CAMERA",
    "android.permission.READ_MEDIA_IMAGES",
    # Service de premier plan (suivi GPS écran éteint)
    "android.permission.FOREGROUND_SERVICE",
    "android.permission.FOREGROUND_SERVICE_LOCATION",
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.WAKE_LOCK",
]

# READ_EXTERNAL_STORAGE n'est utile que jusqu'à Android 12 inclus.
EXTRA_STORAGE = """    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />"""

FEATURES = """    <uses-feature android:name="android.hardware.camera" android:required="false" />
    <uses-feature android:name="android.hardware.location.gps" android:required="true" />"""

OSM_COMMENT = """    <!-- Tuiles OpenStreetMap : attribution obligatoire (« © OpenStreetMap
         contributors ») et interdiction du téléchargement massif sur
         tile.openstreetmap.org. Voir https://operations.osmfoundation.org/policies/tiles/ -->"""

IMAGE_CAPTURE_QUERY = """
        <intent>
            <action android:name="android.media.action.IMAGE_CAPTURE" />
        </intent>"""


def die(msg: str) -> None:
    print(f"ERREUR : {msg}", file=sys.stderr)
    sys.exit(1)


def ensure_permission(xml: str, name: str) -> str:
    if name in xml:
        return xml
    tag = f'    <uses-permission android:name="{name}" />'
    if "<application" in xml:
        return xml.replace("<application", f"{tag}\n    <application", 1)
    die("balise <application> introuvable dans AndroidManifest.xml")


def patch_manifest(xml: str) -> str:
    xml = re.sub(
        r'android:label="[^"]*"',
        'android:label="Champignons"',
        xml,
        count=1,
    )

    if "operations.osmfoundation.org/policies/tiles" not in xml:
        xml = xml.replace("<application", OSM_COMMENT + "\n    <application", 1)

    for perm in PERMISSIONS:
        xml = ensure_permission(xml, perm)

    if "READ_EXTERNAL_STORAGE" not in xml:
        xml = xml.replace(
            "<application",
            EXTRA_STORAGE + "\n    <application",
            1,
        )

    if "android.hardware.camera" not in xml:
        xml = xml.replace("<application", FEATURES + "\n    <application", 1)

    if "android.media.action.IMAGE_CAPTURE" not in xml:
        if "<queries>" in xml:
            xml = xml.replace("<queries>", "<queries>" + IMAGE_CAPTURE_QUERY, 1)
        else:
            xml = xml.replace(
                "</manifest>",
                "    <queries>" + IMAGE_CAPTURE_QUERY + "\n    </queries>\n</manifest>",
                1,
            )
    return xml


def patch_gradle_kts(text: str) -> str:
    # compileSdk : certains plugins récents (permission_handler_android...)
    # exigent l'API 37 ou plus ; on ne descend jamais sous 37.
    text = re.sub(
        r"compileSdk\s*=\s*flutter\.compileSdkVersion",
        "compileSdk = maxOf(37, flutter.compileSdkVersion)",
        text,
    )
    text = re.sub(
        r"compileSdk\s*=\s*(\d+)",
        lambda m: f"compileSdk = {max(37, int(m.group(1)))}",
        text,
    )
    # minSdk au moins 24
    text = re.sub(
        r"minSdk\s*=\s*flutter\.minSdkVersion",
        "minSdk = maxOf(24, flutter.minSdkVersion)",
        text,
    )
    text = re.sub(r"minSdk\s*=\s*(\d+)", lambda m: f"minSdk = {max(24, int(m.group(1)))}", text)

    # Signature release : la clé debug suffit pour un usage personnel.
    if "signingConfig = signingConfigs.getByName(\"debug\")" not in text and "signingConfig signingConfigs.debug" not in text:
        text = re.sub(
            r"(buildTypes\s*\{\s*release\s*\{)",
            r"\1\n            // Clé debug : installation personnelle uniquement, pas le Play Store.\n            signingConfig = signingConfigs.getByName(\"debug\")",
            text,
            count=1,
        )
    return text


def patch_gradle_groovy(text: str) -> str:
    text = re.sub(
        r"compileSdk(?:Version)?\s+flutter\.compileSdkVersion",
        "compileSdk Math.max(37, flutter.compileSdkVersion)",
        text,
    )
    text = re.sub(
        r"minSdk\s+flutter\.minSdkVersion",
        "minSdk Math.max(24, flutter.minSdkVersion)",
        text,
    )
    if "signingConfig signingConfigs.debug" not in text:
        text = re.sub(
            r"(release\s*\{)",
            r"\1\n            // Clé debug : installation personnelle uniquement, pas le Play Store.\n            signingConfig signingConfigs.debug",
            text,
            count=1,
        )
    return text


def remove_generated_widget_test() -> None:
    """`flutter create` ajoute test/widget_test.dart (appli compteur MyApp)
    qui ne correspond pas à ce projet et fait échouer `flutter analyze`."""
    wt = ROOT / "test" / "widget_test.dart"
    if wt.exists() and "MyApp" in wt.read_text(encoding="utf-8"):
        wt.unlink()
        print(f"Test généré supprimé : {wt}")


def main() -> None:
    if not MANIFEST.exists():
        die(
            f"{MANIFEST} est introuvable. Lance d'abord : "
            "flutter create --platforms=android --org fr.patriceleon --project-name champignons_app ."
        )

    manifest = MANIFEST.read_text(encoding="utf-8")
    MANIFEST.write_text(patch_manifest(manifest), encoding="utf-8")
    print(f"Manifeste mis à jour : {MANIFEST}")

    remove_generated_widget_test()

    kts = ANDROID / "app" / "build.gradle.kts"
    groovy = ANDROID / "app" / "build.gradle"
    if kts.exists():
        kts.write_text(patch_gradle_kts(kts.read_text(encoding="utf-8")), encoding="utf-8")
        print(f"Gradle Kotlin mis à jour : {kts}")
    elif groovy.exists():
        groovy.write_text(patch_gradle_groovy(groovy.read_text(encoding="utf-8")), encoding="utf-8")
        print(f"Gradle Groovy mis à jour : {groovy}")
    else:
        print("Avertissement : pas de build.gradle trouvé, minSdk/signature non patchés.")


if __name__ == "__main__":
    main()
