extends AudioStreamPlayer

signal beat(index: int, strike: bool)
const RATE = 24000
const N = 9000 # eighth notes at 80 BPM
const STEP = float(N)/RATE
const PERIOD = STEP*8
var pattern := 73
var layers := [[],[]]
const NOTES = [55.0,82.407,110.0,130.813,73.416,110.0,98.0,82.407]
var cursor := -1
var phase := 0.0
var lift := 0.0
var latency := 0.0
var clock := -1.0
var loops := 0
var previous := 0.0
var diagnostics := false
var started := false
var max_late := 0.0
var skipped := 0

func hit(i:int) -> bool:
	return (pattern & (1 << posmod(i,8))) != 0

func metal(t:float) -> float:
	return 0.20*exp(-19*t)*(sin(TAU*377*t)+0.7*sin(TAU*913*t)+0.45*sin(TAU*1491*t))+0.22*exp(-28*t)*sin(TAU*(122*t+1.1*(1-exp(-65*t))))

func _ready():
	playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	for i in 8:
		var dry := PackedByteArray()
		var wet := PackedByteArray()
		dry.resize(N*2)
		wet.resize(N*2)
		for j in N:
			var t := float(j)/RATE
			var a: float = TAU*NOTES[i]*t
			var bass := (sin(a)+0.28*sin(2*a))*exp(-7*t)*minf(1,t*120)
			var bell := sin(4*a+0.8*sin(6*a))*exp(-10*t)*minf(1,t*240)
			var sample := 0.22*bass+0.085*bell
			# One mechanical click per opening, mixed before playback.
			if i==3 or i==7:
				sample += 0.16*exp(-65*t)*sin(TAU*1720*t+2.2*sin(TAU*1283*t))
			var gain := 30000*minf(1,(N-j)/180.0)
			dry.encode_s16(j*2,int(sample*gain))
			wet.encode_s16(j*2,int(clampf(sample+metal(t),-1,1)*gain))
		layers[0].append(dry)
		layers[1].append(wet)
	change(0)

func change(mask:int,pair:int=0):
	pattern = mask
	var pcm := PackedByteArray()
	for i in 8:
		var block:PackedByteArray = layers[int(hit(i))][i].duplicate()
		for ram in 2:
			if pair & (1<<posmod(i-ram*2,8)):
				for j in 4500:
					var t := float(j)/RATE
					var pulse := 8300*exp(-23*t)*sin(TAU*((185+ram*101)*t+0.9*sin(440*t)))
					block.encode_s16(j*2,clampi(block.decode_s16(j*2)+int(pulse),-32767,32767))
		pcm.append_array(block)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = pcm
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = N*8
	stop()
	stream = wav
	cursor = -1
	phase = 0
	loops = 0
	previous = 0
	clock = -1
	lift = 0
	if started:
		play()

func resume_music():
	if started and not stream_paused:
		return
	latency = AudioServer.get_output_latency()
	if not started:
		started = true
		play()
	else:
		stream_paused = false

func tick():
	if started and not stream_paused:
		sample_clock(get_playback_position(), AudioServer.get_time_since_last_mix()-latency)

func sample_clock(position:float, correction:float):
	if previous-position > PERIOD/2:
		loops += 1
	previous = position
	var now := loops*PERIOD + position + correction
	if now < 0 or now <= clock:
		return
	clock = now
	var next := floori(clock/STEP)
	phase = clock/STEP-next
	if next != cursor:
		skipped += maxi(0,next-cursor-1)
		cursor = next
		max_late = maxf(max_late,phase*STEP)
		beat.emit(cursor,hit(cursor))
		if diagnostics:
			print("clock=",clock," step=",cursor%8+1," hit=",hit(cursor)," late_ms=",phase*STEP*1000)
	# Maximum extension at the audio transient. Pre-roll on the preceding step.
	lift = 0.0
	if hit(cursor):
		lift = 1.0-smoothstep(0.13,0.78,phase)
	elif hit(cursor+1):
		lift = smoothstep(0.72,1.0,phase)
