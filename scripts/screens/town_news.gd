class_name TownNews
## The ending newspaper: one paragraph (and optional voice clip) per stat that moved away from its start value.

# Reading order; keys scroll.news.<stat>-up/-down. A stat that ended exactly at its start adds nothing.
const ORDER: Array[String] = ["justice", "faith", "magic", "love"]
const VOICE_PATH: String = "res://assets/audio/narration/%s/news_%s.ogg"  # language, "<stat>_<up|down>" or HEADLINE_CLIP
const HEADLINE_CLIP: String = "headline"


## The headline plus a paragraph for every stat that moved.
static func compose() -> String:
	var paragraphs: Array[String] = ["[center]%s[/center]\n" % Localization.t("scroll.news-headline")]
	for key in _story_keys():
		paragraphs.append(Localization.t("scroll.news." + key))
	return "\n".join(paragraphs)


## Voice clips for the headline and then the paragraphs in reading order; parts without a recording are skipped.
static func voice_paths() -> Array[String]:
	var clips: Array[String] = [HEADLINE_CLIP]
	for key in _story_keys():
		clips.append(key.replace("-", "_"))
	var paths: Array[String] = []
	for clip in clips:
		var path: String = VOICE_PATH % [Localization.language, clip]
		if ResourceLoader.exists(path):
			paths.append(path)
	return paths


static func _story_keys() -> Array[String]:
	var keys: Array[String] = []
	for stat_id in ORDER:
		var change: int = signi(GameState.stats[stat_id] - GameState.STAT_START)
		if change != 0:
			keys.append("%s-%s" % [stat_id, "up" if change > 0 else "down"])
	return keys
