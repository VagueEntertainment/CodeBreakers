extends HBoxContainer

## A guess already tried: its pieces, each with how often its colour is in the code, the right ones framed gold.

const Piece = preload("res://components/piece.tscn")

func load_guess(turn:int, guess:Array, result:Dictionary, palette:Array) -> void:
	%Turn.text = str(turn)
	for i in guess.size():
		var p = Piece.instantiate()
		%Pieces.add_child(p)
		p.load_piece(i, palette[int(guess[i]) - 1], int(result.counts[i]), result.correct[i] == true)

func pieces() -> Array:
	return %Pieces.get_children()
