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

# All stems share a 72,000-sample loop and the transport's audio clock.
const PARTS = ["Бас","Бочка","Хэт","Импульс","Синтезатор"]
static var cached_tracks := []
static var cached_layers := []
var stems: Array[AudioStreamPlayer] = []
var stage := 0
var offset_ms := 0
var mix_level := 80
var pair_pattern := 0
var gains := [0.0,0.0,0.0,0.0,0.0]

func loop_wave(pcm:PackedByteArray)->AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = pcm
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = N*8
	return wav

func _ready():
	playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	if not cached_tracks.is_empty():
		layers = cached_layers
		install_stems()
		return
	var tracks := []
	for k in PARTS.size():
		var track := PackedByteArray()
		track.resize(16*N)
		tracks.append(track)
	var random := RandomNumberGenerator.new()
	random.seed = 870
	var prev_noise := 0.0
	for i in 8:
		var dry := PackedByteArray()
		var wet := PackedByteArray()
		dry.resize(N*2)
		wet.resize(N*2)
		for j in N:
			var t := float(j)/RATE
			var u := t+i*STEP
			var a: float = TAU*NOTES[i]*t
			var env := minf(1,t*150)*minf(1,(N-j)/260.0)
			var drone := 0.044*sin(TAU*55*u+0.45*sin(TAU*u/PERIOD))+0.019*sin(TAU*110*u)
			var sample := drone+0.035*exp(-48*t)*sin(TAU*1270*t)
			var bass := (sin(a)+0.32*sin(2*a)+0.17*sin(3*a))*exp(-5*t)*env
			var kick := sin(TAU*(46*t+1.6*(1-exp(-49*t))))*exp(-13*t) if i in [0,3,4,6] else 0.0
			var noise := random.randf_range(-1,1)
			var hat := (noise-prev_noise)*exp(-t*(32 if i%2 else 105))
			prev_noise = noise
			var pluck := sin(4*a+1.4*sin(6*a)*exp(-17*t))*exp(-10*t)*env
			var pad := (sin(TAU*220*u)+0.65*sin(TAU*330*u)+0.43*sin(TAU*523*u))*(0.6-0.4*cos(TAU*u/PERIOD))
			var at := (i*N+j)*2
			tracks[0].encode_s16(at,int(4380*bass))
			tracks[1].encode_s16(at,int(5650*kick))
			tracks[2].encode_s16(at,int(1690*hat))
			tracks[3].encode_s16(at,int(3400*pluck))
			tracks[4].encode_s16(at,int(1660*pad))
			dry.encode_s16(j*2,int(sample*23000))
			wet.encode_s16(j*2,int((sample+metal(t))*23000))
		layers[0].append(dry)
		layers[1].append(wet)
	cached_layers = layers
	for track in tracks:
		cached_tracks.append(loop_wave(track))
	install_stems()

func install_stems():
	for track in cached_tracks:
		var stem := AudioStreamPlayer.new()
		stem.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		stem.stream = track
		stem.volume_db = -80
		add_child(stem)
		stems.append(stem)
	change(0)

func arrange(next:int,dt:float):
	stage = clampi(next,0,stems.size())
	for i in stems.size():
		gains[i] = move_toward(gains[i],1.0 if i<stage else 0.0,dt/PERIOD)
		stems[i].volume_db = linear_to_db(maxf(0.0001,gains[i]*mix_level/100.0))

func freeze_audio():
	stream_paused = true
	for stem in stems:
		stem.stream_paused = true

func _exit_tree():
	stop()
	for stem in stems:
		stem.stop()

func begin():
	play()
	for stem in stems:
		stem.play()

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
	pair_pattern = pair
	stop()
	stream = loop_wave(pcm)
	cursor = -1
	phase = 0
	loops = 0
	previous = 0
	clock = -1
	lift = 0
	if started:
		begin()

func resume_music():
	if started and not stream_paused:
		return
	latency = AudioServer.get_output_latency()
	if not started:
		started = true
		begin()
	else:
		stream_paused = false
		for stem in stems:
			stem.stream_paused = false

func tick():
	if started and not stream_paused:
		sample_clock(get_playback_position(), AudioServer.get_time_since_last_mix()-latency-offset_ms/1000.0)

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
