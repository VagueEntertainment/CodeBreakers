extends Control

## A guess already tried: its pieces, each with how often its colour is in the code, the right ones on gold.

const Piece = preload("res://components/piece.tscn")
const SLIDE = 0.3

var _slide:Tween

## tile: a piece's height. The row slides up from the code below it.
func load_guess(guess:Array, result:Dictionary, palette:Array, tile:float) -> void:
	for i in guess.size():
		var p = Piece.instantiate()
		%Pieces.add_child(p)
		p.custom_minimum_size = Vector2(0, tile)
		p.mouse_filter = MOUSE_FILTER_IGNORE
		p.load_piece(i, palette[int(guess[i]) - 1], int(result.counts[i]), result.correct[i] == true)
	_slide = create_tween()
	_slide.tween_property(self, "custom_minimum_size:y", tile, SLIDE)

## The board changed size.
func set_tile(tile:float) -> void:
	if _slide != null:
		_slide.kill()
	custom_minimum_size.y = tile
	for p in pieces():
		p.custom_minimum_size.y = tile

func pieces() -> Array:
	return %Pieces.get_children()
