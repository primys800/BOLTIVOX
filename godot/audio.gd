extends Node
class_name BoltAudio
const RATE=22050
var music: AudioStreamPlayer
var fx: AudioStreamPlayer
var streams: Dictionary={}
var settings: Dictionary={}

func setup():
	music=AudioStreamPlayer.new()
	fx=AudioStreamPlayer.new()
	add_child(music)
	add_child(fx)
	var tones: Dictionary={"tap":[500.0,780.0],"metal":[1120.0,1800.0],"wood":[240.0,360.0],"glass":[1570.0,2200.0],"ice":[1650.0,920.0],"letter":[650.0,980.0],"word":[523.25,659.25,783.99],"coin":[880.0,1318.5],"booster":[392.0,587.3,784.0],"win":[523.25,659.25,783.99,1046.5],"lose":[440.0,330.0,220.0],"chest":[392.0,523.25,659.25,783.99]}
	for key in tones:
		streams[key]=synth(tones[key],0.11 if key!="win" else 0.19,false)
	music.stream=synth([261.63,329.63,392.0,329.63,293.66,349.23,440.0,349.23,246.94,293.66,392.0,293.66,261.63,329.63,392.0,523.25],0.48,true)
	music.play()

# Original synthesized audio: gentle decaying harmonics; no third-party samples.
func synth(notes: Array, duration: float, loop: bool) -> AudioStreamWAV:
	var bytes:=PackedByteArray()
	var samples:=int(RATE*duration)
	bytes.resize(samples*notes.size()*2)
	for note in range(notes.size()):
		var freq: float=notes[note]
		for i in range(samples):
			var t:=float(i)/RATE
			var env:=minf(1.0,t/0.012)*pow(maxf(0.0,1.0-t/duration),2.2)
			var waveform:=sin(TAU*freq*t)+0.21*sin(TAU*freq*2.0*t)+0.07*sin(TAU*freq*3.0*t)
			var amplitude:=0.12 if loop else 0.34
			bytes.encode_s16((note*samples+i)*2,int(clampf(waveform*env*amplitude,-1.0,1.0)*32767.0))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=RATE
	stream.stereo=false
	stream.data=bytes
	if loop:
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin=0
		stream.loop_end=samples*notes.size()
	return stream

func configure(values: Dictionary):
	settings=values.duplicate()
	var mv:=float(settings.get("music",60))/100.0
	var sv:=float(settings.get("sfx",80))/100.0
	music.volume_db=linear_to_db(maxf(0.001,mv))
	fx.volume_db=linear_to_db(maxf(0.001,sv))
	music.stream_paused=mv==0.0

func effect(key: String):
	if int(settings.get("sfx",80))<=0 or not streams.has(key):return
	fx.stream=streams[key]
	fx.play()

func haptic(danger: bool=false):
	if bool(settings.get("vibration",true)) and OS.has_feature("android"):
		Input.vibrate_handheld(65 if danger else 18)
