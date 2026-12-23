extends HBoxContainer

## A line of a score list: rank, who, a detail (locks cracked, a date, an achievement's points) and the score.

func load_row(rank:String, who:String, detail:String, score:String) -> void:
	%Rank.text = rank
	%Who.text = who.to_lower()
	%Detail.text = detail.to_lower()
	%Score.text = score.to_lower()
