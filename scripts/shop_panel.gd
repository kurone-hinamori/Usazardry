extends Panel
signal buy_requested(id: String, selling: bool)
var stock: Dictionary = {}
signal closed
const Shop = preload("res://scripts/shop_model.gd")
const Loot = preload("res://scripts/loot_model.gd")

func setup() -> void:
	position = Vector2(180, 110)
	size = Vector2(920, 500)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#151922")
	style.border_color = Color("#bda976")
	style.set_border_width_all(2)
	add_theme_stylebox_override("panel", style)

func label_at(text: String, pos: Vector2, font_size := 21) -> void:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)

func refresh(bag: Dictionary, gold: int, message := "") -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	label_at("道具屋    ／    %d G" % gold, Vector2(30, 28), 28)
	label_at("売却した品だけ購入できます。在庫・鑑定結果は自動保存します。", Vector2(30, 88), 18)

	var index := 0
	for id in Loot.ITEMS:
		var y := 120 + index * 58
		label_at("%s ×%d ／ 店在庫 %d" % [Loot.ITEMS[id].name, bag.get(id, 0), stock.get(id, 0)], Vector2(30, y + 8), 19)
		for selling in [false, true]:
			var button := Button.new()
			button.position = Vector2(510 if selling else 700, y)
			button.size = Vector2(175, 45)
			button.text = "%s %d G" % ["売る" if selling else "買う", Shop.SELL[id] if selling else Shop.PRICES[id]]
			button.disabled = bag.get(id, 0) == 0 if selling else (gold < Shop.PRICES[id] or stock.get(id, 0) == 0)
			button.pressed.connect(func() -> void: buy_requested.emit(id, selling))
			add_child(button)
		index += 1
	var identify := Button.new()
	identify.text = "未鑑定品を鑑定（5G）"
	identify.position = Vector2(30, 430)
	identify.size = Vector2(360, 42)
	identify.disabled = bag.get("unknown", 0) == 0 or gold < 5
	identify.pressed.connect(func() -> void: buy_requested.emit("identify", false))
	add_child(identify)
	label_at(message, Vector2(30, 384), 18)
	var done := Button.new()
	done.position = Vector2(655, 433)
	done.size = Vector2(235, 42)
	done.text = "街に戻る"
	done.pressed.connect(func() -> void: closed.emit())
	add_child(done)
