extends SceneTree
## Derive planted transitions and a raised-muzzle howl from the approved art.
const SRC := "res://assets/art/wolves026/"
const W:=210
const H:=128
const PAIRS := [[0,1],[1,2],[2,0],[3,4],[4,3],[5,6]]
const FILLS := [2,2,2,3,2,2]

func _initialize() -> void:
	for coat in ["black","white"]:
		var base := Image.load_from_file(SRC+"wolf_"+coat+".png")
		base.convert(Image.FORMAT_RGBA8)
		var frames: Array[Image] = []
		for i in range(7):
			frames.append(base.get_region(Rect2i(i*W,0,W,H)))
		for k in range(PAIRS.size()):
			var pair: Array = PAIRS[k]
			for j in range(1,int(FILLS[k])+1):
				var a := float(j)/float(int(FILLS[k])+1)
				frames.append(_blend(frames[pair[0]],frames[pair[1]],a, k))
		for i in range(5):
			frames.append(_howl(frames[0],float(i+1)/5.0))
		const COLS := 8
		var atlas := Image.create_empty(COLS*W,ceili(float(frames.size())/COLS)*H,false,Image.FORMAT_RGBA8)
		for j in range(frames.size()):
			atlas.blit_rect(frames[j],Rect2i(0,0,W,H),Vector2i((j%COLS)*W,int(float(j)/COLS)*H))
		if atlas.save_png(SRC+"wolf_"+coat+"_028.png") != OK:
			quit(1)
			return
	quit()

func _blend(a: Image,b: Image,f: float,k: int) -> Image:
	var out := Image.create_empty(W,H,false,Image.FORMAT_RGBA8)
	var moving := k<3
	var lift := sin(f*PI)*(2.0 if moving else 3.8)
	for y in range(H):
		for x in range(W):
			var foot := smoothstep(68.0,112.0,float(y))
			var tail := smoothstep(108.0,185.0,float(x))
			var sweep := (1.0+foot*3.0+tail*1.4)*(1.0 if k%2==0 else -1.0)
			var pa := Vector2i(clampi(roundi(float(x)+f*sweep),0,W-1),clampi(roundi(y+lift*(1.0-foot*0.83)),0,H-1))
			var pb := Vector2i(clampi(roundi(float(x)-(1.0-f)*sweep),0,W-1),clampi(roundi(y+lift*(1.0-foot*0.83)),0,H-1))
			var c1 := a.get_pixelv(pa)
			var c2 := b.get_pixelv(pb)
			var aa := c1.a*(1.0-f)
			var ab := c2.a*f
			var coverage := aa+ab
			if coverage>0.001:
				var c := (c1*aa+c2*ab)*(1.0/coverage)
				c.a = coverage
				out.set_pixel(x,y,c)
	return out

func _howl(a: Image,f: float) -> Image:
	var out := Image.create_empty(W,H,false,Image.FORMAT_RGBA8)
	for y in range(H):
		for x in range(W):
			var front := smoothstep(133.0,192.0,float(x))
			var top := 1.0-smoothstep(58.0,112.0,float(y))
			var lift := 20.0*f*front*top
			var m := Vector2i(clampi(roundi(x+7.0*f*front*top),0,W-1),clampi(roundi(y+lift),0,H-1))
			out.set_pixel(x,y,a.get_pixelv(m))
	return out
