class_name RiverSection
extends Node3D
## Holds all exported wave, speed, lighting, fog, and water parameters for one river section.
## Editable in the Xogot Inspector so Marco can tune any section live.

@export var section_index: int = 1
@export var section_name: String = "Sunny Meadow"
@export var start_distance: float = 0.0
@export var end_distance: float = 115.0

@export_group("Sailing & Waves")
@export var sail_speed_mps: float = 3.0
@export_range(0.0, 2.0, 0.05) var wave_scale: float = 1.0
@export var roll_wave_amp_deg: float = 1.5
@export var roll_wave_freq_hz: float = 0.30
@export var pitch_wave_amp_deg: float = 1.0
@export var pitch_wave_freq_hz: float = 0.25
@export var heave_wave_amp_m: float = 0.04

@export_group("Events")
@export var rapid_hit_count: int = 0
@export var rapid_hit_interval_s: float = 4.5
@export var swell_count: int = 0

@export_group("Lighting & Atmosphere")
@export var sun_rotation_deg: Vector3 = Vector3(-48.0, 32.0, 0.0)
@export var sun_color: Color = Color("#FFF7E4")
@export var sun_energy: float = 1.35
@export var sky_top_color: Color = Color("#4CA8F5")
@export var sky_horizon_color: Color = Color("#B8E6FF")
@export var ambient_color: Color = Color("#8FD4FF")
@export var ambient_energy: float = 0.95
@export var fog_color: Color = Color("#B6E2F5")
@export var fog_begin: float = 65.0
@export var fog_end: float = 175.0

@export_group("Water Style")
@export var water_shallow_color: Color = Color("#5FD6D2")
@export var water_deep_color: Color = Color("#2AA8B8")
@export var water_flow_speed: float = 0.55
@export var water_foam_amount: float = 0.28
