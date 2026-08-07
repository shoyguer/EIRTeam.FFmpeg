extends Control

## Manual test harness for EIRTeam.FFmpeg P0 checks.
## Pick a clip on the left, then use the buttons.

@onready var player: VideoStreamPlayer = %VideoStreamPlayer
@onready var list: ItemList = %ClipList
@onready var info: Label = %InfoLabel
@onready var status: Label = %StatusLabel
@onready var loop_check: CheckBox = %LoopCheck
@onready var position_label: Label = %PositionLabel

const CLIPS := [
	{
		"file": "res://videos/hd_bt709.mp4",
		"title": "HD BT709 + audio",
		"checks": "Play, HD color (BT709), audio sync",
	},
	{
		"file": "res://videos/sd_bt601.mp4",
		"title": "SD BT601 + audio",
		"checks": "Play, SD color path (BT601 heuristic)",
	},
	{
		"file": "res://videos/colorbars_hd.mp4",
		"title": "HD color bars",
		"checks": "Color correctness vs reference player",
	},
	{
		"file": "res://videos/colorbars_sd.mp4",
		"title": "SD color bars",
		"checks": "SD bars color vs HD bars",
	},
	{
		"file": "res://videos/hd_fullrange.mp4",
		"title": "HD full range",
		"checks": "Full (PC) range path vs limited",
	},
	{
		"file": "res://videos/seek_short.mp4",
		"title": "Seek short (3s)",
		"checks": "Seek spam / scrub audio recovery",
	},
	{
		"file": "res://videos/silent.mp4",
		"title": "Silent (no audio)",
		"checks": "No crash, no audio error spam",
	},
	{
		"file": "res://videos/loop_15s.mp4",
		"title": "Loop 15s",
		"checks": "EOF + VideoStreamPlayer Loop restart",
	},
]

var _seek_spam_left := 0


func _ready() -> void:
	for clip in CLIPS:
		list.add_item(clip["title"])
	list.select(0)
	_load_selected()
	loop_check.button_pressed = player.loop


func _process(_delta: float) -> void:
	if player.is_playing():
		position_label.text = "pos %.2f / %.2f" % [player.stream_position, player.get_stream_length()]
	if _seek_spam_left > 0 and player.stream:
		_seek_spam_left -= 1
		var length := player.get_stream_length()
		if length > 0.1:
			player.stream_position = randf() * length * 0.9
		status.text = "Seek spam... %d" % _seek_spam_left
		if _seek_spam_left == 0:
			status.text = "Seek spam done"


func _load_selected() -> void:
	var idxs := list.get_selected_items()
	if idxs.is_empty():
		return
	var clip: Dictionary = CLIPS[idxs[0]]
	info.text = "%s\nFile: %s\nChecks: %s" % [clip["title"], clip["file"], clip["checks"]]
	if not ResourceLoader.exists(clip["file"]):
		status.text = "MISSING FILE: %s" % clip["file"]
		return
	var stream = load(clip["file"])
	if stream == null:
		status.text = "Failed to load stream"
		return
	player.stream = stream
	player.loop = loop_check.button_pressed
	status.text = "Loaded %s (%s)" % [clip["file"], stream.get_class()]


func _on_clip_list_item_selected(_index: int) -> void:
	player.stop()
	_load_selected()


func _on_play_pressed() -> void:
	player.play()
	status.text = "Playing"


func _on_pause_pressed() -> void:
	player.paused = not player.paused
	status.text = "Paused" if player.paused else "Playing"


func _on_stop_pressed() -> void:
	player.stop()
	status.text = "Stopped"


func _on_loop_check_toggled(pressed: bool) -> void:
	player.loop = pressed


func _on_seek_mid_pressed() -> void:
	var length := player.get_stream_length()
	if length <= 0.0:
		status.text = "No length yet"
		return
	player.stream_position = length * 0.5
	status.text = "Seeked to mid"


func _on_seek_spam_pressed() -> void:
	if not player.is_playing():
		player.play()
	_seek_spam_left = 40
	status.text = "Seek spam started"


func _on_reload_pressed() -> void:
	player.stop()
	_load_selected()
