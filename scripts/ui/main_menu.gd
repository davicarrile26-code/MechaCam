extends Control
## Title screen: local profile, host (with mode) or join (with invite code).

const ROOT := "Center/Card/Margin/VBox"
enum HostVia { EOS, LAN, DIRECT, RELAY }

@onready var _username: LineEdit = get_node(ROOT + "/UsernameRow/Username")
@onready var _mode: OptionButton = get_node(ROOT + "/ModeRow/Mode")
@onready var _hide_spin: SpinBox = get_node(ROOT + "/TimerRow/Hide")
@onready var _seek_spin: SpinBox = get_node(ROOT + "/TimerRow/Seek")
@onready var _map: OptionButton = get_node(ROOT + "/MapRow/Map")
@onready var _server_ip: LineEdit = get_node(ROOT + "/ServerRow/ServerIP")
@onready var _join_server_btn: Button = get_node(ROOT + "/JoinServerBtn")
@onready var _host_via_row: HBoxContainer = get_node(ROOT + "/HostViaRow")
@onready var _host_via: OptionButton = get_node(ROOT + "/HostViaRow/HostVia")
@onready var _relay_row: HBoxContainer = get_node(ROOT + "/RelayRow")
@onready var _relay: LineEdit = get_node(ROOT + "/RelayRow/Relay")
@onready var _code: LineEdit = get_node(ROOT + "/JoinRow/Code")
@onready var _status: Label = get_node(ROOT + "/Status")
@onready var _host_btn: Button = get_node(ROOT + "/HostBtn")
@onready var _join_btn: Button = get_node(ROOT + "/JoinRow/JoinBtn")
@onready var _use_server: CheckBox = get_node(ROOT + "/UseServerCheck")
@onready var _mode_row: HBoxContainer = get_node(ROOT + "/ModeRow")
@onready var _map_row: HBoxContainer = get_node(ROOT + "/MapRow")
@onready var _timer_row: HBoxContainer = get_node(ROOT + "/TimerRow")
@onready var _server_row: HBoxContainer = get_node(ROOT + "/ServerRow")
@onready var _join_row: HBoxContainer = get_node(ROOT + "/JoinRow")
@onready var _sep: HSeparator = get_node(ROOT + "/Sep")
var _advanced: CheckBox
var _account_box: VBoxContainer
var _account_name: LineEdit
var _account_password: LineEdit
var _account_status: Label
var _create_account_btn: Button
var _login_account_btn: Button
var _logout_btn: Button

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s == "--dedicated":
			get_tree().change_scene_to_file(NetSession.GAME_SCENE)
			return
		if s.begins_with("--joinserver="):
			_auto_join(s.substr("--joinserver=".length()))
			return
	_build_account_panel()
	_mode.clear()
	_mode.add_item("Normal", 0)
	_mode.add_item("Infection", 1)
	_mode.add_item("Double seeker", 2)
	_map.clear()
	for id in NetGame.MAPS:
		_map.add_item(NetGame.MAPS[id]["label"])
		_map.set_item_metadata(_map.item_count - 1, id)
	_map.select(0)
	_host_btn.pressed.connect(_on_host)
	_join_btn.pressed.connect(_on_join)
	_join_server_btn.pressed.connect(_on_join_server)
	_host_via.clear()
	_host_via.add_item("Internet (Epic Relay)", HostVia.EOS)
	_host_via.add_item("Local network (LAN)", HostVia.LAN)
	_host_via.add_item("Direct — auto port-forward", HostVia.DIRECT)
	_host_via.add_item("Relay (Noray)", HostVia.RELAY)
	_host_via.select(HostVia.EOS)
	_host_via.item_selected.connect(_on_host_via_selected)
	_server_ip.text = NetSession.DEFAULT_SERVER
	_use_server.button_pressed = false
	_use_server.toggled.connect(_on_use_server_toggled)
	_advanced = CheckBox.new()
	_advanced.text = "More options"
	_advanced.add_theme_font_size_override("font_size", 13)
	var vbox: VBoxContainer = _timer_row.get_parent()
	vbox.add_child(_advanced)
	vbox.move_child(_advanced, _timer_row.get_index())
	_advanced.toggled.connect(func (_v): _on_use_server_toggled(_use_server.button_pressed))
	_style_menu()
	_on_use_server_toggled(_use_server.button_pressed)
	_update_game_access()

func _build_account_panel() -> void:
	_account_box = VBoxContainer.new()
	_account_box.name = "LocalAccountPanel"
	_account_box.add_theme_constant_override("separation", 7)
	var heading := Label.new()
	heading.text = "MECHACAM ACCOUNT · LOCAL"
	_account_box.add_child(heading)
	_account_name = LineEdit.new()
	_account_name.placeholder_text = "Nickname (3–16 characters)"
	_account_name.max_length = 16
	_account_box.add_child(_account_name)
	_account_password = LineEdit.new()
	_account_password.placeholder_text = "Password (at least 4 characters)"
	_account_password.secret = true
	_account_box.add_child(_account_password)
	var actions := HBoxContainer.new()
	_create_account_btn = Button.new()
	_create_account_btn.text = "CREATE ACCOUNT"
	_create_account_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_create_account_btn.pressed.connect(_on_create_account)
	actions.add_child(_create_account_btn)
	_login_account_btn = Button.new()
	_login_account_btn.text = "LOGIN"
	_login_account_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_login_account_btn.pressed.connect(_on_login_account)
	actions.add_child(_login_account_btn)
	_account_box.add_child(actions)
	_logout_btn = Button.new()
	_logout_btn.text = "LOG OUT"
	_logout_btn.visible = false
	_logout_btn.pressed.connect(_on_logout)
	_account_box.add_child(_logout_btn)
	_account_status = Label.new()
	_account_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_account_box.add_child(_account_status)
	var vbox: VBoxContainer = get_node(ROOT)
	vbox.add_child(_account_box)
	vbox.move_child(_account_box, 0)

func _on_create_account() -> void:
	var message := LocalAccounts.create_account(_account_name.text, _account_password.text)
	if message != "":
		_account_status.text = message
		return
	_account_status.text = "Conta criada neste aparelho: " + LocalAccounts.nickname
	_after_account_login()

func _on_login_account() -> void:
	var message := LocalAccounts.login_account(_account_name.text, _account_password.text)
	if message != "":
		_account_status.text = message
		return
	_account_status.text = "Bem-vindo, " + LocalAccounts.nickname + "!"
	_after_account_login()

func _after_account_login() -> void:
	_username.text = LocalAccounts.nickname
	_account_name.editable = false
	_account_password.visible = false
	_create_account_btn.visible = false
	_login_account_btn.visible = false
	_logout_btn.visible = true
	_update_game_access()

func _on_logout() -> void:
	LocalAccounts.logout()
	_account_password.clear()
	_account_password.visible = true
	_account_name.editable = true
	_create_account_btn.visible = true
	_login_account_btn.visible = true
	_logout_btn.visible = false
	_account_status.text = "Entre ou crie a conta local para jogar."
	_update_game_access()

func _update_game_access() -> void:
	var allowed := LocalAccounts.logged_in
	_host_btn.disabled = not allowed
	_join_btn.disabled = not allowed
	_join_server_btn.disabled = not allowed
	if not allowed and is_instance_valid(_account_status):
		_account_status.text = "Entre ou crie uma conta local para jogar."

func _set_busy(text: String) -> void:
	_status.add_theme_color_override("font_color", Color(0.6, 0.7, 1.0))
	_status.text = text
	_host_btn.disabled = true
	_join_btn.disabled = true

func _set_error(text: String) -> void:
	_status.add_theme_color_override("font_color", Color(1, 0.42, 0.42))
	_status.text = text
	_update_game_access()

func _style_menu() -> void:
	var th := Theme.new()
	th.default_font_size = 15
	th.set_stylebox("normal", "Button", _sb(Color(0.22, 0.46, 0.33)))
	th.set_stylebox("hover", "Button", _sb(Color(0.28, 0.56, 0.40)))
	th.set_stylebox("pressed", "Button", _sb(Color(0.17, 0.36, 0.26)))
	th.set_stylebox("focus", "Button", _sb(Color(0.22, 0.46, 0.33)))
	th.set_color("font_color", "Button", Color(0.93, 1.0, 0.96))
	var inp := _sb(Color(0.07, 0.08, 0.12))
	inp.set_border_width_all(1)
	inp.border_color = Color(0.24, 0.26, 0.34)
	for cls in ["LineEdit", "OptionButton", "SpinBox"]:
		th.set_stylebox("normal", cls, inp)
	th.set_color("font_color", "OptionButton", Color(0.88, 0.9, 0.95))
	get_node("Center/Card").theme = th

func _sb(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(7)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s

func _on_use_server_toggled(on: bool) -> void:
	_server_row.visible = on
	_join_server_btn.visible = on
	_mode_row.visible = not on
	_map_row.visible = not on
	_host_via_row.visible = not on
	_host_btn.visible = not on
	_sep.visible = not on
	_join_row.visible = not on
	_advanced.visible = not on
	_timer_row.visible = _advanced.button_pressed and not on
	_relay_row.visible = _advanced.button_pressed and not on and _host_via.selected == HostVia.RELAY

func _on_host_via_selected(_index: int) -> void:
	_relay_row.visible = _advanced.button_pressed and _host_via.selected == HostVia.RELAY

func _on_join_server() -> void:
	var addr := _server_ip.text.strip_edges()
	if addr == "":
		_set_error("Enter a server IP.")
		return
	var parts := addr.split(":")
	var ip := parts[0]
	var port := int(parts[1]) if parts.size() > 1 else NetSession.PORT
	_set_busy("Connecting to server…")
	var err: int = await NetSession.join_server(_username.text, ip, port)
	if err != OK:
		_set_error("Could not reach server (%s)." % error_string(err))
		return
	get_tree().change_scene_to_file(NetSession.GAME_SCENE)

func _auto_join(addr: String) -> void:
	var parts := addr.split(":")
	var ip := parts[0]
	var port := int(parts[1]) if parts.size() > 1 else NetSession.PORT
	var err: int = await NetSession.join_server("Bot%d" % (randi() % 1000), ip, port)
	if err == OK:
		get_tree().change_scene_to_file(NetSession.GAME_SCENE)
	else:
		get_tree().quit(1)

func _on_host() -> void:
	var via := _host_via.selected
	NetSession.relay_address = _relay.text if via == HostVia.RELAY else ""
	NetSession.prep_seconds = _hide_spin.value
	NetSession.seek_seconds = _seek_spin.value
	NetSession.selected_map = _map.get_item_metadata(_map.selected)
	NetSession.game_mode = _mode.get_selected_id()
	var err: int
	match via:
		HostVia.EOS:
			if not EOSNet.available:
				_set_error("Epic Relay indisponível nesta build. Falta configurar as credenciais EOS e incluir o plugin Android.")
				return
			_set_busy("Creating internet room through Epic Relay…")
			err = await NetSession.host_eos(_username.text, NetSession.Mode.RANDOM)
		HostVia.RELAY:
			_set_busy("Connecting to Noray relay…")
			err = await NetSession.host_game(_username.text, NetSession.Mode.RANDOM, true)
		HostVia.DIRECT:
			_set_busy("Checking router for internet access…")
			err = NetSession.host_direct(_username.text, NetSession.Mode.RANDOM)
		_:
			_set_busy("Hosting on local network…")
			err = await NetSession.host_game(_username.text, NetSession.Mode.RANDOM, false)
	if err != OK:
		_set_error("Could not host (" + error_string(err) + "). " + EOSNet.last_error)
		return
	get_tree().change_scene_to_file(NetSession.GAME_SCENE)

func _on_join() -> void:
	var code := _code.text
	var err: int
	if _looks_like_eos_code(code):
		if not EOSNet.available:
			_set_error("Epic Relay indisponível nesta build. Falta configurar as credenciais EOS e incluir o plugin Android.")
			return
		_set_busy("Joining internet room through Epic Relay…")
		err = await NetSession.join_eos(_username.text, code)
	else:
		var via_relay := _host_via.selected == HostVia.RELAY
		NetSession.relay_address = _relay.text if via_relay else ""
		_set_busy("Connecting…")
		err = await NetSession.join_game(_username.text, code, via_relay)
	if err != OK:
		_set_error("Bad invite code or connection failed (%s)." % error_string(err))
		return
	get_tree().change_scene_to_file(NetSession.GAME_SCENE)

func _looks_like_eos_code(code: String) -> bool:
	var c := code.strip_edges().to_upper()
	if c.length() != 6:
		return false
	for i in c.length():
		if not "ABCDEFGHJKMNPQRSTUVWXYZ23456789".contains(c[i]):
			return false
	return true
