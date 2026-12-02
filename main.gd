extends Control

class MenuIcon extends Control:
	var kind: String = "pad"

	func _init(k: String = "pad") -> void:
		kind = k
		custom_minimum_size = Vector2(28, 28)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var col := Color.WHITE
		match kind:
			"pad":
				draw_rect(Rect2(c.x - 10, c.y - 6, 20, 12), col, true)
				draw_circle(Vector2(c.x - 8, c.y + 3), 4.5, col)
				draw_circle(Vector2(c.x + 8, c.y + 3), 4.5, col)
				draw_line(Vector2(c.x - 6, c.y - 2), Vector2(c.x - 6, c.y + 2), Color(0.05, 0.25, 0.35), 2.0)
				draw_line(Vector2(c.x - 8, c.y), Vector2(c.x - 4, c.y), Color(0.05, 0.25, 0.35), 2.0)
				draw_circle(Vector2(c.x + 6, c.y - 2), 1.6, Color(0.05, 0.25, 0.35))
				draw_circle(Vector2(c.x + 8, c.y + 1), 1.6, Color(0.05, 0.25, 0.35))
			"star":
				var pts := PackedVector2Array()
				for i in 10:
					var ang := -PI * 0.5 + i * PI / 5.0
					var r := 11.0 if i % 2 == 0 else 4.8
					pts.append(c + Vector2(cos(ang), sin(ang)) * r)
				draw_colored_polygon(pts, col)
			"clock":
				draw_arc(c, 10.0, 0.0, TAU, 28, col, 2.2, true)
				draw_line(c, c + Vector2(0, -6), col, 2.2, true)
				draw_line(c, c + Vector2(5, 2), col, 2.2, true)
			"download":
				draw_line(Vector2(c.x, c.y - 9), Vector2(c.x, c.y + 4), col, 2.6, true)
				draw_line(Vector2(c.x - 5, c.y - 1), Vector2(c.x, c.y + 5), col, 2.6, true)
				draw_line(Vector2(c.x + 5, c.y - 1), Vector2(c.x, c.y + 5), col, 2.6, true)
				draw_line(Vector2(c.x - 9, c.y + 9), Vector2(c.x + 9, c.y + 9), col, 2.6, true)
			"gear":
				draw_arc(c, 6.2, 0.0, TAU, 24, col, 3.0, true)
				for i in 8:
					var a := i * TAU / 8.0
					draw_line(c + Vector2(cos(a), sin(a)) * 7.2, c + Vector2(cos(a), sin(a)) * 10.8, col, 2.8, true)

class CurvedBladeText extends Control:
	var text_str: String = ""
	var curve_dir: float = -1.0
	var glow_color: Color = Color.CYAN
	var active_glow: float = 0.0

	func _init(label_text: String = "") -> void:
		text_str = label_text
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if text_str == "" or size.y <= 10.0:
			return
		var font := ThemeDB.fallback_font
		var fsize := 23
		var y_cur := 152.0
		for i in text_str.length():
			var ch := text_str.substr(i, 1)
			var cw := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
			var ym := y_cur + cw * 0.5
			var y_norm := (ym / size.y) * 2.0 - 1.0
			var curve_off := ((1.0 - y_norm * y_norm) - 0.38) * (-curve_dir) * 0.44
			var x_pos := (0.5 + curve_off) * size.x
			var dx_dy := (-2.0 * y_norm * (2.0 / size.y) * (-curve_dir) * 0.44) * size.x
			var ang := PI * 0.5 - atan(dx_dy)

			draw_set_transform(Vector2(x_pos, ym), ang, Vector2.ONE)
			var base_pos := Vector2(-cw * 0.5, fsize * 0.34)

			# Soft outer neon glow passes
			var aura := glow_color
			aura.a = 0.14 + active_glow * 0.14
			for ox in [-3.5, 0.0, 3.5]:
				for oy in [-3.5, 0.0, 3.5]:
					if ox != 0.0 or oy != 0.0:
						draw_string(font, base_pos + Vector2(ox, oy), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, aura)

			var halo := glow_color.lightened(0.25)
			halo.a = 0.28 + active_glow * 0.25
			for ox in [-1.5, 1.5]:
				for oy in [-1.5, 1.5]:
					draw_string(font, base_pos + Vector2(ox, oy), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, halo)

			# Crisp bright core
			draw_string(font, base_pos, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color.WHITE)
			y_cur += cw + 1.5

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

const BLADES := [
	{"name": "PlayStation", "subtitle": "Your PlayStation Collection", "color": Color("#6434FF"), "accent": Color("#8D6BFF"), "secondary": Color("#2E6BFF"), "bg_base": Color("#09041E"), "short": "PS"},
	{"name": "Nintendo", "subtitle": "Your Nintendo Collection", "color": Color("#E60012"), "accent": Color("#FF3B4E"), "secondary": Color("#FF8C42"), "bg_base": Color("#1E0306"), "short": "N"},
	{"name": "Xbox", "subtitle": "Your Xbox Collection", "color": Color("#108E18"), "accent": Color("#2BE04B"), "secondary": Color("#00C49A"), "bg_base": Color("#041908"), "short": "XB"},
	{"name": "RetroArch", "subtitle": "Your RetroArch Playlists & Cores", "color": Color("#00B894"), "accent": Color("#00E5FF"), "secondary": Color("#0984E3"), "bg_base": Color("#02181A"), "short": "RA"},
	{"name": "Steam", "subtitle": "Your Steam Library", "color": Color("#00A8FF"), "accent": Color("#2EE66B"), "secondary": Color("#00C2FF"), "bg_base": Color("#031910"), "short": "ST"},
	{"name": "Epic Games", "subtitle": "Your Epic Games Library", "color": Color("#4A5162"), "accent": Color("#7F8FA6"), "secondary": Color("#38ADA9"), "bg_base": Color("#0B0E14"), "short": "EP"},
	{"name": "GOG", "subtitle": "Your DRM-Free GOG Library", "color": Color("#8B3DFF"), "accent": Color("#C25BFF"), "secondary": Color("#5352ED"), "bg_base": Color("#120522"), "short": "GOG"},
	{"name": "Ubisoft", "subtitle": "Your Ubisoft Library", "color": Color("#006FFF"), "accent": Color("#33A1FF"), "secondary": Color("#00D2D3"), "bg_base": Color("#031024"), "short": "UBI"},
	{"name": "EA", "subtitle": "Your EA Library", "color": Color("#FF4D1A"), "accent": Color("#FF793F"), "secondary": Color("#FFB142"), "bg_base": Color("#210902"), "short": "EA"},
	{"name": "System", "subtitle": "System Settings, OpenRGB & Hardware Specs", "color": Color("#546E7A"), "accent": Color("#00E676"), "secondary": Color("#26C6DA"), "bg_base": Color("#070D10"), "short": "SYS"}
]

const BLADE_SVGS := {
	"PlayStation": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><path fill="#FFFFFF" d="M26 11v39l8 2.8V21.5c0-2.6 1.2-4 3.2-3.3 2.3.7 3.2 2.8 3.2 5.6v9.8c5.6 2.7 9.8 0 9.8-7.4 0-7.5-2.7-10.7-10.3-13.2L26 11z"/><path fill="#FFFFFF" d="M24 41.2l-13.6 4.8c-4.2 1.6-4.8 4.4-1.4 5.9 3.4 1.5 8.8 1.6 12.8.2L24 51.3v-4.2l-2.6.9c-2.2.7-4.8.5-5.7-.4-.8-.8-.1-1.9 2.1-2.7L24 42.7v-1.5z"/><path fill="#FFFFFF" d="M36 44.5v4.3l14.5-5.1c4.1-1.5 4.9-4.1 1.6-5.5-3.3-1.4-8.6-1.5-12.7 0L36 39.4v4.1l3.6-1.3c2.3-.8 4.9-.6 5.8.2.8.8.1 1.9-2.2 2.7L36 47.6z"/></svg>',
	"Nintendo": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect x="7" y="7" width="50" height="50" rx="12" fill="none" stroke="#FFFFFF" stroke-width="3.5"/><path fill="#FFFFFF" d="M29 14H21c-4 0-7 3-7 7v22c0 4 3 7 7 7h8V14zm-7.5 16.5a3.5 3.5 0 1 1 0-7 3.5 3.5 0 0 1 0 7z"/><path fill="none" stroke="#FFFFFF" stroke-width="3.5" d="M35 14h8c3.8 0 7 3.2 7 7v22c0 3.8-3.2 7-7 7h-8V14z"/><circle cx="42.5" cy="36" r="3.8" fill="#FFFFFF"/></svg>',
	"Xbox": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><circle cx="32" cy="32" r="24" fill="#FFFFFF" fill-opacity="0.18" stroke="#FFFFFF" stroke-width="3"/><path fill="#FFFFFF" d="M20.5 14.5C24 12.2 27.9 11 32 11s8 1.2 11.5 3.5c-4.3 1.7-8.2 4.6-11.5 8.1-3.3-3.5-7.2-6.4-11.5-8.1z"/><path fill="#FFFFFF" d="M13.6 21.8C11.3 25.4 10 29.6 10 34c0 5.9 2.3 11.2 6.1 15.1.8-6.4 4.8-13.4 11.1-18.8-4.5-4.3-9.3-7.2-13.6-8.5z"/><path fill="#FFFFFF" d="M50.4 21.8c-4.3 1.3-9.1 4.2-13.6 8.5 6.3 5.4 10.3 12.4 11.1 18.8C51.7 45.2 54 39.9 54 34c0-4.4-1.3-8.6-3.6-12.2z"/></svg>',
	"RetroArch": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><path fill="#FFFFFF" d="M18 14h5v5h-5zm23 0h5v5h-5zM23 19h5v5h-5zm13 0h5v5h-5zM18 24h28v15H18zm-5 5h5v10h-5zm33 0h5v10h-5zM13 39h5v5h-5zm10 0h5v5h-5zm13 0h5v5h-5zm10 0h5v5h-5zM18 44h10v5H18zm18 0h10v5H36z"/><rect x="23" y="28" width="5" height="5" fill="#043038"/><rect x="36" y="28" width="5" height="5" fill="#043038"/></svg>',
	"Steam": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><circle cx="32" cy="32" r="26" fill="#FFFFFF"/><path fill="#0C2A44" d="M6.2 35.4l13.7 5.7a7.8 7.8 0 0 0 14.9-2.8l10.6-7.6a10.4 10.4 0 1 0-10.9-17.6L26.8 25a7.8 7.8 0 0 0-5.4 3.4L6.8 22.3a26 26 0 0 0-.6 13.1z"/><circle cx="40.5" cy="22.5" r="6.5" fill="#FFFFFF"/><circle cx="40.5" cy="22.5" r="3.8" fill="#0C2A44"/><circle cx="27" cy="38" r="4.6" fill="#FFFFFF"/></svg>',
	"Epic Games": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><path fill="#1E222B" stroke="#FFFFFF" stroke-width="3.5" d="M13 10h38v33L32 55 13 43V10z"/><path fill="#FFFFFF" d="M22 18h20v5H27v5h12v5H27v5h15v5H22V18z"/></svg>',
	"GOG": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect x="8" y="8" width="48" height="48" rx="10" fill="#6D1EEB" stroke="#FFFFFF" stroke-width="2.5"/><circle cx="19" cy="23" r="5" fill="none" stroke="#FFFFFF" stroke-width="3"/><circle cx="32" cy="23" r="5" fill="none" stroke="#FFFFFF" stroke-width="3"/><circle cx="45" cy="23" r="5" fill="none" stroke="#FFFFFF" stroke-width="3"/><circle cx="19" cy="40" r="5" fill="none" stroke="#FFFFFF" stroke-width="3"/><circle cx="32" cy="40" r="5" fill="none" stroke="#FFFFFF" stroke-width="3"/><path fill="none" stroke="#FFFFFF" stroke-width="3" d="M40 45V35l5 5 5-5v10"/></svg>',
	"Ubisoft": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><circle cx="32" cy="32" r="24" fill="none" stroke="#FFFFFF" stroke-width="4.5"/><path fill="none" stroke="#FFFFFF" stroke-width="4.5" stroke-linecap="round" d="M32 14c10 0 17 7.5 17 17 0 9-7 15-15.5 15-7.5 0-13-5.2-13-12 0-6 4.5-10 10.5-10 4.8 0 8.5 3.3 8.5 7.5 0 3.6-2.8 6.2-6.2 6.2-2.8 0-4.8-1.9-4.8-4.3"/></svg>',
	"EA": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><circle cx="32" cy="32" r="25" fill="#FF2222" stroke="#FFFFFF" stroke-width="2.5"/><path fill="#FFFFFF" d="M17 22h14l-2 4.5h-9l-1 3.5h8l-1.8 4.2h-8l-1.2 4h9.5L23.5 43H10l7-21z"/><path fill="#FFFFFF" d="M37.5 22h6.2l6.3 21h-5.8l-1.1-4.2h-7l-2.3 4.2H28l9.5-21zm1.8 6.5l-2.6 6.2h5.2l-2.6-6.2z"/></svg>',
	"System": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><path fill="#FFFFFF" fill-rule="evenodd" d="M29 8h6l2 7 6 2.5 6-3.5 4.2 4.2-3.5 6 2.5 6 7 2v6l-7 2-2.5 6 3.5 6-4.2 4.2-6-3.5-6 2.5-2 7h-6l-2-7-6-2.5-6 3.5-4.2-4.2 3.5-6-2.5-6-7-2v-6l7-2 2.5-6-3.5-6 4.2-4.2 6 3.5 6-2.5 2-7zm3 14a10 10 0 1 0 0 20 10 10 0 0 0 0-20z"/></svg>'
}

var logo_cache := {}

func _get_blade_logo(bname: String, svg_scale: float = 1.5) -> Texture2D:
	var key := "%s_%.1f" % [bname, svg_scale]
	if logo_cache.has(key):
		return logo_cache[key]
	var svg_str: String = String(BLADE_SVGS.get(bname, ""))
	if svg_str == "":
		return null
	var img := Image.new()
	if img.load_svg_from_string(svg_str, svg_scale) == OK:
		var tex := ImageTexture.create_from_image(img)
		logo_cache[key] = tex
		return tex
	return null

const GAME_MENU_ITEMS: Array[String] = ["Library", "Favorites", "Recently Played", "Free Games & Downloads", "Settings"]
const GAME_MENU_ICONS: Array[String] = ["pad", "star", "clock", "download", "gear"]
const SYSTEM_MENU_ITEMS: Array[String] = ["System Specs", "OpenRGB & Lighting", "Free Games RSS (All)", "Storage & Drives", "Library Scanner"]
const SYSTEM_MENU_ICONS: Array[String] = ["gear", "star", "download", "pad", "clock"]

var games_db: Array = []
var free_games_feed: Array = []

var system_specs := {
	"os": "Bazzite Linux", "kernel": "", "hostname": "bazzite", "session": "Wayland",
	"cpu": "Scanning CPU...", "gpu": "", "ram": "Scanning RAM...", "storage": [], "retroarch": "Scanning..."
}

var favorites_set := {}
var store_status := {"Epic Games": false, "GOG": false, "Ubisoft": false, "EA": false}
var use_scopebuddy := true
var current_blade := 4
var current_menu := 0
var in_subview := false
var subview_index := 0
var search_open := false
var search_query := ""

# OpenRGB state: "follow" (OpenRGB controls UI), "push" (Blade controls OpenRGB), "off"
var openrgb_mode := "follow"
var openrgb_connected := false
var openrgb_devices := 0
var openrgb_primary := Color("#00A8FF")
var openrgb_secondary := Color("#2EE66B")
var openrgb_timer := 0.0
var openrgb_thread: Thread

var prev_cpu_total := 0
var prev_cpu_idle := 0
var cpu_percent := 12

var sub_viewport: SubViewport
var stage_root: Control
var bg_rect: ColorRect
var bg_mat: ShaderMaterial
var reflection_rect: TextureRect
var reflection_mat: ShaderMaterial

var blade_nodes: Array = []
var center_panel: PanelContainer
var header_title: Label
var header_subtitle: Label
var menu_panel: PanelContainer
var menu_col: VBoxContainer
var menu_buttons: Array = []
var menu_labels: Array = []
var menu_icons: Array = []
var subview_panel: PanelContainer
var subview_title: Label
var sv_scroll: ScrollContainer
var subview_list: VBoxContainer

var hero_card: PanelContainer
var hero_flow_bg: ColorRect
var hero_flow_mat: ShaderMaterial
var hero_tex: TextureRect
var hero_center: VBoxContainer
var hero_logo_tex: TextureRect
var hero_title: Label
var hero_sub: Label
var specs_box: VBoxContainer
var hero_footer: PanelContainer
var hero_footer_title: Label
var hero_footer_hint: Label

var np_thumb: TextureRect
var np_fallback_lbl: Label
var np_title: Label
var np_hours: Label
var np_last: Label
var np_quote: Label

var lbl_temp: Label
var lbl_cpu: Label
var lbl_ram: Label
var lbl_disk: Label
var lbl_rgb: Label

var search_overlay: PanelContainer
var search_input: LineEdit
var auth_overlay: PanelContainer
var auth_title_lbl: Label
var auth_hint_lbl: Label
var auth_input: LineEdit
var auth_open := false
var auth_blade := ""
var auth_url := ""
var prev_win_mode := DisplayServer.WINDOW_MODE_FULLSCREEN
var toast_lbl: Label

var sfx_player: AudioStreamPlayer
var wav_slide: AudioStreamWAV
var wav_tick: AudioStreamWAV
var wav_select: AudioStreamWAV
var wav_back: AudioStreamWAV

var joy_cooldown := 0.0
var telemetry_timer := 0.0
var scan_thread: Thread
var scan_running := false
var rss_thread: Thread
var tex_cache := {}
var pending_art := {}
var active_preview_id := ""
var running_in_flatpak := false

func _ready() -> void:
	running_in_flatpak = FileAccess.file_exists("/.flatpak-info")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://art_cache"))
	_build_audio()
	_build_ui()
	stage_root.resized.connect(func(): _update_blade_visuals(false))
	call_deferred("_update_blade_visuals", false)
	_refresh_telemetry()
	_start_backend_scan("")
	_start_rss_fetch(false)
	_start_openrgb_poll()

func _exit_tree() -> void:
	for th in [scan_thread, rss_thread, openrgb_thread]:
		if th and th.is_started():
			th.wait_to_finish()

func _is_system_blade() -> bool:
	return String(BLADES[current_blade]["name"]) == "System"

func _active_menu_list() -> Array[String]:
	return SYSTEM_MENU_ITEMS if _is_system_blade() else GAME_MENU_ITEMS

func _active_icon_list() -> Array[String]:
	return SYSTEM_MENU_ICONS if _is_system_blade() else GAME_MENU_ICONS

func _build_audio() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -8.0
	add_child(sfx_player)
	wav_slide = _make_tone(320.0, 540.0, 0.11, true)
	wav_tick = _make_tone(620.0, 680.0, 0.04, false)
	wav_select = _make_tone(520.0, 880.0, 0.09, false)
	wav_back = _make_tone(440.0, 260.0, 0.09, false)

func _make_tone(f0: float, f1: float, dur: float, noise_mix: bool) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * dur)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(count)
		var env := sin(t * PI) * (1.0 - t * 0.4)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(rate)
		var s := sin(phase) * 0.45
		if noise_mix:
			s += (randf() * 2.0 - 1.0) * 0.18 * (1.0 - t)
		var sample := int(clampf(s * env, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, sample)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav

func _play_sfx(wav: AudioStreamWAV) -> void:
	sfx_player.stream = wav
	sfx_player.play()

func _build_ui() -> void:
	var svc := SubViewportContainer.new()
	svc.anchor_right = 1.0
	svc.anchor_bottom = 0.80
	svc.stretch = true
	add_child(svc)

	sub_viewport = SubViewport.new()
	sub_viewport.handle_input_locally = false
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sub_viewport)

	stage_root = Control.new()
	stage_root.set_anchors_preset(PRESET_FULL_RECT)
	sub_viewport.add_child(stage_root)

	bg_rect = ColorRect.new()
	bg_rect.set_anchors_preset(PRESET_FULL_RECT)
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = load("res://shaders/aurora_bg.gdshader")
	bg_rect.material = bg_mat
	stage_root.add_child(bg_rect)

	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.35
	top_bar.anchor_right = 0.96
	top_bar.offset_top = 14
	top_bar.offset_bottom = 44
	top_bar.alignment = BoxContainer.ALIGNMENT_END
	top_bar.add_theme_constant_override("separation", 22)
	stage_root.add_child(top_bar)

	lbl_rgb = _make_hud_pill(top_bar, "RGB", "IDLE", Color("#FF66FF"))
	lbl_temp = _make_hud_pill(top_bar, "TEMP", "--°C", Color("#FFCC33"))
	lbl_cpu = _make_hud_pill(top_bar, "CPU", "--%", Color("#80F5FF"))
	lbl_ram = _make_hud_pill(top_bar, "RAM", "-- GB", Color("#98FF98"))
	lbl_disk = _make_hud_pill(top_bar, "GAMES", "-- GB", Color("#E2E8F0"))

	center_panel = PanelContainer.new()
	center_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.02, 0.10, 0.06, 0.42), Color(0.75, 1.0, 0.88, 0.42), 20))
	stage_root.add_child(center_panel)

	var center_margin := MarginContainer.new()
	center_margin.add_theme_constant_override("margin_left", 24)
	center_margin.add_theme_constant_override("margin_right", 24)
	center_margin.add_theme_constant_override("margin_top", 16)
	center_margin.add_theme_constant_override("margin_bottom", 16)
	center_panel.add_child(center_margin)

	var center_vbox := VBoxContainer.new()
	center_vbox.add_theme_constant_override("separation", 12)
	center_margin.add_child(center_vbox)

	var hdr_box := VBoxContainer.new()
	hdr_box.add_theme_constant_override("separation", 0)
	center_vbox.add_child(hdr_box)

	header_title = Label.new()
	header_title.add_theme_font_size_override("font_size", 40)
	header_title.add_theme_color_override("font_color", Color.WHITE)
	hdr_box.add_child(header_title)

	header_subtitle = Label.new()
	header_subtitle.add_theme_font_size_override("font_size", 18)
	header_subtitle.add_theme_color_override("font_color", Color(0.88, 0.96, 0.92, 0.85))
	hdr_box.add_child(header_subtitle)

	var mid_hbox := HBoxContainer.new()
	mid_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hbox.add_theme_constant_override("separation", 18)
	center_vbox.add_child(mid_hbox)

	var left_stack := Control.new()
	left_stack.custom_minimum_size.x = 340
	left_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hbox.add_child(left_stack)

	menu_panel = PanelContainer.new()
	menu_panel.set_anchors_preset(PRESET_FULL_RECT)
	menu_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.03, 0.14, 0.09, 0.44), Color(0.7, 1.0, 0.88, 0.25), 14))
	left_stack.add_child(menu_panel)

	menu_col = VBoxContainer.new()
	menu_col.set_anchors_preset(PRESET_FULL_RECT)
	menu_col.add_theme_constant_override("separation", 0)
	menu_panel.add_child(menu_col)

	for i in GAME_MENU_ITEMS.size():
		var btn := _make_menu_row(GAME_MENU_ITEMS[i], GAME_MENU_ICONS[i], i)
		menu_col.add_child(btn)
		menu_buttons.append(btn)
		if i < GAME_MENU_ITEMS.size() - 1:
			var sep := ColorRect.new()
			sep.custom_minimum_size.y = 1
			sep.color = Color(1, 1, 1, 0.14)
			menu_col.add_child(sep)

	subview_panel = PanelContainer.new()
	subview_panel.set_anchors_preset(PRESET_FULL_RECT)
	subview_panel.visible = false
	subview_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.02, 0.08, 0.12, 0.80), Color(0.65, 0.92, 1.0, 0.48), 14))
	left_stack.add_child(subview_panel)

	var sv_margin := MarginContainer.new()
	sv_margin.add_theme_constant_override("margin_left", 10)
	sv_margin.add_theme_constant_override("margin_right", 10)
	sv_margin.add_theme_constant_override("margin_top", 10)
	sv_margin.add_theme_constant_override("margin_bottom", 10)
	subview_panel.add_child(sv_margin)

	var sv_box := VBoxContainer.new()
	sv_box.add_theme_constant_override("separation", 8)
	sv_margin.add_child(sv_box)

	subview_title = Label.new()
	subview_title.add_theme_font_size_override("font_size", 18)
	subview_title.add_theme_color_override("font_color", Color("#7FE7FF"))
	sv_box.add_child(subview_title)

	sv_scroll = ScrollContainer.new()
	sv_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sv_box.add_child(sv_scroll)

	subview_list = VBoxContainer.new()
	subview_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	subview_list.add_theme_constant_override("separation", 5)
	sv_scroll.add_child(subview_list)

	hero_card = PanelContainer.new()
	hero_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_card.add_theme_stylebox_override("panel", _glass_box(Color(0.02, 0.12, 0.24, 0.65), Color(0.70, 0.94, 1.0, 0.45), 16))
	mid_hbox.add_child(hero_card)

	var hero_margin := MarginContainer.new()
	hero_margin.add_theme_constant_override("margin_left", 4)
	hero_margin.add_theme_constant_override("margin_right", 4)
	hero_margin.add_theme_constant_override("margin_top", 4)
	hero_margin.add_theme_constant_override("margin_bottom", 4)
	hero_card.add_child(hero_margin)

	var hero_clip := Control.new()
	hero_clip.clip_contents = true
	hero_clip.set_anchors_preset(PRESET_FULL_RECT)
	hero_margin.add_child(hero_clip)

	hero_flow_bg = ColorRect.new()
	hero_flow_bg.set_anchors_preset(PRESET_FULL_RECT)
	hero_flow_mat = ShaderMaterial.new()
	hero_flow_mat.shader = load("res://shaders/aurora_bg.gdshader")
	hero_flow_bg.material = hero_flow_mat
	hero_clip.add_child(hero_flow_bg)

	hero_tex = TextureRect.new()
	hero_tex.set_anchors_preset(PRESET_FULL_RECT)
	hero_tex.offset_left = 14
	hero_tex.offset_top = 14
	hero_tex.offset_right = -14
	hero_tex.offset_bottom = -70
	hero_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_clip.add_child(hero_tex)

	hero_center = VBoxContainer.new()
	hero_center.set_anchors_preset(PRESET_CENTER)
	hero_center.offset_left = -220
	hero_center.offset_right = 220
	hero_center.offset_top = -105
	hero_center.offset_bottom = 105
	hero_center.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_center.add_theme_constant_override("separation", 12)
	hero_clip.add_child(hero_center)

	hero_logo_tex = TextureRect.new()
	hero_logo_tex.custom_minimum_size = Vector2(148, 148)
	hero_logo_tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hero_logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_center.add_child(hero_logo_tex)

	hero_title = Label.new()
	hero_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_title.add_theme_font_size_override("font_size", 40)
	hero_title.add_theme_color_override("font_color", Color.WHITE)
	hero_center.add_child(hero_title)

	hero_sub = Label.new()
	hero_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_sub.add_theme_font_size_override("font_size", 16)
	hero_sub.add_theme_color_override("font_color", Color(0.85, 0.96, 1.0, 0.88))
	hero_center.add_child(hero_sub)

	var specs_pad := MarginContainer.new()
	specs_pad.set_anchors_preset(PRESET_FULL_RECT)
	specs_pad.add_theme_constant_override("margin_left", 20)
	specs_pad.add_theme_constant_override("margin_right", 20)
	specs_pad.add_theme_constant_override("margin_top", 16)
	specs_pad.add_theme_constant_override("margin_bottom", 16)
	hero_clip.add_child(specs_pad)

	specs_box = VBoxContainer.new()
	specs_box.visible = false
	specs_box.add_theme_constant_override("separation", 8)
	specs_pad.add_child(specs_box)

	hero_footer = PanelContainer.new()
	hero_footer.anchor_top = 1.0
	hero_footer.anchor_bottom = 1.0
	hero_footer.anchor_right = 1.0
	hero_footer.offset_top = -62
	hero_footer.visible = false
	hero_footer.add_theme_stylebox_override("panel", _glass_box(Color(0.01, 0.04, 0.08, 0.84), Color(0.6, 0.9, 1.0, 0.25), 10))
	hero_clip.add_child(hero_footer)

	var hf_margin := MarginContainer.new()
	hf_margin.add_theme_constant_override("margin_left", 16)
	hf_margin.add_theme_constant_override("margin_right", 16)
	hero_footer.add_child(hf_margin)

	var hf_hbox := HBoxContainer.new()
	hf_margin.add_child(hf_hbox)

	hero_footer_title = Label.new()
	hero_footer_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_footer_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hero_footer_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hero_footer_title.add_theme_font_size_override("font_size", 21)
	hero_footer_title.add_theme_color_override("font_color", Color.WHITE)
	hf_hbox.add_child(hero_footer_title)

	hero_footer_hint = Label.new()
	hero_footer_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hero_footer_hint.add_theme_font_size_override("font_size", 15)
	hero_footer_hint.add_theme_color_override("font_color", Color("#7FE7FF"))
	hf_hbox.add_child(hero_footer_hint)

	var np_panel := PanelContainer.new()
	np_panel.custom_minimum_size.y = 98
	np_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.02, 0.07, 0.04, 0.72), Color(0.75, 1.0, 0.85, 0.34), 12))
	center_vbox.add_child(np_panel)

	var np_margin := MarginContainer.new()
	np_margin.add_theme_constant_override("margin_left", 12)
	np_margin.add_theme_constant_override("margin_right", 16)
	np_margin.add_theme_constant_override("margin_top", 8)
	np_margin.add_theme_constant_override("margin_bottom", 8)
	np_panel.add_child(np_margin)

	var np_hbox := HBoxContainer.new()
	np_hbox.add_theme_constant_override("separation", 16)
	np_margin.add_child(np_hbox)

	var thumb_box := PanelContainer.new()
	thumb_box.custom_minimum_size = Vector2(168, 80)
	thumb_box.add_theme_stylebox_override("panel", _glass_box(Color(0.10, 0.08, 0.04, 0.9), Color(1.0, 0.82, 0.42, 0.5), 10))
	np_hbox.add_child(thumb_box)

	np_thumb = TextureRect.new()
	np_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	np_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_box.add_child(np_thumb)

	np_fallback_lbl = Label.new()
	np_fallback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	np_fallback_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	np_fallback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	np_fallback_lbl.add_theme_font_size_override("font_size", 15)
	np_fallback_lbl.add_theme_color_override("font_color", Color("#F6D365"))
	thumb_box.add_child(np_fallback_lbl)

	var np_meta := VBoxContainer.new()
	np_meta.custom_minimum_size.x = 240
	np_meta.alignment = BoxContainer.ALIGNMENT_CENTER
	np_hbox.add_child(np_meta)

	np_title = Label.new()
	np_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	np_title.add_theme_font_size_override("font_size", 20)
	np_title.add_theme_color_override("font_color", Color.WHITE)
	np_meta.add_child(np_title)

	np_hours = Label.new()
	np_hours.add_theme_font_size_override("font_size", 15)
	np_hours.add_theme_color_override("font_color", Color(0.86, 0.92, 0.88, 0.88))
	np_meta.add_child(np_hours)

	np_last = Label.new()
	np_last.add_theme_font_size_override("font_size", 15)
	np_last.add_theme_color_override("font_color", Color(0.86, 0.92, 0.88, 0.88))
	np_meta.add_child(np_last)

	var vsep := ColorRect.new()
	vsep.custom_minimum_size.x = 1
	vsep.color = Color(1, 1, 1, 0.2)
	np_hbox.add_child(vsep)

	np_quote = Label.new()
	np_quote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	np_quote.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	np_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	np_quote.add_theme_font_size_override("font_size", 16)
	np_quote.add_theme_color_override("font_color", Color(0.92, 0.96, 0.94, 0.9))
	np_hbox.add_child(np_quote)

	for i in BLADES.size():
		var b := _create_blade_tab(i, BLADES[i])
		stage_root.add_child(b)
		blade_nodes.append(b)

	var prompt_bar := PanelContainer.new()
	prompt_bar.anchor_left = 0.22
	prompt_bar.anchor_right = 0.78
	prompt_bar.anchor_top = 1.0
	prompt_bar.anchor_bottom = 1.0
	prompt_bar.offset_top = -50
	prompt_bar.offset_bottom = -6
	prompt_bar.add_theme_stylebox_override("panel", _glass_box(Color(0.01, 0.04, 0.03, 0.68), Color(0.75, 1.0, 0.9, 0.35), 22))
	stage_root.add_child(prompt_bar)

	var p_hbox := HBoxContainer.new()
	p_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	p_hbox.add_theme_constant_override("separation", 38)
	prompt_bar.add_child(p_hbox)

	_make_prompt_badge(p_hbox, "A", "Select", Color("#2FD64A"))
	_make_prompt_badge(p_hbox, "B", "Back", Color("#FF3B30"))
	_make_prompt_badge(p_hbox, "X", "Options", Color("#0088FF"))
	_make_prompt_badge(p_hbox, "Y", "Search", Color("#FFD60A"))

	search_overlay = PanelContainer.new()
	search_overlay.anchor_left = 0.30
	search_overlay.anchor_right = 0.70
	search_overlay.anchor_top = 0.34
	search_overlay.anchor_bottom = 0.48
	search_overlay.visible = false
	search_overlay.add_theme_stylebox_override("panel", _glass_box(Color(0.03, 0.08, 0.14, 0.94), Color("#FFD60A"), 18))
	stage_root.add_child(search_overlay)

	var s_margin := MarginContainer.new()
	s_margin.add_theme_constant_override("margin_left", 24)
	s_margin.add_theme_constant_override("margin_right", 24)
	s_margin.add_theme_constant_override("margin_top", 18)
	s_margin.add_theme_constant_override("margin_bottom", 18)
	search_overlay.add_child(s_margin)

	var s_vbox := VBoxContainer.new()
	s_vbox.add_theme_constant_override("separation", 10)
	s_margin.add_child(s_vbox)

	var s_lbl := Label.new()
	s_lbl.text = "Search All Blades (Press Enter to filter, Esc/B to close)"
	s_lbl.add_theme_font_size_override("font_size", 18)
	s_vbox.add_child(s_lbl)

	search_input = LineEdit.new()
	search_input.placeholder_text = "Type a game title..."
	search_input.add_theme_font_size_override("font_size", 22)
	search_input.text_submitted.connect(_on_search_submitted)
	s_vbox.add_child(search_input)

	auth_overlay = PanelContainer.new()
	auth_overlay.anchor_left = 0.22
	auth_overlay.anchor_right = 0.78
	auth_overlay.anchor_top = 0.26
	auth_overlay.anchor_bottom = 0.58
	auth_overlay.visible = false
	auth_overlay.add_theme_stylebox_override("panel", _glass_box(Color(0.03, 0.08, 0.14, 0.96), Color("#7FE7FF"), 18))
	stage_root.add_child(auth_overlay)

	var a_margin := MarginContainer.new()
	a_margin.add_theme_constant_override("margin_left", 24)
	a_margin.add_theme_constant_override("margin_right", 24)
	a_margin.add_theme_constant_override("margin_top", 18)
	a_margin.add_theme_constant_override("margin_bottom", 18)
	auth_overlay.add_child(a_margin)

	var a_vbox := VBoxContainer.new()
	a_vbox.add_theme_constant_override("separation", 12)
	a_margin.add_child(a_vbox)

	auth_title_lbl = Label.new()
	auth_title_lbl.add_theme_font_size_override("font_size", 24)
	auth_title_lbl.add_theme_color_override("font_color", Color("#7FE7FF"))
	a_vbox.add_child(auth_title_lbl)

	auth_hint_lbl = Label.new()
	auth_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	auth_hint_lbl.add_theme_font_size_override("font_size", 16)
	a_vbox.add_child(auth_hint_lbl)

	auth_input = LineEdit.new()
	auth_input.placeholder_text = "Paste here, or click 'Paste from Clipboard & Connect'..."
	auth_input.add_theme_font_size_override("font_size", 18)
	auth_input.text_submitted.connect(_on_auth_submitted)
	a_vbox.add_child(auth_input)

	var a_btns := HBoxContainer.new()
	a_btns.add_theme_constant_override("separation", 12)
	a_vbox.add_child(a_btns)

	var btn_paste := Button.new()
	btn_paste.text = "Paste from Clipboard & Connect"
	btn_paste.add_theme_font_size_override("font_size", 16)
	btn_paste.pressed.connect(func():
		var clip := DisplayServer.clipboard_get().strip_edges()
		if clip != "":
			auth_input.text = clip
		_on_auth_submitted(auth_input.text)
	)
	a_btns.add_child(btn_paste)

	var btn_open := Button.new()
	btn_open.text = "Open Browser"
	btn_open.add_theme_font_size_override("font_size", 16)
	btn_open.pressed.connect(func():
		if auth_url != "":
			_open_external_url(auth_url)
			_show_toast("Opening browser...")
	)
	a_btns.add_child(btn_open)

	var btn_copy := Button.new()
	btn_copy.text = "Copy Login Link"
	btn_copy.add_theme_font_size_override("font_size", 16)
	btn_copy.pressed.connect(func():
		if auth_url != "":
			DisplayServer.clipboard_set(auth_url)
			_show_toast("Login URL copied — paste into browser")
	)
	a_btns.add_child(btn_copy)

	var btn_cancel := Button.new()
	btn_cancel.text = "Cancel (Esc / B)"
	btn_cancel.add_theme_font_size_override("font_size", 16)
	btn_cancel.pressed.connect(func():
		auth_open = false
		auth_overlay.visible = false
	)
	a_btns.add_child(btn_cancel)

	toast_lbl = Label.new()
	toast_lbl.anchor_left = 0.5
	toast_lbl.anchor_right = 0.5
	toast_lbl.offset_left = -360
	toast_lbl.offset_right = 360
	toast_lbl.offset_top = 52
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.add_theme_font_size_override("font_size", 17)
	toast_lbl.add_theme_color_override("font_color", Color("#98FF98"))
	toast_lbl.visible = false
	stage_root.add_child(toast_lbl)

	reflection_rect = TextureRect.new()
	reflection_rect.anchor_top = 0.80
	reflection_rect.anchor_bottom = 1.0
	reflection_rect.anchor_right = 1.0
	reflection_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reflection_rect.stretch_mode = TextureRect.STRETCH_SCALE
	reflection_rect.texture = sub_viewport.get_texture()
	reflection_mat = ShaderMaterial.new()
	reflection_mat.shader = load("res://shaders/floor_reflection.gdshader")
	reflection_rect.material = reflection_mat
	add_child(reflection_rect)

func _create_blade_tab(idx: int, data: Dictionary) -> Control:
	var tab := Control.new()
	tab.size = Vector2(148, 760)
	tab.position = Vector2(0, 14)
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var shader_bg := ColorRect.new()
	shader_bg.set_anchors_preset(PRESET_FULL_RECT)
	shader_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/blade_tab.gdshader")
	mat.set_shader_parameter("blade_color", data["color"])
	shader_bg.material = mat
	tab.add_child(shader_bg)

	var ctext := CurvedBladeText.new(data["name"])
	ctext.set_anchors_preset(PRESET_FULL_RECT)
	ctext.glow_color = data["accent"]
	tab.add_child(ctext)

	var badge := TextureRect.new()
	badge.position = Vector2(68, 86)
	badge.size = Vector2(46, 46)
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.texture = _get_blade_logo(data["name"], 1.5)
	badge.mouse_filter = Control.MOUSE_FILTER_STOP
	badge.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if idx != current_blade:
				current_blade = idx
				subview_index = 0
				in_subview = false
				subview_panel.visible = false
				menu_panel.visible = true
				_play_sfx(wav_slide)
				_update_blade_visuals(true)
	)
	tab.add_child(badge)

	tab.set_meta("mat", mat)
	tab.set_meta("ctext", ctext)
	tab.set_meta("badge", badge)
	return tab

func _make_menu_row(title: String, icon_kind: String, idx: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _flat_row_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 10))
	p.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			current_menu = idx
			in_subview = false
			_press_select()
	)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 14)
	p.add_child(m)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	m.add_child(hb)

	var ic := MenuIcon.new(icon_kind)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(ic)
	menu_icons.append(ic)

	var l := Label.new()
	l.text = title
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color.WHITE)
	hb.add_child(l)
	menu_labels.append(l)
	return p

func _flat_row_style(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2 if border.a > 0.01 else 0)
	sb.set_corner_radius_all(radius)
	return sb

func _make_hud_pill(parent: Node, tag: String, initial: String, accent: Color) -> Label:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	parent.add_child(hb)

	var dot := ColorRect.new()
	dot.custom_minimum_size = Vector2(10, 10)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.color = accent
	hb.add_child(dot)

	var tag_lbl := Label.new()
	tag_lbl.text = tag
	tag_lbl.add_theme_font_size_override("font_size", 14)
	tag_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 0.82, 0.8))
	hb.add_child(tag_lbl)

	var val_lbl := Label.new()
	val_lbl.text = initial
	val_lbl.add_theme_font_size_override("font_size", 18)
	val_lbl.add_theme_color_override("font_color", Color.WHITE)
	hb.add_child(val_lbl)
	return val_lbl

func _make_prompt_badge(parent: Node, key_txt: String, label_txt: String, col: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	parent.add_child(hb)

	var pill := PanelContainer.new()
	pill.custom_minimum_size = Vector2(28, 28)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = Color(1, 1, 1, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.shadow_color = col * Color(1, 1, 1, 0.55)
	sb.shadow_size = 6
	pill.add_theme_stylebox_override("panel", sb)
	hb.add_child(pill)

	var k := Label.new()
	k.text = key_txt
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	k.add_theme_font_size_override("font_size", 15)
	k.add_theme_color_override("font_color", Color.BLACK if col == Color("#FFD60A") else Color.WHITE)
	pill.add_child(k)

	var l := Label.new()
	l.text = label_txt
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", Color.WHITE)
	hb.add_child(l)

func _glass_box(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 10
	return sb

func _effective_theme() -> Dictionary:
	var bdata: Dictionary = BLADES[current_blade]
	if openrgb_mode == "follow" and openrgb_connected:
		return {
			"bg_base": openrgb_primary.darkened(0.84),
			"accent": openrgb_primary,
			"secondary": openrgb_secondary,
			"blade": openrgb_primary,
		}
	return {
		"bg_base": bdata["bg_base"],
		"accent": bdata["accent"],
		"secondary": bdata["secondary"],
		"blade": bdata["color"],
	}

func _update_blade_visuals(animate: bool = true) -> void:
	var w: float = stage_root.size.x if stage_root.size.x > 100.0 else 1920.0
	var h: float = stage_root.size.y if stage_root.size.y > 100.0 else 864.0
	var tab_step: float = clampf(w * 0.030, 44.0, 62.0)
	var blade_box_w: float = tab_step * 2.55

	var left_count := current_blade
	var right_count := BLADES.size() - 1 - current_blade

	var left_edge := left_count * tab_step + blade_box_w * 0.62
	var right_edge := w - right_count * tab_step - blade_box_w * 0.62
	var center_target := Rect2(left_edge, 54.0, maxf(540.0, right_edge - left_edge), maxf(400.0, h - 116.0))

	var bdata: Dictionary = BLADES[current_blade]
	var theme := _effective_theme()
	header_title.text = bdata["name"]
	header_subtitle.text = bdata["subtitle"]

	var items: Array[String] = _active_menu_list()
	var icons: Array[String] = _active_icon_list()
	for i in menu_labels.size():
		(menu_labels[i] as Label).text = items[i]
		var ic: MenuIcon = menu_icons[i]
		ic.kind = icons[i]
		ic.queue_redraw()

	if animate:
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(center_panel, "position", center_target.position, 0.24)
		tw.tween_property(center_panel, "size", center_target.size, 0.24)
		tw.tween_method(func(c: Color): bg_mat.set_shader_parameter("base_color", c), bg_mat.get_shader_parameter("base_color"), theme["bg_base"], 0.3)
		tw.tween_method(func(c: Color): bg_mat.set_shader_parameter("accent_color", c), bg_mat.get_shader_parameter("accent_color"), theme["accent"], 0.3)
		tw.tween_method(func(c: Color): bg_mat.set_shader_parameter("secondary_color", c), bg_mat.get_shader_parameter("secondary_color"), theme["secondary"], 0.3)
		tw.tween_method(func(c: Color): reflection_mat.set_shader_parameter("floor_tint", c), reflection_mat.get_shader_parameter("floor_tint"), theme["accent"], 0.3)
	else:
		center_panel.position = center_target.position
		center_panel.size = center_target.size
		bg_mat.set_shader_parameter("base_color", theme["bg_base"])
		bg_mat.set_shader_parameter("accent_color", theme["accent"])
		bg_mat.set_shader_parameter("secondary_color", theme["secondary"])
		reflection_mat.set_shader_parameter("floor_tint", theme["accent"])

	hero_flow_mat.set_shader_parameter("base_color", theme["bg_base"])
	hero_flow_mat.set_shader_parameter("accent_color", theme["accent"])
	hero_flow_mat.set_shader_parameter("secondary_color", theme["secondary"])

	var blade_h := maxf(440.0, h - 46.0)
	var badge_y := 96.0
	var y_norm := ((badge_y + 19.0) / blade_h) * 2.0 - 1.0

	for i in BLADES.size():
		var node: Control = blade_nodes[i]
		node.size = Vector2(blade_box_w, blade_h)
		var badge: Control = node.get_meta("badge")
		var mat: ShaderMaterial = node.get_meta("mat")
		var ctext: CurvedBladeText = node.get_meta("ctext")

		var target_x: float
		var curve_dir: float
		if i <= current_blade:
			target_x = -blade_box_w * 0.16 + i * tab_step
			curve_dir = -1.0
		else:
			var offset_from_right := BLADES.size() - 1 - i
			target_x = w + blade_box_w * 0.16 - blade_box_w - offset_from_right * tab_step
			curve_dir = 1.0

		var b_sz := 52.0 if i == current_blade else 42.0
		badge.size = Vector2(b_sz, b_sz)
		var curve_off := ((1.0 - y_norm * y_norm) - 0.38) * (-curve_dir) * 0.44
		badge.position = Vector2((0.5 + curve_off) * blade_box_w - b_sz * 0.5, badge_y - (b_sz - 42.0) * 0.5)

		var b_col: Color = BLADES[i]["color"]
		var g_col: Color = BLADES[i]["accent"]
		if openrgb_mode == "follow" and openrgb_connected:
			b_col = openrgb_primary if i == current_blade else openrgb_primary.lerp(openrgb_secondary, float(i) / float(BLADES.size())).darkened(0.22)
			g_col = openrgb_secondary if i != current_blade else openrgb_primary.lightened(0.25)

		mat.set_shader_parameter("blade_color", b_col)
		mat.set_shader_parameter("curve_dir", curve_dir)
		mat.set_shader_parameter("active_glow", 1.0 if i == current_blade else 0.0)

		ctext.glow_color = g_col
		ctext.curve_dir = curve_dir
		ctext.active_glow = 1.0 if i == current_blade else 0.0
		ctext.queue_redraw()

		if animate:
			var bt := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			bt.tween_property(node, "position:x", target_x, 0.24)
		else:
			node.position.x = target_x

	if openrgb_mode == "push" and openrgb_connected:
		_push_color_to_openrgb(bdata["color"])

	_update_menu_highlight()
	_update_now_played_strip()
	if in_subview:
		_rebuild_subview_rows()
	else:
		_set_hero_blade_overview()

func _update_menu_highlight() -> void:
	for i in menu_buttons.size():
		var p: PanelContainer = menu_buttons[i]
		if i == current_menu and not in_subview:
			var sb := _glass_box(Color(0.05, 0.58, 0.92, 0.85), Color("#8CEEFF"), 12)
			sb.shadow_color = Color(0.0, 0.72, 1.0, 0.55)
			sb.shadow_size = 12
			p.add_theme_stylebox_override("panel", sb)
		else:
			p.add_theme_stylebox_override("panel", _flat_row_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 10))

func _set_hero_blade_overview() -> void:
	if _is_system_blade():
		_show_system_specs_card()
		return

	specs_box.visible = false
	var bdata: Dictionary = BLADES[current_blade]
	active_preview_id = ""
	hero_tex.texture = null
	hero_flow_bg.visible = true
	hero_center.visible = true
	hero_footer.visible = false
	hero_logo_tex.texture = _get_blade_logo(String(bdata["name"]), 3.0)
	hero_title.text = String(bdata["name"]).to_upper()
	hero_sub.text = "%d Items Ready • ScopeBuddy %s" % [_get_games_for_blade(bdata["name"]).size(), "ON" if use_scopebuddy else "OFF"]

func _show_system_specs_card() -> void:
	active_preview_id = ""
	hero_tex.texture = null
	hero_flow_bg.visible = true
	hero_center.visible = false
	hero_footer.visible = false
	specs_box.visible = true

	for c in specs_box.get_children():
		specs_box.remove_child(c)
		c.queue_free()

	var title := Label.new()
	title.text = "SYSTEM SPECIFICATIONS & OPENRGB"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#00E676"))
	specs_box.add_child(title)

	var gpu_text := String(system_specs.get("gpu", ""))
	if gpu_text == "":
		gpu_text = "%s (%s)" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor()]

	var scr_size := DisplayServer.screen_get_size()
	var hz := int(round(DisplayServer.screen_get_refresh_rate()))
	var disp_str := "%dx%d @ %dHz" % [scr_size.x, scr_size.y, hz if hz > 0 else 60]
	var rgb_str := ("Connected (%d devices) • Mode: %s" % [openrgb_devices, openrgb_mode.to_upper()]) if openrgb_connected else ("SDK Server Not Running (Mode: %s)" % openrgb_mode.to_upper())

	var rows := [
		["OS", "%s (Kernel %s)" % [String(system_specs.get("os", "Bazzite")), String(system_specs.get("kernel", ""))]],
		["Host / Session", "%s • %s" % [String(system_specs.get("hostname", "")), String(system_specs.get("session", ""))]],
		["Processor (CPU)", String(system_specs.get("cpu", ""))],
		["Graphics (GPU)", gpu_text],
		["Memory (RAM)", String(system_specs.get("ram", ""))],
		["Display", disp_str],
		["OpenRGB SDK", rgb_str],
		["RetroArch", String(system_specs.get("retroarch", ""))],
	]
	for d in system_specs.get("storage", []):
		rows.append(["Storage", String(d)])

	for r in rows:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		var k := Label.new()
		k.custom_minimum_size.x = 165
		k.text = r[0]
		k.add_theme_font_size_override("font_size", 15)
		k.add_theme_color_override("font_color", Color(0.65, 0.9, 0.95, 0.85))
		hb.add_child(k)

		var v := Label.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.text = r[1]
		v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_theme_font_size_override("font_size", 15)
		v.add_theme_color_override("font_color", Color.WHITE)
		hb.add_child(v)
		specs_box.add_child(hb)

func _set_hero_game_preview(g: Dictionary) -> void:
	specs_box.visible = false
	active_preview_id = String(g.get("id", ""))
	hero_footer.visible = true
	hero_footer_title.text = String(g.get("title", ""))
	if g.has("url"):
		hero_footer_hint.text = "FREE • Press A to Claim in Browser"
	else:
		var hrs: int = int(g.get("playtime_mins", 0)) / 60
		hero_footer_hint.text = ("%d hrs • " % hrs if hrs > 0 else "") + "A Launch • X Favorite"

	var tex := _resolve_game_texture(g)
	if tex:
		hero_tex.texture = tex
		hero_tex.modulate = Color(1, 1, 1, 1.0)
		hero_center.visible = false
	else:
		hero_tex.texture = null
		hero_center.visible = true
		hero_logo_tex.texture = _get_blade_logo(String(BLADES[current_blade]["name"]), 3.0)
		hero_title.text = String(g.get("title", ""))
		hero_sub.text = String(g.get("source", g.get("blade", ""))) + (" • Fetching Art..." if (g.has("appid") or g.has("art_url")) else "")

func _resolve_game_texture(g: Dictionary) -> Texture2D:
	var gid := String(g.get("id", ""))
	if tex_cache.has(gid):
		return tex_cache[gid]

	var paths: Array[String] = []
	var art_path := String(g.get("art", ""))
	if art_path != "":
		paths.append(art_path)

	var appid := String(g.get("appid", ""))
	if appid != "":
		paths.append(ProjectSettings.globalize_path("user://art_cache/%s.jpg" % appid))
	var art_url := String(g.get("art_url", ""))
	if art_url != "":
		paths.append(ProjectSettings.globalize_path("user://art_cache/%s.img" % gid.md5_text()))

	for p in paths:
		if FileAccess.file_exists(p):
			var img := Image.load_from_file(p)
			if img:
				var tex := ImageTexture.create_from_image(img)
				tex_cache[gid] = tex
				return tex

	if appid != "" and not pending_art.has(appid):
		pending_art[appid] = true
		_fetch_remote_art("https://shared.fastly.steamstatic.com/steam/apps/%s/header.jpg" % appid, ProjectSettings.globalize_path("user://art_cache/%s.jpg" % appid), gid)
	elif art_url != "" and not pending_art.has(gid):
		pending_art[gid] = true
		_fetch_remote_art(art_url, ProjectSettings.globalize_path("user://art_cache/%s.img" % gid.md5_text()), gid)
	return null

func _fetch_remote_art(url: String, save_p: String, gid: String) -> void:
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
		if res == HTTPRequest.RESULT_SUCCESS and code == 200 and body.size() > 0:
			var img := Image.new()
			if img.load_jpg_from_buffer(body) == OK or img.load_png_from_buffer(body) == OK or img.load_webp_from_buffer(body) == OK:
				img.save_png(save_p)
				var tex := ImageTexture.create_from_image(img)
				tex_cache[gid] = tex
				if active_preview_id == gid and not _is_system_blade():
					hero_tex.texture = tex
					hero_tex.modulate = Color(1, 1, 1, 1.0)
					hero_center.visible = false
				_update_now_played_strip()
		http.queue_free()
	)
	http.request(url)

func _update_now_played_strip() -> void:
	if _is_system_blade():
		np_thumb.texture = null
		np_fallback_lbl.visible = true
		np_fallback_lbl.text = "BAZZITE"
		np_title.text = String(system_specs.get("os", "Bazzite Linux"))
		np_hours.text = "OpenRGB: " + (openrgb_mode.to_upper() if openrgb_connected else "Server Offline")
		np_last.text = "%d Free Games in RSS • %d Installed" % [free_games_feed.size(), games_db.size()]
		np_quote.text = "All stores default installs to /var/mnt/games. Open 'OpenRGB & Lighting' or 'Free Games RSS (All)'."
		return

	var bname: String = String(BLADES[current_blade]["name"])
	var list := _get_games_for_blade(bname)
	if list.is_empty():
		np_thumb.texture = null
		np_fallback_lbl.visible = true
		np_fallback_lbl.text = String(BLADES[current_blade]["short"])
		np_title.text = "%s Library" % bname
		np_hours.text = "0 titles detected"
		np_last.text = "Default path: /var/mnt/games"
		np_quote.text = "Open Library to sign in, or open Free Games & Downloads for current freebies."
		return

	list.sort_custom(func(a, b): return a.get("last_played", 0) > b.get("last_played", 0))
	_display_strip_game(list[0])

func _display_strip_game(g: Dictionary) -> void:
	np_title.text = String(g.get("title", ""))
	if g.has("url"):
		np_hours.text = "FREE GIVEAWAY"
		np_last.text = String(g.get("source", "Store Feed"))
	else:
		var hrs: int = int(g.get("playtime_mins", 0)) / 60
		np_hours.text = "%d hours played" % hrs
		var lp := int(g.get("last_played", 0))
		if lp > 0:
			var now := int(Time.get_unix_time_from_system())
			var diff := now - lp
			if diff < 86400:
				np_last.text = "Last played: Today"
			elif diff < 172800:
				np_last.text = "Last played: Yesterday"
			else:
				var dt := Time.get_datetime_dict_from_unix_time(lp)
				np_last.text = "Last played: %04d-%02d-%02d" % [dt["year"], dt["month"], dt["day"]]
		else:
			np_last.text = "Ready to launch"
	np_quote.text = String(g.get("quote", ""))
	np_fallback_lbl.text = String(g.get("title", ""))

	var tex := _resolve_game_texture(g)
	if tex:
		np_thumb.texture = tex
		np_fallback_lbl.visible = false
	else:
		np_thumb.texture = null
		np_fallback_lbl.visible = true

func _get_games_for_blade(blade_name: String) -> Array:
	var out: Array = []
	for g in games_db:
		if g["blade"] == blade_name:
			if search_query == "" or String(g["title"]).to_lower().contains(search_query.to_lower()):
				out.append(g)
	return out

func _get_free_games_for_blade(blade_name: String) -> Array:
	var out: Array = []
	var others: Array = []
	for f in free_games_feed:
		if String(f.get("blade", "")) == blade_name:
			out.append(f)
		else:
			others.append(f)
	return out + others

func _rebuild_subview_rows() -> void:
	for c in subview_list.get_children():
		subview_list.remove_child(c)
		c.queue_free()

	var items: Array[String] = _active_menu_list()
	var mode: String = items[current_menu]
	var bname: String = String(BLADES[current_blade]["name"])
	subview_title.text = "‹ %s (%s)" % [mode, bname]

	var rows: Array = []
	if _is_system_blade():
		if mode == "System Specs":
			var gpu_text := String(system_specs.get("gpu", ""))
			if gpu_text == "":
				gpu_text = RenderingServer.get_video_adapter_name()
			rows = [
				{"title": "OS: " + String(system_specs.get("os", ""))},
				{"title": "Kernel: " + String(system_specs.get("kernel", ""))},
				{"title": "CPU: " + String(system_specs.get("cpu", ""))},
				{"title": "GPU: " + gpu_text},
				{"title": "RAM: " + String(system_specs.get("ram", ""))},
			]
		elif mode == "OpenRGB & Lighting":
			rows = [
				{"id": "cfg_rgb_mode", "title": "OpenRGB Mode: %s" % openrgb_mode.to_upper()},
				{"id": "cfg_rgb_start", "title": "Start OpenRGB SDK Server (127.0.0.1:6742)"},
				{"id": "cfg_rgb_poll", "title": "Sync OpenRGB Colors Now (%s)" % ("Connected" if openrgb_connected else "Offline")},
				{"id": "cfg_scb", "title": "ScopeBuddy (scb) Wrapper: %s" % ("ON" if use_scopebuddy else "OFF")},
				{"id": "cfg_full", "title": "Toggle Fullscreen / Windowed"},
			]
		elif mode == "Free Games RSS (All)":
			rows.append({"id": "cfg_rss_refresh", "title": "↻ Refresh Free Games RSS Feed (%d Found)" % free_games_feed.size()})
			for f in free_games_feed:
				rows.append(f)
		elif mode == "Storage & Drives":
			for d in system_specs.get("storage", []):
				rows.append({"title": String(d)})
		elif mode == "Library Scanner":
			rows = [
				{"id": "cfg_rescan_all", "title": "Rescan All Blades (/var/mnt/games & Steam)"},
				{"title": "Total Indexed Titles: %d" % games_db.size()},
			]
	else:
		if mode == "Library":
			rows = _get_games_for_blade(bname)
			rows.sort_custom(func(a, b): return String(a.get("title", "")).naturalnocasecmp_to(String(b.get("title", ""))) < 0)
			if bname in ["Epic Games", "GOG", "Ubisoft", "EA"]:
				var logged_in := bool(store_status.get(bname, false))
				if not logged_in:
					rows.push_front({"id": "cfg_store_login", "title": "🔑 Sign In to %s (Check Account & Add Library)" % bname, "store": bname})
				else:
					rows.push_front({"id": "cfg_store_sync", "title": "✓ %s Connected • Refresh Owned Library" % bname, "store": bname})
		elif mode == "Favorites":
			for g in games_db:
				if g["blade"] == bname and favorites_set.has(g["id"]):
					rows.append(g)
		elif mode == "Recently Played":
			rows = _get_games_for_blade(bname)
			rows.sort_custom(func(a, b): return a.get("last_played", 0) > b.get("last_played", 0))
		elif mode == "Free Games & Downloads":
			rows.append({"id": "cfg_rss_refresh", "title": "↻ Refresh Free Games RSS (%s & All Stores)" % bname})
			for f in _get_free_games_for_blade(bname):
				rows.append(f)
		elif mode == "Settings":
			rows = [
				{"id": "cfg_rescan_blade", "title": "Scan %s Library (/var/mnt/games)" % bname, "scan_target": bname},
				{"id": "cfg_scb", "title": "ScopeBuddy (scb) Wrapper: %s" % ("ON" if use_scopebuddy else "OFF")},
				{"id": "cfg_rescan_all", "title": "Rescan All Platforms"}
			]

	if rows.is_empty():
		rows = [{"id": "cfg_rescan_blade", "title": "No %s games found — Press A to Scan" % bname, "scan_target": bname}]

	subview_index = clampi(subview_index, 0, rows.size() - 1)
	for i in rows.size():
		var item: Dictionary = rows[i]
		var row := PanelContainer.new()
		row.custom_minimum_size.y = 44
		row.set_meta("item", item)
		row.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				subview_index = i
				_refresh_subview_selection()
				if ev.double_click:
					_activate_subview_item()
		)

		var m := MarginContainer.new()
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_constant_override("margin_left", 12)
		m.add_theme_constant_override("margin_right", 12)
		row.add_child(m)

		var hb := HBoxContainer.new()
		m.add_child(hb)

		var title_l := Label.new()
		title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_l.add_theme_font_size_override("font_size", 18)
		hb.add_child(title_l)
		row.set_meta("title_lbl", title_l)

		if item.has("url"):
			var tag_l := Label.new()
			tag_l.text = String(item.get("blade", "FREE"))
			tag_l.add_theme_font_size_override("font_size", 14)
			tag_l.add_theme_color_override("font_color", Color("#98FF98"))
			hb.add_child(tag_l)
		elif item.has("playtime_mins") and int(item["playtime_mins"]) > 0:
			var pt_l := Label.new()
			pt_l.text = "%dh" % (int(item["playtime_mins"]) / 60)
			pt_l.add_theme_font_size_override("font_size", 15)
			pt_l.add_theme_color_override("font_color", Color(0.8, 0.95, 1.0, 0.8))
			hb.add_child(pt_l)

		subview_list.add_child(row)

	sv_scroll.scroll_vertical = 0
	_refresh_subview_selection()

func _refresh_subview_selection() -> void:
	var count := subview_list.get_child_count()
	if count == 0:
		return
	subview_index = clampi(subview_index, 0, count - 1)
	for i in count:
		var row: PanelContainer = subview_list.get_child(i)
		var item: Dictionary = row.get_meta("item")
		var title_l: Label = row.get_meta("title_lbl")
		var fav_star := "★ " if favorites_set.has(item.get("id", "")) else ""
		var inst_tag := "  [Owned • Install]" if (item.has("installed") and not bool(item["installed"])) else ""
		title_l.text = fav_star + String(item.get("title", "")) + inst_tag

		var is_sel := (i == subview_index)
		row.add_theme_stylebox_override("panel", _glass_box(
			Color(0.06, 0.56, 0.90, 0.86) if is_sel else Color(1, 1, 1, 0.06),
			Color("#8CEEFF") if is_sel else Color(1, 1, 1, 0.14),
			10
		))
		if is_sel:
			if item.has("url"):
				_display_strip_game(item)
				_set_hero_game_preview(item)
			elif _is_system_blade():
				_show_system_specs_card()
			elif item.has("blade"):
				_display_strip_game(item)
				_set_hero_game_preview(item)
			else:
				_set_hero_blade_overview()

	call_deferred("_ensure_selected_visible")

func _ensure_selected_visible() -> void:
	if subview_index >= 0 and subview_index < subview_list.get_child_count():
		var row: Control = subview_list.get_child(subview_index)
		sv_scroll.ensure_control_visible(row)

func _spawn_host_process(bin: String, args: PackedStringArray) -> void:
	if running_in_flatpak and FileAccess.file_exists("/usr/bin/flatpak-spawn"):
		var fargs := PackedStringArray(["--host", bin])
		fargs.append_array(args)
		OS.create_process("flatpak-spawn", fargs)
	else:
		OS.create_process(bin, args)

func _open_external_url(url: String) -> void:
	var script := "if flatpak info com.google.Chrome >/dev/null 2>&1; then exec flatpak run com.google.Chrome \"$1\"; elif flatpak info org.mozilla.firefox >/dev/null 2>&1; then exec flatpak run org.mozilla.firefox \"$1\"; elif command -v google-chrome >/dev/null 2>&1; then exec google-chrome \"$1\"; elif command -v firefox >/dev/null 2>&1; then exec firefox \"$1\"; else exec xdg-open \"$1\"; fi"
	if running_in_flatpak:
		var chk := OS.execute("flatpak-spawn", ["--host", "true"], [])
		if chk == 0:
			OS.create_process("flatpak-spawn", PackedStringArray(["--host", "sh", "-c", script, "_", url]))
			return
		_show_toast("Flatpak blocked host spawn — click Copy Login Link")
	else:
		OS.create_process("sh", PackedStringArray(["-c", script, "_", url]))

func _activate_subview_item() -> void:
	if subview_index >= subview_list.get_child_count():
		return
	var item: Dictionary = subview_list.get_child(subview_index).get_meta("item")
	var id: String = item.get("id", "")
	if id == "cfg_rgb_mode":
		if openrgb_mode == "follow":
			openrgb_mode = "push"
		elif openrgb_mode == "push":
			openrgb_mode = "off"
		else:
			openrgb_mode = "follow"
		_show_toast("OpenRGB Mode: " + openrgb_mode.to_upper())
		_update_blade_visuals(true)
		return
	elif id == "cfg_rgb_start":
		var srv_cmd := "if flatpak info org.openrgb.OpenRGB >/dev/null 2>&1; then exec flatpak run org.openrgb.OpenRGB --server; else exec openrgb --server; fi"
		if running_in_flatpak:
			OS.create_process("flatpak-spawn", PackedStringArray(["--host", "sh", "-c", srv_cmd]))
		else:
			OS.create_process("sh", PackedStringArray(["-c", srv_cmd]))
		_show_toast("Starting OpenRGB SDK Server...")
		return
	elif id == "cfg_rgb_poll":
		_start_openrgb_poll()
		_show_toast("Polling OpenRGB SDK...")
		return
	elif id == "cfg_rss_refresh":
		_show_toast("Refreshing Free Games RSS feed...")
		_start_rss_fetch(true)
		return
	elif item.has("url"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		_open_external_url(String(item["url"]))
		_show_toast("Opening giveaway: " + String(item["title"]))
		return
	elif id == "cfg_scb":
		use_scopebuddy = not use_scopebuddy
		item["title"] = "ScopeBuddy (scb) Wrapper: %s" % ("ON" if use_scopebuddy else "OFF")
		_refresh_subview_selection()
		_update_blade_visuals(false)
		return
	elif id == "cfg_full":
		var mode := DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	elif id == "cfg_rescan_blade":
		var target := String(item.get("scan_target", BLADES[current_blade]["name"]))
		_show_toast("Scanning %s in /var/mnt/games..." % target)
		_start_backend_scan(target)
		return
	elif id == "cfg_rescan_all":
		_show_toast("Scanning all blades in /var/mnt/games & Steam...")
		_start_backend_scan("")
		return
	elif id == "cfg_store_login":
		_begin_store_login(String(item.get("store", "")))
		return
	elif id == "cfg_store_sync":
		var st := String(item.get("store", ""))
		_show_toast("Syncing %s owned library..." % st)
		_run_store_sync(st)
		return
	elif item.has("installed") and not bool(item["installed"]) and item.has("install_cmd"):
		var icmd: Array = item["install_cmd"]
		if String(icmd[0]) == "xdg-open":
			_open_external_url(String(icmd[1]))
		else:
			_spawn_host_process(String(icmd[0]), PackedStringArray(icmd.slice(1)))
		_show_toast("Starting install in /var/mnt/games: " + String(item["title"]))
		return
	elif item.has("cmd"):
		var cmd: Array = item["cmd"]
		var bin: String = cmd[0]
		var args: PackedStringArray = PackedStringArray(cmd.slice(1))
		if use_scopebuddy and bin != "xdg-open" and bin != "steam" and (FileAccess.file_exists("/usr/bin/scb") or FileAccess.file_exists("/run/host/usr/bin/scb")):
			var scb_args := PackedStringArray(["--", bin])
			scb_args.append_array(args)
			_spawn_host_process("scb", scb_args)
		else:
			_spawn_host_process(bin, args)
		_show_toast("Launching: " + String(item["title"]))
	else:
		_show_toast(String(item.get("title", "Ready")))

func _process(delta: float) -> void:
	telemetry_timer += delta
	if telemetry_timer >= 2.0:
		telemetry_timer = 0.0
		_refresh_telemetry()

	openrgb_timer += delta
	if openrgb_timer >= 2.5:
		openrgb_timer = 0.0
		if openrgb_mode == "follow":
			_start_openrgb_poll()

	if joy_cooldown > 0.0:
		joy_cooldown -= delta
		return

	var lx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var ly := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	if absf(lx) > 0.65:
		_move_blade(1 if lx > 0 else -1)
		joy_cooldown = 0.22
	elif absf(ly) > 0.65:
		_move_vertical(1 if ly > 0 else -1)
		joy_cooldown = 0.14

func _unhandled_input(event: InputEvent) -> void:
	if auth_open:
		if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
			auth_open = false
			auth_overlay.visible = false
			_play_sfx(wav_back)
		return
	if search_open:
		if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
			search_open = false
			search_overlay.visible = false
			_play_sfx(wav_back)
		return

	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT, KEY_Q:
				if not event.echo: _move_blade(-1)
			KEY_RIGHT, KEY_E:
				if not event.echo: _move_blade(1)
			KEY_UP:
				_move_vertical(-1)
			KEY_DOWN:
				_move_vertical(1)
			KEY_PAGEUP:
				_move_vertical(-6)
			KEY_PAGEDOWN:
				_move_vertical(6)
			KEY_ENTER, KEY_SPACE:
				if not event.echo: _press_select()
			KEY_ESCAPE, KEY_BACKSPACE:
				if not event.echo: _press_back()
			KEY_X:
				if not event.echo: _press_options()
			KEY_Y:
				if not event.echo: _open_search()

	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_LEFT:
				_move_blade(-1)
			JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_RIGHT:
				_move_blade(1)
			JOY_BUTTON_DPAD_UP:
				_move_vertical(-1)
			JOY_BUTTON_DPAD_DOWN:
				_move_vertical(1)
			JOY_BUTTON_A:
				_press_select()
			JOY_BUTTON_B:
				_press_back()
			JOY_BUTTON_X:
				_press_options()
			JOY_BUTTON_Y:
				_open_search()

func _move_blade(dir: int) -> void:
	var nxt := clampi(current_blade + dir, 0, BLADES.size() - 1)
	if nxt != current_blade:
		current_blade = nxt
		subview_index = 0
		in_subview = false
		subview_panel.visible = false
		menu_panel.visible = true
		_play_sfx(wav_slide)
		_update_blade_visuals(true)

func _move_vertical(dir: int) -> void:
	_play_sfx(wav_tick)
	if in_subview:
		var max_i := maxi(0, subview_list.get_child_count() - 1)
		subview_index = clampi(subview_index + dir, 0, max_i)
		_refresh_subview_selection()
	else:
		var items: Array[String] = _active_menu_list()
		current_menu = wrapi(current_menu + dir, 0, items.size())
		_update_menu_highlight()

func _press_select() -> void:
	_play_sfx(wav_select)
	if not in_subview:
		in_subview = true
		subview_index = 0
		menu_panel.visible = false
		subview_panel.visible = true
		_rebuild_subview_rows()
		_update_menu_highlight()
	else:
		_activate_subview_item()

func _press_back() -> void:
	_play_sfx(wav_back)
	if in_subview:
		in_subview = false
		subview_panel.visible = false
		menu_panel.visible = true
		_update_menu_highlight()
		_set_hero_blade_overview()
		_update_now_played_strip()
	elif search_query != "":
		search_query = ""
		_show_toast("Cleared search filter")

func _press_options() -> void:
	if in_subview and subview_index < subview_list.get_child_count():
		var item: Dictionary = subview_list.get_child(subview_index).get_meta("item")
		var gid: String = item.get("id", "")
		if gid != "" and not gid.begins_with("cfg_") and not item.has("url"):
			if favorites_set.has(gid):
				favorites_set.erase(gid)
			else:
				favorites_set[gid] = true
			_play_sfx(wav_tick)
			_refresh_subview_selection()
			return
	use_scopebuddy = not use_scopebuddy
	_show_toast("ScopeBuddy (scb): " + ("ON" if use_scopebuddy else "OFF"))
	_update_blade_visuals(false)

func _open_search() -> void:
	search_open = true
	search_overlay.visible = true
	search_input.text = search_query
	search_input.grab_focus()

func _on_search_submitted(txt: String) -> void:
	search_query = txt.strip_edges()
	search_open = false
	search_overlay.visible = false
	if not in_subview:
		current_menu = 0
		_press_select()
	else:
		_rebuild_subview_rows()

func _show_toast(msg: String) -> void:
	toast_lbl.text = msg
	toast_lbl.visible = true
	var tw := create_tween()
	tw.tween_interval(2.8)
	tw.tween_callback(func(): toast_lbl.visible = false)

func _refresh_telemetry() -> void:
	var temp_c := _read_hwmon_temp()
	if temp_c > 0:
		lbl_temp.text = "%d°C" % temp_c

	var stat_f := FileAccess.open("/proc/stat", FileAccess.READ)
	if stat_f:
		var line := stat_f.get_line()
		var parts := line.split(" ", false)
		if parts.size() >= 5:
			var total := 0
			for i in range(1, mini(parts.size(), 8)):
				total += int(parts[i])
			var idle := int(parts[4])
			if prev_cpu_total > 0 and total > prev_cpu_total:
				var dt := total - prev_cpu_total
				var di := idle - prev_cpu_idle
				cpu_percent = clampi(int(round((1.0 - float(di) / float(dt)) * 100.0)), 0, 100)
			prev_cpu_total = total
			prev_cpu_idle = idle
			lbl_cpu.text = "%d%%" % cpu_percent

	var mem_f := FileAccess.open("/proc/meminfo", FileAccess.READ)
	if mem_f:
		var mem_total := 0
		var mem_avail := 0
		while not mem_f.eof_reached():
			var l := mem_f.get_line()
			var parts := l.split(" ", false)
			if parts.size() >= 2:
				if parts[0] == "MemTotal:":
					mem_total = int(parts[1])
				elif parts[0] == "MemAvailable:":
					mem_avail = int(parts[1])
		if mem_total > 0:
			var total_gb := mem_total / 1048576.0
			var used_gb := (mem_total - mem_avail) / 1048576.0
			lbl_ram.text = "%.1f GB / %.0f GB" % [used_gb, total_gb]

	var disk_path := "/var/mnt/games" if DirAccess.dir_exists_absolute("/var/mnt/games") else OS.get_environment("HOME")
	var dir := DirAccess.open(disk_path)
	if dir:
		var free_gb := int(dir.get_space_left() / 1073741824)
		lbl_disk.text = "%d GB" % free_gb

func _read_hwmon_temp() -> int:
	var hw := DirAccess.open("/sys/class/hwmon")
	if not hw:
		return 0
	hw.list_dir_begin()
	var d := hw.get_next()
	while d != "":
		var name_p := "/sys/class/hwmon/%s/name" % d
		var temp_p := "/sys/class/hwmon/%s/temp1_input" % d
		var nf := FileAccess.open(name_p, FileAccess.READ)
		var tf := FileAccess.open(temp_p, FileAccess.READ)
		if nf and tf:
			var sensor := nf.get_as_text().strip_edges()
			if sensor in ["amdgpu", "k10temp", "coretemp", "zenpower", "nvidia"]:
				var milli := int(tf.get_as_text().strip_edges())
				return int(milli / 1000)
		d = hw.get_next()
	return 0

func _backend_script(filename: String) -> String:
	var sp := OS.get_executable_path().get_base_dir().path_join("backend/" + filename)
	if not FileAccess.file_exists(sp):
		sp = ProjectSettings.globalize_path("res://backend/" + filename)
	return sp

# -------------------------------------------------------------------------
# Store Auth Helpers
# -------------------------------------------------------------------------
func _begin_store_login(store: String) -> void:
	if store in ["Ubisoft", "EA"]:
		_show_toast("Preparing %s prefix in /var/mnt/games..." % store)
		var pout := []
		OS.execute("python3", [_backend_script("store_auth.py"), "--prepare-prefix", store], pout)
		if pout.size() > 0:
			var pdata = JSON.parse_string(pout[0])
			if typeof(pdata) == TYPE_DICTIONARY and bool(pdata.get("ok", false)):
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				_spawn_host_process("env", PackedStringArray([
					"WINEPREFIX=" + String(pdata["prefix"]),
					"GAMEID=" + String(pdata["gameid"]),
					"PRESSURE_VESSEL_FILESYSTEMS_RW=/var/mnt/games",
					"umu-run",
					String(pdata["exe"])
				]))
				store_status[store] = true
				_show_toast("Launched %s — sign in once (installs default to /var/mnt/games)" % store)
				_rebuild_subview_rows()
				return
		_show_toast("Could not prepare %s prefix" % store)
		return

	if store == "Epic Games":
		var redir := "https://www.epicgames.com/id/api/redirect?clientId=34a02cf8f4414e29b15921876da36f9a&responseType=code"
		auth_url = "https://www.epicgames.com/id/login?redirectUrl=" + redir.uri_encode()
	else:
		var gog_redir := "https://embed.gog.com/on_login_success?origin=client"
		auth_url = "https://auth.gog.com/auth?client_id=46899977096215655&redirect_uri=" + gog_redir.uri_encode() + "&response_type=code&layout=client2"

	prev_win_mode = DisplayServer.window_get_mode()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_open_external_url(auth_url)

	auth_blade = store
	auth_open = true
	auth_overlay.visible = true
	auth_title_lbl.text = "%s One-Time Sign In" % store
	if store == "Epic Games":
		auth_hint_lbl.text = "1. Sign in on the Epic page in Chrome.\n2. Copy the page text containing \"authorizationCode\": \"...\" (Ctrl+A then Ctrl+C).\n3. Click 'Paste from Clipboard & Connect' below."
	else:
		auth_hint_lbl.text = "1. Sign in on the GOG page in Chrome.\n2. Copy the address bar URL containing ?code=... (Ctrl+L then Ctrl+C).\n3. Click 'Paste from Clipboard & Connect' below."
	auth_input.text = ""
	auth_input.grab_focus()

func _on_auth_submitted(txt: String) -> void:
	var code := txt.strip_edges()
	auth_open = false
	auth_overlay.visible = false
	if code == "":
		return
	var out := []
	OS.execute("python3", [_backend_script("store_auth.py"), "--auth", auth_blade, code], out)
	if out.size() > 0:
		var parsed = JSON.parse_string(out[0])
		if typeof(parsed) == TYPE_DICTIONARY and bool(parsed.get("ok", false)):
			store_status[auth_blade] = true
			_show_toast("%s linked (%d owned games synced)" % [auth_blade, int(parsed.get("count", 0))])
			_start_backend_scan(auth_blade)
			return
		elif typeof(parsed) == TYPE_DICTIONARY:
			_show_toast("Login error: " + String(parsed.get("error", "Invalid code")))
			return
	_show_toast("Login failed — check code and try again")

func _run_store_sync(store: String) -> void:
	OS.execute("python3", [_backend_script("store_auth.py"), "--sync", store], [])
	_start_backend_scan(store)

# -------------------------------------------------------------------------
# OpenRGB Sync (SDK 127.0.0.1:6742)
# -------------------------------------------------------------------------
func _start_openrgb_poll() -> void:
	if openrgb_thread and openrgb_thread.is_started():
		if openrgb_thread.is_alive():
			return
		openrgb_thread.wait_to_finish()
	openrgb_thread = Thread.new()
	openrgb_thread.start(_poll_openrgb_thread)

func _poll_openrgb_thread() -> void:
	var out := []
	var code := OS.execute("python3", [_backend_script("openrgb_sync.py"), "--read"], out)
	if code == 0 and out.size() > 0:
		var parsed = JSON.parse_string(out[0])
		if typeof(parsed) == TYPE_DICTIONARY:
			call_deferred("_apply_openrgb_state", parsed)

func _apply_openrgb_state(data: Dictionary) -> void:
	var was_conn := openrgb_connected
	openrgb_connected = bool(data.get("connected", false))
	openrgb_devices = int(data.get("devices", 0))
	if openrgb_connected and data.has("primary"):
		var new_p := Color(String(data["primary"]))
		var new_s := Color(String(data.get("secondary", data["primary"])))
		var changed := (not was_conn) or (not new_p.is_equal_approx(openrgb_primary)) or (not new_s.is_equal_approx(openrgb_secondary))
		openrgb_primary = new_p
		openrgb_secondary = new_s
		lbl_rgb.text = "LIVE (%d)" % openrgb_devices
		if changed and openrgb_mode == "follow":
			_update_blade_visuals(true)
	else:
		lbl_rgb.text = "OFFLINE"

func _push_color_to_openrgb(col: Color) -> void:
	var r := int(round(col.r * 255.0))
	var g := int(round(col.g * 255.0))
	var b := int(round(col.b * 255.0))
	OS.create_process("python3", PackedStringArray([_backend_script("openrgb_sync.py"), "--push", str(r), str(g), str(b)]))

# -------------------------------------------------------------------------
# Free Games RSS Feed Thread
# -------------------------------------------------------------------------
func _start_rss_fetch(force: bool) -> void:
	if rss_thread and rss_thread.is_started():
		if rss_thread.is_alive():
			return
		rss_thread.wait_to_finish()
	rss_thread = Thread.new()
	rss_thread.start(_run_rss_thread.bind(force))

func _run_rss_thread(force: bool) -> void:
	var args := [_backend_script("free_games.py")]
	if force:
		args.append("--force")
	var out := []
	var code := OS.execute("python3", args, out)
	if code == 0 and out.size() > 0:
		var parsed = JSON.parse_string(out[0])
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("items"):
			call_deferred("_apply_rss_items", parsed["items"])

func _apply_rss_items(items: Array) -> void:
	free_games_feed = items
	if in_subview:
		var list_items: Array[String] = _active_menu_list()
		var mode: String = list_items[current_menu]
		if mode in ["Free Games & Downloads", "Free Games RSS (All)"]:
			_rebuild_subview_rows()
	_update_now_played_strip()

# -------------------------------------------------------------------------
# Async Backend Scanner
# -------------------------------------------------------------------------
func _start_backend_scan(target_blade: String = "") -> void:
	if scan_running:
		return
	if scan_thread and scan_thread.is_started():
		scan_thread.wait_to_finish()
	scan_running = true
	scan_thread = Thread.new()
	scan_thread.start(_run_scanner_thread.bind(target_blade))

func _run_scanner_thread(target_blade: String) -> void:
	var script_path := _backend_script("scanner.py")
	var output := []
	var args := [script_path, "--scan"] if target_blade == "" else [script_path, "--scan-blade", target_blade]
	var code := OS.execute("python3", args, output)
	if code == 0 and output.size() > 0:
		var parsed = JSON.parse_string(output[0])
		if typeof(parsed) == TYPE_DICTIONARY:
			var scanned: Array = parsed.get("games", [])
			var specs: Dictionary = parsed.get("specs", {})
			var st: Dictionary = parsed.get("store_status", {})
			call_deferred("_apply_scanned_data", scanned, specs, st, target_blade)
			return
	call_deferred("_on_scan_finished_empty", target_blade)

func _on_scan_finished_empty(target_blade: String) -> void:
	scan_running = false
	_show_toast("Scan finished with 0 results for %s" % (target_blade if target_blade != "" else "All"))

func _apply_scanned_data(scanned: Array, specs: Dictionary, st: Dictionary, target_blade: String = "") -> void:
	scan_running = false
	if not specs.is_empty():
		system_specs = specs
	if not st.is_empty():
		store_status = st

	if target_blade != "":
		var kept: Array = []
		for g in games_db:
			if String(g.get("blade", "")) != target_blade:
				kept.append(g)
		for s in scanned:
			kept.push_front(s)
		games_db = kept
		_show_toast("%s scan: %d games found" % [target_blade, scanned.size()])
	else:
		games_db = scanned.duplicate()
		_show_toast("Indexed %d total games across all blades" % games_db.size())

	_update_blade_visuals(false)
