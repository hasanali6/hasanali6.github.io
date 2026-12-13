class_name UpdateRules
extends RefCounted
## Reading the GitHub release that CI keeps up to date (tag citysim-latest):
## which commit each platform's build there was made from. Pure functions,
## unit tested.
##   Android: the release notes say "... @ <short commit>. ..."
##   Windows: the installer asset's label is "CityLand-Kurulum <short commit>".

const INSTALLER := "CityLand-Kurulum.exe"
const APK := "SehirSim.apk"


## Short commit of the newest build for "android" or "windows" in a parsed
## release, or "" if it is not there (yet).
static func remote_commit(release: Dictionary, platform: String) -> String:
	if platform == "windows":
		for a: Variant in release.get("assets", []):
			if a is Dictionary and str(a.get("name", "")) == INSTALLER:
				var label := str(a.get("label", "")).strip_edges()
				var parts := label.split(" ", false)
				return parts[parts.size() - 1] if parts.size() >= 2 else ""
		return ""
	var notes := str(release.get("body", ""))
	var at := notes.find("@ ")
	if at < 0:
		return ""
	var sha := notes.substr(at + 2).split(".", false)[0].strip_edges() if notes.length() > at + 2 else ""
	return sha if sha.length() >= 7 else ""


## Download link of a release asset by name, or "".
static func asset_url(release: Dictionary, name: String) -> String:
	for a: Variant in release.get("assets", []):
		if a is Dictionary and str(a.get("name", "")) == name:
			return str(a.get("browser_download_url", ""))
	return ""


## True when the release holds a different build than the running one. A
## development run ("dev") never asks to update.
static func is_newer(local_commit: String, remote: String) -> bool:
	if local_commit == "" or local_commit == "dev" or remote == "":
		return false
	return not (remote.begins_with(local_commit) or local_commit.begins_with(remote))
