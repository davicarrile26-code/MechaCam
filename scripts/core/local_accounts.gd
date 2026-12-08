extends Node
## One local profile per installation. No server or external database.
## Passwords are stored as salted SHA-256 hashes, never as plain text.

const ACCOUNT_PATH := "user://mechacam_account.cfg"

var logged_in := false
var nickname := ""

func _ready() -> void:
	logged_in = false
	nickname = ""

func has_local_account() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(ACCOUNT_PATH) == OK and not String(cfg.get_value("account", "nickname", "")).is_empty()

func create_account(name: String, password: String) -> String:
	var clean := name.strip_edges()
	if clean.length() < 3 or clean.length() > 16:
		return "O nickname precisa ter de 3 a 16 caracteres."
	if password.length() < 4:
		return "A senha precisa ter pelo menos 4 caracteres."
	if has_local_account():
		return "Já existe uma conta salva neste aparelho. Entre nela."
	var salt := Crypto.new().generate_random_bytes(16)
	var cfg := ConfigFile.new()
	cfg.set_value("account", "nickname", clean)
	cfg.set_value("account", "salt", salt.hex_encode())
	cfg.set_value("account", "password_hash", _hash_password(salt, password))
	var err := cfg.save(ACCOUNT_PATH)
	if err != OK:
		return "Não foi possível salvar a conta neste aparelho."
	logged_in = true
	nickname = clean
	return ""

func login_account(name: String, password: String) -> String:
	var cfg := ConfigFile.new()
	if cfg.load(ACCOUNT_PATH) != OK:
		return "Nenhuma conta local encontrada neste aparelho."
	var saved_name := String(cfg.get_value("account", "nickname", ""))
	var salt_hex := String(cfg.get_value("account", "salt", ""))
	var saved_hash := String(cfg.get_value("account", "password_hash", ""))
	if name.strip_edges().to_lower() != saved_name.to_lower():
		return "Nickname incorreto."
	var salt := salt_hex.hex_decode()
	if _hash_password(salt, password) != saved_hash:
		return "Senha incorreta."
	logged_in = true
	nickname = saved_name
	return ""

func logout() -> void:
	logged_in = false
	nickname = ""

func _hash_password(salt: PackedByteArray, password: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(salt)
	ctx.update(password.to_utf8_buffer())
	return ctx.finish().hex_encode()
