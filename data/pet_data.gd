class_name PetData
extends Resource
## A Voyager's pet (Goobler's Mutt): its stats, how much of its owner's stats
## it copies, how far it strays, and what it is worth. Lives on
## ChampionData.pet; entities/pet.gd plays it. Talents change these numbers
## through TalentOption.pet_mods (field -> amount added).

@export var display_name := "Pet"
## Model script under entities/models/ (without ".gd").
@export var model_id := ""
@export var max_hp := 300.0
@export var hp_per_level := 50.0
@export var attack_damage := 25.0
@export var ad_per_level := 3.0
@export var attack_range := 1.6
@export var radius := 0.5
@export var sight_radius := 6.0
## Added to the owner's base move speed.
@export var move_speed_bonus := 0.3

@export_group("Copied from the owner")
## Share of the owner's bonus attack damage (from items and the like) added
## to the pet's attack damage.
@export var bonus_ad_ratio := 0.35
## Share of the owner's ability power added to the pet's attack damage.
@export var ap_ratio := 0.25
## Share of the owner's armor and energy resist the pet gets.
@export var resist_ratio := 0.6
## Extra health as a multiple (0.2 = +20%); talents raise it.
@export var hp_mult := 0.0

@export_group("Leash and behavior")
## Farther than this from the owner, the pet drops its target and runs back.
@export var leash_range := 12.0
## It stops running back once this close.
@export var return_range := 4.0
## Farther than this (a recall or teleport), it warps to the owner's side.
@export var warp_range := 20.0
## It trails this far behind the owner when idle.
@export var heel_distance := 1.5
## It guards the owner against an enemy Voyager who hit them this recently
## and is this close to the pet.
@export var guard_window := 2.0
@export var guard_range := 6.0
## It joins the owner's attacks for this long after the owner's last one.
@export var assist_window := 3.0

@export_group("Death and rewards")
## Seconds before a dead pet rebuilds at its owner's side.
@export var respawn_time := 24.0
## Gold for the champion who kills it (no XP, not a Voyager kill).
@export var gold_value := 60
## Share of the damage towers deal to it (talents lower it).
@export var tower_damage_mult := 0.5
