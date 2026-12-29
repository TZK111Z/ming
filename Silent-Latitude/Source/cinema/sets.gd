extends RefCounted
## Side stages with their own Blender animated assemblies, lighting and lenses.
const Lesson=preload("res://assets/worklight/worklight.gd")
const Calving=preload("res://assets/calving/calving.gd")
const Convoyer=preload("res://assets/convoyer/convoyer.gd")
const Sounding=preload("res://assets/sounding/sounding.gd")
const Wheelhouse=preload("res://assets/wheelhouse/wheelhouse.gd")
var r
var stage
var take:=[""]
var tag:=""

func prepare(reel)->void:
	r=reel
	tag=r.clip
	match tag:
		"lesson":
			r.duration=44.
			r.blackout=.657
			r.tail=.559
			stage=Lesson.new()
			r.music="score_across"
			take=["school","third","thumb","dazzle","bow","silver","crank","left","align","twist","pupil","offer","mine","surrender","both"]
			r.cues([1.40,7.75,14.12,22.45,29.71,37.10],"leah_lesson_")
			r.fx_chain([[.149,"clicker",-12.,.743],[.641,"link_low",-14.,1.32],
				[4.182,"relay",-12.,1.35],[4.512,"relay",-13.,1.182],[6.24,"clicker",-8.5,1.192],
				[7.618,"boot_4",-16.,.846],[11.137,"boot_7",-19.,.917],[12.064,"jangle",-19.,.818],
				[15.932,"bolt",-15.,1.34],[17.571,"boot_1",-17.,1.123],[17.949,"hinge",-16.,1.464],
				[20.911,"clicker",-12.,1.645],[24.595,"clicker",-12.,1.617],[24.68,"link",-18.,1.153],
				[27.013,"creak",-21.,1.178],[30.75,"tap_1",-20.,.692],[31.04,"tap_2",-21.,.713],
				[35.208,"boot_8",-17.,.956],[36.382,"bolt",-17.,1.391],[37.314,"tap_9",-16.,.532],
				[38.173,"tap_10",-16.,.551],[39.091,"jangle",-16.,1.239],[41.464,"boot_3",-17.,1.23],
				[42.752,"boot_4",-18.,.821],[43.557,"clicker",-15.,1.1]])
			var shifts:=[18.324,18.742,19.223,20.19,22.883,23.822]
			for j in shifts.size():
				r.fx(shifts[j],"plate",-16. if j<5 else -13.,1.026+sin(j*2.4)*.111)
				r.fx(shifts[j]+.106,"bolt",-15.,1.411+.065*j)
		"lift":
			r.duration=33.5
			r.blackout=.841
			r.tail=.494
			stage=Calving.new()
			take=["north","lead","face","wave","buoy","lee","searchlight","astern"]
			r.fx_chain([[.071,"gale",-10.,.784],[1.835,"spray",-12.,.68],[4.151,"creak",-13.,.69],
				[5.792,"plate",-9.,.521],[5.889,"surge",-7.,1.377],[6.283,"spray",-10.,1.447],
				[7.192,"creak",-5.,.528],[7.943,"gate_off",-13.,.497],[8.116,"plate",-11.,.787],
				[9.461,"creak",-6.,.714],[10.594,"surge",-7.,.634],[11.252,"spray",-8.,.532],
				[11.8125,"bolt",-5.,.517],[11.945,"plate",-8.,.539],[12.,"surge",-3.,.721],
				[12.296,"spray",-6.,.774],[13.318,"gale",-10.,.848],[14.457,"spray",-8.,.631],
				[15.734,"surge",-8.,1.193],[16.833,"plate",-5.,.739],[16.925,"jangle",-6.,.776],
				[17.331,"creak",-10.,1.21],[17.893,"surge",-10.,.886],[18.039,"jangle",-12.,.992],
				[19.521,"gale",-11.,.733],[21.714,"spray",-14.,.971],[24.875,"link_low",-14.,.627],
				[25.311,"relay",-7.,.916],[25.406,"gate_on",-12.,1.19],[26.764,"ignition",-7.,.654],
				[27.095,"surge",-10.,.777],[28.981,"spray",-10.,.719],[31.207,"creak",-11.,.679]])
		"footage":
			r.duration=26.4
			r.blackout=.547
			r.tail=.421
			stage=Convoyer.new()
			take=["overview","counter","shoes","row","badge","reader","last","halt","holt","turn","button","exit","trolley","track","stern"]
			r.fx_chain([[.041,"relay",-10.,.72],[.28,"link_low",-17.,1.28],[.965,"creak",-15.,.848],
				[2.447,"plate",-14.,.636],[3.108,"hinge",-16.,.825],[5.184,"jangle",-20.,.766],
				[7.913,"creak",-14.,.711],[10.388,"gate_off",-11.,1.277],[10.619,"plate",-9.,1.178],
				[10.807,"jangle",-13.,.816],[11.114,"link",-12.,.857],[12.229,"bolt",-19.,.676],
				[14.739,"boot_5",-13.,1.027],[15.119,"boot_0",-11.,1.083],[15.766,"boot_7",-9.,.958],
				[16.504,"boot_1",-12.,1.103],[17.566,"clicker",-6.,1.047],[17.639,"relay",-12.,1.225],
				[17.854,"gate_on",-8.,.789],[18.701,"creak",-12.,.981],[19.415,"plate",-8.,.959],
				[19.84,"ignition",-16.,1.142],[20.12,"jangle",-11.,1.04],[21.913,"creak",-13.,.644],
				[24.286,"bolt",-13.,.715],[25.976,"link_low",-16.,1.24],[26.11,"relay",-11.,.953]])
			for i in 6:
				var tap:=3.4+i*1.2
				r.fx(tap,"link",-10.,1.491)
				r.fx(tap+.094,"bolt",-15.9,1.+.139*sin(i*3.17))
				r.fx(tap+.611,"boot_"+str(i+5),-20.,.639)
			for i in 7:
				r.fx(20.37+.761*i,"boot_"+str(i),-19.-i*.5,.643-.072*sin(i*.77))
		"splash":
			r.duration=28.5
			r.blackout=.863
			r.tail=.0
			stage=Sounding.new()
			take=["hull","pin","hook","propeller","beams","light","jelly","dive","cockpit"]
			r.fx_chain([[.321,"spray",-12.,.596],[1.296,"surge",-8.,.552],[2.176,"plate",-15.,.764],
				[3.495,"creak",-14.,.616],[3.696,"bolt",-6.,.972],[3.807,"relay",-13.,.695],
				[4.385,"plate",-7.,.78],[4.516,"jangle",-12.,.579],[4.88,"gate_on",-13.,.67],
				[5.241,"surge",-6.,1.293],[5.594,"spray",-5.,1.19],[6.737,"creak",-12.,.542],
				[7.798,"ignition",-8.,.645],[8.693,"spray",-14.,.713],[9.113,"surge",-8.,.882],
				[10.251,"relay",-7.,.829],[10.306,"link",-14.,.684],[11.177,"plate",-15.,.547],
				[12.343,"spray",-12.,.734],[14.286,"surge",-9.,.621],[16.127,"creak",-15.,.713],
				[18.238,"link_low",-19.,.953],[19.472,"surge",-16.,.688],[21.527,"ignition",-13.,.613],
				[22.193,"spray",-11.,.617],[23.439,"surge",-10.,.732],[25.695,"clicker",-9.,.893],
				[25.949,"link",-12.,1.018],[26.772,"link_low",-12.,.928],[27.121,"plate",-17.,.562]])
		"pilot":
			r.duration=24.
			r.blackout=.685
			r.tail=.524
			stage=Wheelhouse.new()
			take=["shore","circuit","walk","chart","inlet","key","offer","exchange","grip","helm","wheel","throttle","headway"]
			r.fx_chain([[.196,"link_low",-12.,.877],[.889,"clicker",-6.,1.038],[.957,"gate_off",-14.,1.752],
				[1.533,"hinge",-15.,1.183],[1.942,"boot_2",-10.,.867],[2.384,"boot_0",-12.,1.032],
				[2.901,"boot_8",-12.,.917],[3.526,"boot_3",-11.,.976],[4.164,"boot_5",-9.,.941],
				[4.647,"boot_7",-13.,1.086],[5.263,"boot_1",-12.,.954],[5.731,"boot_2",-14.,.931],
				[6.29,"tap_2",-13.,.811],[6.83,"tap_0",-14.,.716],[7.71,"tap_3",-14.,.768],
				[8.449,"gale",-12.,.714],[9.687,"creak",-17.,1.242],[10.697,"jangle",-7.,1.266],
				[11.595,"boot_6",-12.,.867],[12.522,"boot_11",-13.,1.023],[13.172,"tap_0",-10.,1.052],
				[13.521,"jangle",-10.,1.368],[14.151,"tap_1",-12.,.884],[15.245,"boot_1",-11.,.832],
				[15.965,"boot_7",-11.,1.184],[16.822,"jangle",-13.,1.068],[17.11,"bolt",-13.,1.243],
				[17.435,"tap_4",-10.,1.056],[17.99,"clicker",-5.,.927],[18.083,"relay",-9.,.689],
				[18.286,"ignition",-7.,.776],[19.665,"tap_1",-13.,.786],[20.648,"hinge",-12.,1.137],
				[20.942,"plate",-17.,.722],[21.978,"gate_on",-17.,.591],[22.55,"bolt",-8.,.811],
				[22.663,"surge",-7.,.827],[23.116,"spray",-8.,.687]])
	if stage:
		r.add_child(stage)
		r.substage(stage)
		stage.setup()

func sample(t:float)->void:
	stage.pose(t)
	stage.apply_camera(r.lens,t,r.quality)
	var index:int=stage.shot_at(t)
	r.cut(index,tag+" "+str(take[index]))
	match tag:
		"lesson":
			r.chip(.41,4.972,"收放间","B–06   /   LOG   03","实训留影    ·    莉娅与费恩",.479)
		"lift":
			r.chip(.807,4.017,"背风航线","NORTH    /    418 M","红隼号    ·    靠泊前",.505)
			r.note(7.322,10.816,"〔 冰层深处传来断裂声 〕")
			r.chip(20.125,24.637,"北向航道中断","NORTH    /    CLOSED","备用航道    ·    沿右侧红绿标灯驶入",.67)
			r.note(27.175,29.537,"〔 双机启动 〕")
		"footage":
			r.titles.station_trace="archive"
			r.titles.trace_phase=t
			r.titles.stamp=clampf((1.-r.titles.film_black)*.93,.0,1.)
			r.note(3.771,6.783,"〔 读卡器发出短促的提示音 〕")
		"splash":
			r.chip(.603,3.172,"近岸暗礁","H–42   /   08 M","遥控潜器    ·    水下机位",.417)
			r.note(3.823,5.331,"〔 吊具解锁 〕")
			r.chip(14.632,18.027,"进入透光层","04    /    潜航","在冰层下寻找声标",.551)
		"pilot":
			r.chip(.271,3.87,"避风锚地","红隼号    /    驾驶室","前往北面作业区",.394)
			r.note(17.929,19.695,"〔 引擎重新启动 〕")

func cleanup()->void:
	if stage:stage.visible=false
