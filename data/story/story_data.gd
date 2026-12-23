class_name StoryData
extends Resource
## All story text of a mission: beat id -> lines [speaker, line]; objectives: beat id -> text.
## PROVISIONAL: Rahul decides the story later. Edit the .tres, no code changes needed.
@export var provisional: bool = true
@export var lines: Dictionary = {}
@export var objectives: Dictionary = {}
@export var title: String = ""             # mission name
@export var texts: Dictionary = {}         # one-off story strings (banners, names, panels): id -> text
