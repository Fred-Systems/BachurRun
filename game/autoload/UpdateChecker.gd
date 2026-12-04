extends Node

const API_URL := "https://api.github.com/repos/Fred-Systems/BachurRun/releases/latest"
const PACKAGE_ID := "com.fredsystems.bachurrun"
const EXPECTED_CERT_SHA256 := "510D1D2810852E30378FD617A8DCA61FB0C4694AEA3EA9CF5F5D14C7CB99023C"

var _busy: bool = false
var _downloading: bool = false
var _download_path: String = ""
var _download_expected: int = 0
var _poll_timer: float = 0.0
var _layer: CanvasLayer
var _dialog_label: Label
var _dialog_progress: ProgressBar
var _pending_asset: Dictionary = {}
var _pending_version: String = ""
var forced_local_version: String = ""

func _process(delta: float) -> void:
	if not _downloading or _dialog_progress == null:
		return
	_poll_timer -= delta
	if _poll_timer > 0.0:
		return
	_poll_timer = 0.15
	var f := FileAccess.open(_download_path, FileAccess.READ)
	if f != null:
		_dialog_progress.max_value = float(maxi(1, _download_expected))
		_dialog_progress.value = float(f.get_length())
		f.close()

func _local_version() -> String:
	if not forced_local_version.is_empty():
		return forced_local_version
	var f := FileAccess.open("res://version.json", FileAccess.READ)
	if f == null:
		return "1.0.0"
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return str(parsed.get("version", "1.0.0"))
	return "1.0.0"

func _parts(v: String) -> Array[int]:
	var seg := v.trim_prefix("v").split(".")
	var out: Array[int] = []
	for s in seg:
		out.append(int(s))
	while out.size() < 3:
		out.append(0)
	return out

func _is_newer(remote: String, local: String) -> bool:
	var a := _parts(remote)
	var b := _parts(local)
	for i in range(3):
		if a[i] > b[i]:
			return true
		if a[i] < b[i]:
			return false
	return false

func check() -> void:
	if _busy:
		return
	_busy = true
	_show_dialog("CHECKING FOR UPDATES", "Contacting GitHub Releases...", [], true)
	var req := HTTPRequest.new()
	req.timeout = 20.0
	add_child(req)
	var err := req.request(API_URL, ["User-Agent: BachurRun-UpdateClient", "Accept: application/vnd.github+json"], HTTPClient.METHOD_GET)
	if err != OK:
		_show_offline()
		req.queue_free()
		_busy = false
		return
	var result: Array = await req.request_completed
	req.queue_free()
	if result.is_empty():
		_show_message("NO RESPONSE", "The update server did not answer.", [{"text": "RETRY", "action": "retry", "gold": true}, {"text": "CLOSE", "action": "close"}])
		_busy = false
		return
	if int(result[1]) != 200:
		_show_message("UPDATE CHECK FAILED", "GitHub returned HTTP %d. The game still works offline." % int(result[1]), [{"text": "RETRY", "action": "retry", "gold": true}, {"text": "CLOSE", "action": "close"}])
		_busy = false
		return
	var parsed: Variant = JSON.parse_string(result[3].get_string_from_utf8())
	if not parsed is Dictionary:
		_show_message("UPDATE CHECK", "Unexpected response from the update server.", [{"text": "CLOSE", "action": "close"}])
		_busy = false
		return
	var release: Dictionary = parsed
	var version := str(release.get("tag_name", "")).trim_prefix("v")
	if version.is_empty() or not _is_newer(version, _local_version()):
		_show_message("UP TO DATE", "Bachur Run v%s is the latest version.\nAll your progress stays on this device." % _local_version(), [{"text": "OK", "action": "close"}])
		_busy = false
		return
	var apk: Dictionary = {}
	var assets: Array = release.get("assets", [])
	for a in assets:
		var asset: Dictionary = a
		if str(asset.get("name", "")).ends_with(".apk"):
			apk = asset
			break
	if apk.is_empty():
		_show_message("UPDATE FOUND", "v%s is available but no APK was attached to the release." % version, [{"text": "CLOSE", "action": "close"}])
		_busy = false
		return
	_pending_asset = apk
	_pending_version = version
	var notes := str(release.get("body", "")).substr(0, 620)
	if notes.strip_edges().is_empty():
		notes = "A new version of Bachur Run is available."
	var size_mb := float(int(apk.get("size", 0))) / 1048576.0
	_show_message("UPDATE AVAILABLE", "Version v%s  (%.1f MB)\n\n%s\n\nThe game remains fully playable offline." % [version, size_mb, notes], [
		{"text": "DOWNLOAD", "action": "download", "gold": true},
		{"text": "LATER", "action": "close"}
	])
	_busy = false

func _show_offline() -> void:
	_show_message("NO CONNECTION", "Could not reach GitHub Releases.\nYour game, coins and progress work fully offline.", [{"text": "OK", "action": "close"}])

func download_update() -> void:
	if _downloading or _pending_asset.is_empty():
		return
	_download_path = "user://BachurRun-v%s.apk" % _pending_version
	_download_expected = int(_pending_asset.get("size", 0))
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists(_download_path.get_file()):
		dir.remove(_download_path.get_file())
	_download()

func _download() -> void:
	_downloading = true
	_show_dialog("DOWNLOADING UPDATE", "Downloading Bachur Run v%s..." % _pending_version, [], true)
	var req := HTTPRequest.new()
	req.timeout = 120.0
	add_child(req)
	req.download_file = ProjectSettings.globalize_path(_download_path)
	var url := str(_pending_asset.get("browser_download_url", ""))
	var err := req.request(url, ["User-Agent: BachurRun-UpdateClient"])
	if err != OK:
		_downl_done()
		_fail("Could not start the download.")
		req.queue_free()
		return
	var result: Array = await req.request_completed
	_downl_done()
	req.queue_free()
	if result.is_empty() or int(result[1]) != 200:
		_fail("The download failed. Check your connection and try again.")
		return
	_verify_and_prompt()

func _downl_done() -> void:
	_downloading = false

func _verify_and_prompt() -> void:
	_show_dialog("VERIFYING UPDATE", "Checking checksum, package ID and signing certificate...", [], true)
	if _dialog_progress != null:
		_dialog_progress.value = 100.0
	var f := FileAccess.open(_download_path, FileAccess.READ)
	if f == null:
		_fail("Downloaded file could not be opened.")
		return
	var size: int = f.get_length()
	var digest := FileAccess.get_sha256(ProjectSettings.globalize_path(_download_path)).to_lower()
	var data := f.get_buffer(size)
	f.close()
	if size != _download_expected and _download_expected > 0:
		_fail("Download size mismatch.")
		return
	var expected_digest := str(_pending_asset.get("digest", "")).trim_prefix("sha256:").to_lower()
	if expected_digest.is_empty():
		_fail("This release has no published checksum, so the APK cannot be verified.")
		return
	if digest != expected_digest:
		_fail("SHA-256 checksum mismatch. The download may be corrupted.")
		return
	var zip := ZIPReader.new()
	var zerr := zip.open(_download_path)
	if zerr != OK:
		_fail("Downloaded file is not a valid APK.")
		return
	var manifest := zip.read_file("AndroidManifest.xml")
	zip.close()
	if not _axml_has(manifest, PACKAGE_ID):
		_fail("Package ID mismatch. This is not Bachur Run.")
		return
	if not _axml_has(manifest, _pending_version):
		_fail("Version name mismatch inside the APK.")
		return
	var cert := _cert_from_signing_block(data)
	if cert.is_empty():
		_fail("Signing certificate not found in the APK.")
		return
	var fingerprint := _sha256_bytes(cert).to_upper()
	if fingerprint != EXPECTED_CERT_SHA256:
		_fail("Signing certificate does not match the official Bachur Run key.")
		return
	var safe_path := ProjectSettings.globalize_path(_download_path)
	_show_message("UPDATE VERIFIED", "Bachur Run v%s passed all checks:\n- SHA-256 checksum\n- Package ID %s\n- Official signing certificate\n\nAndroid will ask you to confirm the installation. Your progress is preserved." % [_pending_version, PACKAGE_ID], [
		{"text": "INSTALL", "action": "install", "gold": true},
		{"text": "DELETE", "action": "delete"}
	])

func _fail(message: String) -> void:
	_downl_done()
	_show_message("VERIFICATION FAILED", message + "\n\nNo file was installed. You can try again.", [
		{"text": "RETRY", "action": "retry", "gold": true},
		{"text": "CLOSE", "action": "close"}
	])

func _sha256_bytes(data: PackedByteArray) -> String:
	var path := "user://cert_verify_tmp.bin"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_buffer(data)
	f.close()
	var r := FileAccess.open(path, FileAccess.READ)
	var hex := FileAccess.get_sha256(ProjectSettings.globalize_path(path))
	r.close()
	var d := DirAccess.open("user://")
	if d != null:
		d.remove("cert_verify_tmp.bin")
	return hex

func _u16(data: PackedByteArray, pos: int) -> int:
	return int(data[pos]) | (int(data[pos + 1]) << 8)

func _u32(data: PackedByteArray, pos: int) -> int:
	return int(data[pos]) | (int(data[pos + 1]) << 8) | (int(data[pos + 2]) << 16) | (int(data[pos + 3]) << 24)

func _u64(data: PackedByteArray, pos: int) -> int:
	return _u32(data, pos) | (_u32(data, pos + 4) << 32)

func _axml_has(data: PackedByteArray, needle: String) -> bool:
	for s in _axml_strings(data):
		if s == needle:
			return true
	return false

func _axml_strings(data: PackedByteArray) -> Array[String]:
	var out: Array[String] = []
	if data.size() < 24 or _u16(data, 0) != 0x0003:
		return out
	var off := 8
	while off + 8 <= data.size():
		var ctype := _u16(data, off)
		var hsize := _u16(data, off + 2)
		var csize := _u32(data, off + 4)
		if csize < 8 or off + csize > data.size():
			break
		if ctype == 0x0001 and hsize >= 28:
			var count := mini(_u32(data, off + 8), 4000)
			var flags := _u32(data, off + 16)
			var strings_start := _u32(data, off + 20)
			var base := off + strings_start
			for i in range(count):
				var p := base + _u32(data, off + 28 + i * 4)
				if p < 0 or p + 2 > data.size():
					continue
				if (flags & 0x100) != 0:
					var len16 := int(data[p])
					p += 1
					if (len16 & 0x80) != 0:
						len16 = ((len16 & 0x7f) << 8) | int(data[p])
						p += 1
					var len8 := int(data[p])
					p += 1
					if (len8 & 0x80) != 0:
						len8 = ((len8 & 0x7f) << 8) | int(data[p])
						p += 1
					if p + len8 <= data.size():
						out.append(data.slice(p, p + len8).get_string_from_utf8())
				else:
					var slen := _u16(data, p)
					p += 2
					if p + slen * 2 <= data.size():
						out.append(data.slice(p, p + slen * 2).get_string_from_utf16())
			return out
		off += csize
	return out

func _cert_from_signing_block(data: PackedByteArray) -> PackedByteArray:
	var start_search := maxi(0, data.size() - 66000)
	var eocd := -1
	for i in range(data.size() - 4, start_search - 1, -1):
		if data[i] == 0x50 and data[i + 1] == 0x4b and data[i + 2] == 0x05 and data[i + 3] == 0x06:
			eocd = i
			break
	if eocd < 0 or eocd + 20 > data.size():
		return PackedByteArray()
	var cd_off := _u32(data, eocd + 16)
	if cd_off < 32 or cd_off > data.size():
		return PackedByteArray()
	var footer := cd_off - 24
	if footer < 8:
		return PackedByteArray()
	var block_size := _u64(data, footer)
	if block_size <= 0 or block_size > cd_off - 8:
		return PackedByteArray()
	var pair_pos := cd_off - block_size
	while pair_pos + 12 <= footer:
		var pair_len := _u64(data, pair_pos)
		if pair_len < 4 or pair_pos + pair_len > footer:
			break
		var pair_id := _u32(data, pair_pos + 8)
		if pair_id == 0x7109871a or pair_id == 0xf05368c0 or pair_id == 0x1b93ad61:
			var cert := _cert_from_pair(data, pair_pos + 12, pair_pos + int(pair_len))
			if not cert.is_empty():
				return cert
		pair_pos += int(pair_len)
	return PackedByteArray()

func _cert_from_pair(data: PackedByteArray, start: int, limit: int) -> PackedByteArray:
	var p := start
	if p + 4 > limit:
		return PackedByteArray()
	var signers_len := _u32(data, p)
	p += 4
	var signers_end := mini(p + signers_len, limit)
	while p + 4 <= signers_end:
		var signer_len := _u32(data, p)
		p += 4
		var signer_end := mini(p + signer_len, signers_end)
		if p + 4 > signer_end:
			break
		var signed_len := _u32(data, p)
		p += 4
		var signed_end := mini(p + signed_len, signer_end)
		var q := p
		if q + 4 > signed_end:
			p = signer_end
			continue
		var digests_len := _u32(data, q)
		q += 4 + digests_len
		if q + 4 > signed_end:
			p = signer_end
			continue
		var certs_len := _u32(data, q)
		q += 4
		var certs_end := mini(q + certs_len, signed_end)
		while q + 4 <= certs_end:
			var cert_len := _u32(data, q)
			q += 4
			if cert_len < 64 or cert_len > 8192 or q + cert_len > certs_end:
				break
			return data.slice(q, q + cert_len)
		p = signer_end
	return PackedByteArray()

func _show_dialog(title: String, message: String, buttons: Array, show_progress: bool) -> void:
	if _layer != null:
		_layer.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 200
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.07, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var vp: Vector2 = Vector2(get_tree().root.size)
	panel.custom_minimum_size = Vector2(mini(430.0, vp.x - 20.0), mini(520.0, vp.y - 40.0))
	panel.add_theme_stylebox_override("panel", UIKit.style_light())
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(UIKit.title(title, 25))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(mini(390.0, vp.x - 60.0), 0)
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)
	var lbl := UIKit.label(message, 16, UIKit.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(mini(390.0, vp.x - 60.0), 60)
	content.add_child(lbl)
	var prog := ProgressBar.new()
	prog.custom_minimum_size = Vector2(mini(390.0, vp.x - 60.0), 18)
	prog.show_percentage = false
	prog.visible = show_progress
	prog.add_theme_stylebox_override("background", UIKit.style_dark())
	prog.add_theme_stylebox_override("fill", UIKit.style_gold())
	content.add_child(prog)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for b in buttons:
		var info: Dictionary = b
		var btn := UIKit.button(str(info["text"]), Vector2(160, 46), bool(info.get("gold", false)))
		btn.pressed.connect(_dialog_action.bind(str(info["action"])))
		row.add_child(btn)
	get_tree().root.add_child(layer)
	_layer = layer
	_dialog_label = lbl
	_dialog_progress = prog

func _show_message(title: String, message: String, buttons: Array) -> void:
	_show_dialog(title, message, buttons, false)

func _dialog_action(action: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_sfx", "sfx_click")
	match action:
		"download":
			_close_dialog()
			download_update()
		"install":
			var path := ProjectSettings.globalize_path(_download_path)
			var err := OS.shell_open("file://" + path)
			if err != OK:
				OS.shell_open(path)
			_close_dialog()
		"delete":
			var d := DirAccess.open("user://")
			if d != null:
				d.remove(_download_path.get_file())
			_close_dialog()
		"retry":
			_close_dialog()
			check()
		_:
			_close_dialog()

func _close_dialog() -> void:
	if _layer != null:
		_layer.queue_free()
		_layer = null
	_dialog_label = null
	_dialog_progress = null


func debug_state() -> Dictionary:
	return {
		"busy": _busy,
		"downloading": _downloading,
		"local_version": _local_version(),
		"message": _dialog_label.text if _dialog_label != null else ""
	}
