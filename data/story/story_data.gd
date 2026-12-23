class_name StoryData
extends Resource
## All story text of a mission: beat id -> lines [speaker, line]; objectives: beat id -> text.
## PROVISIONAL: Rahul decides the story later. Edit the .tres, no code changes needed.
@export var provisional: bool = true
@export var lines: Dictionary = {}
@export var objectives: Dictionary = {}
@export var title: String = ""             # mission name
## The memory this mission gives back: a MemoryPlayer scene and the lines spoken over it. Empty = none.
@export_file("*.tscn") var memory_scene: String = ""
@export var memory_lines: Array = []
@export var texts: Dictionary = {}         # one-off story strings (banners, names, panels): id -> text
