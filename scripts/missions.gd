class_name Missions
extends Mission
## Cốt truyện 7 chương và đua đêm (chuyển từ story.js).

const ENDINGS := ["Ánh Sáng", "Chuyến Xe Đêm", "Ngai Rồng"]
const LIST := [
	{"id": "m1", "chapter": 1, "title": "Ngày Trở Về", "at": Vector2(-163.8, 4), "reward": 1000000},
	{"id": "m2", "chapter": 2, "title": "Xóm Chài Không Bán", "at": Vector2(-136, 150), "reward": 2000000},
	{"id": "m3", "chapter": 3, "title": "Cánh Én Đêm Mưa", "at": Vector2(62, 101), "reward": 3000000},
	{"id": "m4", "chapter": 4, "title": "Vua Đường Đêm", "at": Vector2(-62, 24), "reward": 4000000},
	{"id": "m5", "chapter": 5, "title": "Chuyến Xe Tiền", "at": Vector2(-62, 24), "reward": 8000000},
	{"id": "m6", "chapter": 6, "title": "Đại Úy Vũ", "at": Vector2(62, 101), "reward": 6000000},
	{"id": "m7", "chapter": 7, "title": "Đêm Rồng Gãy Cánh", "at": Vector2(0, -40), "reward": 30000000},
]
const SIDE_RACE := {"id": "race_night", "chapter": 0, "title": "Đua Đêm Bến Đông", "reward": 1500000}

func play(id: String) -> void:
	await step_tick
	await call(id)
	finished = true

func V(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)

# ================= CHƯƠNG 1 =================
func m1() -> void:
	g.world.set_time(17.7)
	var k := s.as_char("khai", -163.8, 4, PI / 2)
	var bike := s.car("scooter", -159.9, 12, 0, "#e0232f")
	await cine([
		{"time": 17.7, "from": V(120, 80, 345), "to": V(52, 52, 268), "look": V(0, 18, 40), "look_to": V(0, 34, -70), "who": "DẪN CHUYỆN", "text": "Vịnh Rồng. Thành phố cảng mà đèn không bao giờ tắt.", "dur": 6.0, "title": ["MỘT CÂU CHUYỆN Ở", "Vịnh Rồng"], "fov": 55.0},
		{"from": V(78, 34, -18), "to": V(50, 78, -52), "look": V(0, 60, -124), "look_to": V(0, 96, -124), "who": "DẪN CHUYỆN", "text": "Năm năm qua, tập đoàn Hắc Long mua gần hết nơi này: bến cảng, đội an ninh, cả những người lẽ ra phải ngăn họ lại.", "fade": true},
		{"time": 18.1, "from": V(-92, 20, 180), "to": V(-108, 11, 166), "look": V(-132, 4, 120), "who": "DẪN CHUYỆN", "text": "Chỉ còn một xóm nghèo ven vịnh là chưa chịu bán. Xóm Chài.", "fade": true},
		{"from": V(-153, 2.6, 10), "to": V(-158, 2, 7), "look": V(-163.8, 1.4, 4), "who": "KHẢI", "text": "Năm năm. Mùi biển vẫn y như cũ.", "fade": true},
		s.say(k, "KHẢI", "Tùng hứa lo cho má. Để coi nó giữ lời được tới đâu.", 0.4),
	])
	title(1, "Ngày Trở Về")
	await until(func(): return g.hero.vehicle != null, "Đến chiếc xe máy đỏ rồi bấm LÊN XE", bike)
	g.hud.toast("Lái: cần xoay bên trái, nút GA bên phải")
	await reach(-62, 24, 8, "Chạy đến quán hủ tiếu của Cô Sáu ở Chợ Đêm")
	g.exit_vehicle(true)
	if not bike.dead:
		bike.place(-55, 27, -PI / 2)
	s.place(k, -66.2, 17, PI)
	var sau := s.actor("sau", -65.8, 13.6, 0)
	await cine([
		{"time": 18.6, "from": V(-50, 5, 30), "to": V(-57, 2.9, 21), "look": V(-62, 1.7, 13), "who": "CÔ SÁU", "text": "Trời đất ơi, thằng Cáo! Ốm nhách vậy con. Ngồi xuống, cô múc tô hủ tiếu.", "fade": true},
		s.say(k, "KHẢI", "Má con sao rồi cô?", 0.55),
		s.say(sau, "CÔ SÁU", "Má mày còn cứng đầu lắm. Nhưng Hắc Long gửi giấy cưỡng chế Xóm Chài rồi. Tụi nó tới ngay trong tuần này.", -0.4),
		s.say(k, "KHẢI", "Còn Tùng?", -0.6),
		s.say(sau, "CÔ SÁU", "Tùng Bạc giờ mặc vest, đi xe hơi, ngồi bên phải ông Lã Quyền. Đừng tin nó nữa con.", 0.3),
		{"from": V(-66, 2.2, 22), "to": V(-70, 9, 36), "look": V(-62, 2.4, 13), "who": "KHẢI", "text": "Con đâu có tin. Con tới đòi."},
	])

# ================= CHƯƠNG 2 =================
func m2() -> void:
	g.world.set_time(19.0)
	var k := s.as_char("khai", -62, 27, PI)
	var bike := s.car("scooter", -57, 28, -PI / 2, "#e0232f")
	var sau := s.actor("sau", -62, 23.4, 0)
	await cine([
		s.say(sau, "CÔ SÁU", "Cáo! Tụi nó kéo tới Xóm Chài rồi. Má mày đang đứng chặn trước cửa đó!", 0.5, {"fade": true}),
		s.say(k, "KHẢI", "Con tới liền.", -0.5),
	])
	sau.remove()
	title(2, "Xóm Chài Không Bán")
	var boss := s.foe(-124, 118, {"look": "ho", "hp": 110.0, "sight": 0.0, "weapon": "fists", "heading": 0.0, "hold": true})
	var thugs := []
	for at in [[-129, 123], [-120, 122], [-127, 129], [-119, 127]]:
		thugs.append(s.foe(at[0], at[1], {"hp": 44.0, "sight": 0.0, "dmg": 6.0, "heading": 0.0}))
	await reach(-124, 126, 17, "Về Xóm Chài ngay")
	g.exit_vehicle(true)
	if not bike.dead:
		bike.place(-132, 150, PI / 2)
	s.place(k, -124, 134.5, PI)
	g.yaw = PI
	await cine([
		{"time": 19.3, "from": V(-113, 7, 139), "to": V(-118, 3.4, 133), "look": V(-124, 1.6, 120), "who": "HỔ MẬP", "text": "Hạn chót là tối nay nghe bà con! Ký vô, lãnh tiền, dọn đi. Không ký thì anh em dọn giùm.", "fade": true},
		s.say(k, "KHẢI", "Nhà này không bán.", 0.4),
		s.say(boss, "HỔ MẬP", "Ủa, thằng tù mới ra hả? Anh em, cho nó một bài.", -0.4),
	])
	boss.invuln = true
	boss.team = "cast"
	s.place(boss, -124, 108, 0)
	for a in thugs:
		a.ai.alert = true
		a.ai.sight = 30.0
	await kill(thugs, "Đánh gục tay chân Hắc Long")
	var guns := []
	for at in [[-124, 110], [-128, 108.5], [-120, 108.5]]:
		guns.append(s.foe(at[0], at[1], {"hp": 52.0, "sight": 0.0, "weapon": "pistol", "acc": 0.22, "dmg": 5.0, "rate": 1.9, "heading": 0.0}))
	var linh := s.place(g.chars.linh, -123, 138, PI)
	linh.set_weapon("pistol")
	linh.aim_t = 30.0
	s.place(k, -125.4, 131, PI)
	await cine([
		{"from": V(-117, 2.4, 117), "to": V(-120, 2, 115), "look": V(-124, 1.6, 108), "who": "HỔ MẬP", "text": "Được lắm. Lấy đồ nghề ra đây!", "fade": true},
		{"from": V(-118, 3, 143), "to": V(-121, 2.1, 141), "look": V(-124, 1.6, 130), "who": "LINH", "text": "Anh tính lấy nắm đấm đỡ đạn hả? Chụp!", "sfx": "whoosh"},
	])
	linh.aim_t = 0.0
	s.arm("khai", {"pistol": 96})
	k.set_weapon("pistol")
	g.hud.toast("Bạn nhận được Súng lục K9 · giữ nút BẮN")
	for a in guns:
		a.ai.alert = true
		a.ai.sight = 40.0
	linh.set_meta("cd", 2.0)
	s.allies.append(linh)
	await kill(guns, "Hạ đám có súng")
	s.allies = []
	s.place(k, -125, 126, PI / 2)
	s.place(linh, -122.4, 126, -PI / 2)
	await cine([
		s.say(k, "KHẢI", "Cô là ai?", 0.45, {"fade": true}),
		s.say(linh, "LINH", "Linh. Giang hồ gọi là Én. Anh tôi mất tích khi đang giữ quyển sổ đen của Lã Quyền.", -0.45),
		s.say(k, "KHẢI", "Sổ đen?", 0.3),
		s.say(linh, "LINH", "Tiền hối lộ, tên quan chức, tên đội an ninh. Sổ ra ánh sáng là Hắc Long sập. Tôi cần một tay lái. Anh cần tiền giữ xóm.", -0.3),
		s.say(k, "KHẢI", "Cô bắn được đó.", 0.6),
		s.say(linh, "LINH", "Biết.", -0.6),
		{"from": V(-110, 4, 142), "to": V(-104, 18, 158), "look": V(-124, 2, 124), "who": "DẪN CHUYỆN", "text": "Một tay lái vừa ra tù. Một cô gái đi tìm anh. Hắc Long chưa biết mình sắp gặp rắc rối."},
	])

# ================= CHƯƠNG 3 =================
func m3() -> void:
	g.world.set_time(22.2)
	g.world.set_rain(true)
	var l := s.as_char("linh", 62, 101.6, PI)
	s.arm("linh", {"pistol": 150})
	l.set_weapon("pistol")
	s.car("scooter", 58, 98, -PI / 2, "#10916b")
	await cine([
		{"from": V(94, 34, 62), "to": V(76, 9, 86), "look": V(62, 6, 112), "who": "DẪN CHUYỆN", "text": "Đêm đó trời đổ mưa. Cảng số 4 chưa bao giờ đông lính gác đến vậy.", "fade": true},
		s.say(l, "LINH", "Cảng số 4 có một máy chủ ngầm. Nếu anh Phong để lại dấu vết, nó nằm trong đó.", 0.4),
		s.say(l, "KHẢI", "(Bộ đàm) Tôi nghe rõ. Cần gì cứ hú.", -0.7),
		s.say(l, "LINH", "Cần anh đừng nói cái giọng đó.", 0.2),
	])
	title(3, "Cánh Én Đêm Mưa")
	await reach(186, 92, 10, "Chạy đến Bến Cảng số 4 ở phía đông")
	for q in [[176, 57, "pistol"], [197, 61, "pistol"], [187, 54, "smg"], [199, 77, "pistol"], [173, 76, "fists"]]:
		s.foe(q[0], q[1], {"weapon": q[2], "hp": 46.0, "sight": 15.0, "acc": 0.24, "dmg": 3.0 if q[2] == "smg" else (8.0 if q[2] == "fists" else 5.0)})
	g.hud.toast("Lính gác phát hiện bạn khi đến gần. Nút KỸ NĂNG làm chậm thời gian.")
	await interact(187, 66, "Tìm máy chủ có đèn xanh và đứng cạnh nó để sao chép", 7, "Đang sao chép dữ liệu")
	await cine([
		{"from": V(192, 7, 80), "to": V(187, 13, 92), "look": V(187, 1, 64), "who": "LINH", "text": "Xong rồi... Chết. Báo động.", "sfx": "whoosh"},
	])
	g.security.set_level(2)
	await lose_heat()
	g.exit_vehicle(true)
	var me := s.place(g.hero, 8, -82, PI)
	g.yaw = PI
	await cine([
		{"from": V(11.4, 2.3, -85.6), "to": V(10.2, 2.05, -84.6), "look": s.head(me), "who": "LINH", "text": "Camera tầng bốn mươi của tháp... Anh Phong. Anh ấy còn sống.", "fade": true, "fov": 42.0},
		{"from": V(9.6, 2.2, -78.6), "to": V(9.2, 2.4, -77.4), "look": V(7.4, 1.8, -83), "look_to": V(2, 40, -124), "who": "KHẢI", "text": "(Bộ đàm) Vậy mình leo lên đó đón ảnh về."},
		{"from": V(14, 3.5, -76), "to": V(19, 9, -66), "look": V(8, 1.5, -82), "who": "LINH", "text": "Cần thẻ VIP của Quyền. Tối thứ bảy Tùng Bạc mở giải đua cho đám nhà giàu. Giải nhất là tấm thẻ đó."},
		{"from": V(48, 70, -30), "to": V(30, 92, -66), "look": V(0, 90, -124), "who": "KHẢI", "text": "(Bộ đàm) Tùng... Được. Tối thứ bảy tôi đua.", "fade": true},
	])
	s.give("linh", "smg", 150)
	g.hud.toast("Linh nhận được Tiểu liên Ong Vàng")

# ================= CHƯƠNG 4 =================
func m4() -> void:
	g.world.set_time(20.4)
	var k := s.as_char("khai", -110.5, 217, PI / 2)
	var mine := s.car("sport", -115, 220.6, PI / 2, "#ff5a1f")
	var rival := s.car("sport", -115, 213.4, PI / 2, "#00b5d8")
	var tung := s.actor("tung", -107, 217, -PI / 2)
	if not s.retry:
		await cine([
			{"from": V(-92, 9, 236), "to": V(-100, 3, 227), "look": V(-113, 1.2, 217), "who": "DẪN CHUYỆN", "text": "Đường biển, chín giờ tối. Cả đám nhà giàu Vịnh Rồng đều đặt cửa cho Tùng Bạc.", "fade": true},
			s.say(tung, "TÙNG BẠC", "Cáo! Ra tù mà không báo anh em một tiếng?", 0.45),
			s.say(k, "KHẢI", "Anh em? Năm năm mày không gửi nổi một gói mì.", -0.45),
			s.say(tung, "TÙNG BẠC", "Thắng tao đi rồi nói chuyện. Thẻ VIP của chủ tịch dành cho đứa về nhất.", 0.25),
			s.say(k, "KHẢI", "Mày vẫn khoái lấy đồ người khác ra cá.", -0.25),
		])
	tung.remove()
	g.enter_vehicle(mine, true)
	g.yaw = PI / 2
	g.snap_camera()
	title(4, "Vua Đường Đêm")
	var route := [Vector2(-31, 217), Vector2(93, 217), Vector2(93, 93), Vector2(155, 93), Vector2(155, -31), Vector2(31, -31), Vector2(31, -155), Vector2(-93, -155), Vector2(-93, -31), Vector2(-155, -31), Vector2(-155, 155), Vector2(-93, 155), Vector2(-93, 217), Vector2(-31, 217)]
	var won := await race(route, rival, 34)
	if not won:
		await lose("Tùng Bạc về đích trước. Thử lại nhé!")
	g.sound.sfx("win")
	await wait(1.2)
	g.exit_vehicle(true)
	mine.place(-37, 220.6, PI / 2)
	rival.place(-25, 213.4, PI / 2)
	s.place(k, -32.6, 217, PI / 2)
	var t2 := s.actor("tung", -29.6, 217, -PI / 2)
	await cine([
		s.say(t2, "TÙNG BẠC", "...Mày chạy còn điên hơn hồi xưa.", 0.45, {"fade": true}),
		s.say(t2, "TÙNG BẠC", "Nghe tao, Cáo. Đừng leo lên tháp đó. Có chuyện trên đó mày không muốn biết đâu.", 0.2),
		s.say(k, "KHẢI", "Chuyện đầu tiên tao muốn biết: đêm đó sao mày bỏ chạy.", -0.45),
		s.say(t2, "TÙNG BẠC", "...Cầm thẻ đi.", 0.6),
		{"from": V(-20, 3, 228), "to": V(-10, 12, 240), "look": V(-32, 1.5, 217), "who": "DẪN CHUYỆN", "text": "Tùng không trả lời. Nhưng tay nó run khi đưa tấm thẻ."},
	])

# ================= CHƯƠNG 5 =================
func m5() -> void:
	g.world.set_time(16.2)
	var k := s.as_char("khai", -62, 27, PI)
	s.car("sport", -55, 34.5, PI / 2, "#ff5a1f")
	var sau := s.actor("sau", -62, 23.4, 0)
	s.arm("khai", {"pistol": 120})
	await cine([
		s.say(sau, "CÔ SÁU", "Tiền mua đứt Xóm Chài nằm trong xe bọc thép của Hắc Long. Chiều nay nó chạy ngang khu trung tâm.", 0.45, {"fade": true}),
		s.say(k, "KHẢI", "Tiền của xóm thì phải về lại xóm.", -0.45),
		s.say(sau, "CÔ SÁU", "Cẩn thận, có xe hộ tống. Lấy được thì chở thẳng về gara Chú Tư.", 0.2),
	])
	sau.remove()
	title(5, "Chuyến Xe Tiền")
	var truck := s.car("truck", -52, -151.5, PI / 2)
	var route := [Vector2(93, -155), Vector2(93, -31), Vector2(-93, -31), Vector2(-93, -155)]
	var escorts := [s.car("sedan", -66, -151.5, PI / 2, "#4a5568"), s.car("sedan", -80, -151.5, PI / 2, "#4a5568")]
	for i in 2:
		escorts[i].driver = "npc"
		escorts[i].cd = 2.0 + i
	var mood := {"angry": false}
	var escort := func(dt: float, gap: float):
		if truck.hp < truck.spec.hp - 20.0 or gap < 14.0:
			mood.angry = true
		var p := g.player_pos()
		for i in 2:
			var c = escorts[i]
			if not is_instance_valid(c) or c.removed or c.dead or c.driver != "npc":
				continue
			var d: float = c.pos().distance_to(p)
			if mood.angry:
				c.drive_to(p.x, p.y, 6.0 if d < 9.0 else 26.0, dt)
			else:
				c.drive_to(truck.x - sin(truck.heading) * (10 + i * 8), truck.z - cos(truck.heading) * (10 + i * 8), 14.0, dt)
			c.cd -= dt
			if mood.angry and c.cd <= 0.0 and d < 30.0 and g.world.ray(V(c.x, 1.5, c.z), V(p.x, 1.5, p.y)) >= 1.0:
				c.cd = randf_range(1.3, 2.2)
				g.combat.enemy_shot(c.x, c.y, c.z, atan2(p.x - c.x, p.y - c.z), 0.22, 4.0)
	await chase(truck, route, {"speed": 11.0, "stop_at": 0.62, "text": "Ép xe tiền dừng lại: tông mạnh hoặc bắn vào nó", "bar": "Sức bền xe tiền", "tick": escort})
	truck.hp = truck.spec.hp * 0.75
	var side := Vector2(-cos(truck.heading), sin(truck.heading))
	s.foe(truck.x + side.x * 2.6, truck.z + side.y * 2.6, {"weapon": "pistol", "hp": 50.0, "alert": true, "acc": 0.2, "dmg": 5.0})
	s.foe(truck.x - side.x * 2.6, truck.z - side.y * 2.6, {"weapon": "shotgun", "hp": 50.0, "alert": true, "acc": 0.2, "dmg": 9.0})
	obj("Xe đã dừng! Lên xe tiền")
	while g.hero.vehicle != truck:
		var dt: float = await step_tick
		g.marker = {"p": truck.pos()}
		escort.call(dt, 0.0)
		if truck.dead:
			await lose("Xe tiền nổ tung, tiền cháy sạch")
	g.sound.sfx("money")
	g.hud.toast("Đã chiếm xe tiền!", true)
	var bay := g.spray_at()
	obj("Chở xe tiền về gara Sơn Xe Chú Tư")
	while true:
		var dt: float = await step_tick
		g.marker = {"p": bay}
		escort.call(dt, 0.0)
		g.hud.progress("Sức bền xe tiền", truck.hp / truck.spec.hp)
		if truck.dead:
			await lose("Xe tiền nổ tung, tiền cháy sạch")
		if g.hero.vehicle == truck and truck.pos().distance_to(bay) < 7.0:
			break
	g.hud.progress("", 0.0)
	g.marker = null
	obj("")
	g.security.clear(true)
	g.exit_vehicle(true)
	for c in escorts:
		if is_instance_valid(c):
			c.remove()
	for a in s.foes:
		if is_instance_valid(a):
			a.remove()
	truck.place(bay.x + 1, bay.y, PI / 2)
	s.place(k, bay.x - 6, bay.y + 3.4, PI * 0.75)
	var tu := s.actor("tu", bay.x - 3.6, bay.y + 1.4, -PI * 0.3)
	await cine([
		{"from": V(bay.x - 17, 5, bay.y + 11), "to": V(bay.x - 12, 3, bay.y + 8), "look": V(bay.x - 2, 1.5, bay.y), "who": "CHÚ TƯ", "text": "Trời đất, cả một núi tiền! Để chú sơn nó thành xe bán kem, đố ai nhận ra.", "fade": true},
		s.say(k, "KHẢI", "Chia cho xóm trước. Phần còn lại lo đêm khai trương.", -0.35),
		s.say(tu, "CHÚ TƯ", "Chú biếu mày khẩu Hoa Cải của ổng hồi xưa. Đừng làm trầy.", 0.35),
	])
	s.give("khai", "shotgun", 36)
	g.hud.toast("Khải nhận được Hoa Cải 12 ly")

# ================= CHƯƠNG 6 =================
func m6() -> void:
	g.world.set_time(19.5)
	var k := s.as_char("khai", 148.6, -100, 0)
	var mine := s.car("sport", 151.6, -104, 0, "#ff5a1f")
	var vcar := s.car("luxury", 151.6, -62, 0, "#0d0f16")
	var vu := s.actor("vu", 160, -60, -PI / 2)
	var mate := s.actor("sec", 162.6, -58.5, -PI / 2)
	s.arm("khai", {"pistol": 150})
	await cine([
		s.say(vu, "ĐẠI ÚY VŨ", "Chủ tịch muốn con bé đó im miệng. Đêm khai trương, dọn sạch Xóm Chài luôn.", 0.45, {"fade": true}),
		s.say(k, "LINH", "(Bộ đàm) Khải, hắn giữ sơ đồ an ninh của tháp. Đừng để hắn thoát.", 0.5),
		s.say(k, "KHẢI", "Hắn không thoát được đâu.", -0.35),
	])
	vu.remove()
	mate.remove()
	g.enter_vehicle(mine, true)
	g.yaw = 0.0
	g.snap_camera()
	title(6, "Đại Úy Vũ")
	var route := [Vector2(155, 31), Vector2(31, 31), Vector2(31, -93), Vector2(-93, -93), Vector2(-93, 93), Vector2(31, 93), Vector2(31, -31), Vector2(155, -31)]
	await chase(vcar, route, {"speed": 24.0, "stop_at": 0.4, "text": "Đuổi theo và đập hỏng xe Đại úy Vũ (tông hoặc bắn)", "bar": "Xe của Vũ", "lose": 180.0})
	var side := Vector2(-cos(vcar.heading), sin(vcar.heading))
	var fwd := Vector2(sin(vcar.heading), cos(vcar.heading))
	var guards := []
	for q in [[2.8, 0.0], [-2.8, 0.0], [2.8, -2.4]]:
		var at: Vector2 = vcar.pos() + side * q[0] + fwd * q[1]
		guards.append(s.foe(at.x, at.y, {"look": "sec", "weapon": "smg", "hp": 55.0, "alert": true, "acc": 0.2, "dmg": 3.0}))
	await kill(guards, "Hạ vệ sĩ của Vũ")
	g.exit_vehicle(true)
	var b := vcar.pos() - fwd * 6.0
	s.place(k, b.x, b.y, vcar.heading)
	var v2 := s.actor("vu", b.x + fwd.x * 2.6, b.y + fwd.y * 2.6, vcar.heading + PI)
	await cine([
		s.say(v2, "ĐẠI ÚY VŨ", "Tụi bây tưởng Quyền giữ hết hả? Chìa khóa tầng bốn mươi nằm trong tay thằng Tùng!", 0.45, {"fade": true}),
		s.say(k, "KHẢI", "Tùng...", -0.4),
		s.say(k, "LINH", "(Bộ đàm) Đêm mai, đêm khai trương tháp. Mọi thứ kết thúc ở đó.", 0.2),
		{"from": V(60, 30, -20), "to": V(34, 74, -60), "look": V(0, 80, -124), "who": "DẪN CHUYỆN", "text": "Còn một đêm. Một tòa tháp. Một món nợ năm năm.", "fade": true},
	])
	s.give("khai", "rifle", 120)
	g.hud.toast("Khải nhận được súng Rồng Lửa AR")

# ================= CHƯƠNG 7 =================
func m7() -> void:
	g.world.set_time(22.6)
	g.world.set_rain(true)
	var k := s.as_char("khai", -1.2, -41, PI)
	var linh := s.place(g.chars.linh, 1.4, -41.4, PI)
	s.arm("khai", {"pistol": 160, "smg": 220, "shotgun": 30, "rifle": 120})
	s.arm("linh", {"pistol": 160, "smg": 260})
	k.armor = 100.0
	k.set_weapon("smg")
	await cine([
		{"from": V(86, 24, 6), "to": V(56, 62, -22), "look": V(0, 72, -124), "look_to": V(0, 108, -124), "who": "DẪN CHUYỆN", "text": "Đêm khai trương Tháp Hắc Long. Pháo hoa cho khách quý, dùi cui cho người nghèo.", "fade": true, "run": func(): s.fw = 9.0, "dur": 6.5},
		s.say(k, "KHẢI", "Én nè, lỡ có chuyện gì...", 0.45),
		s.say(linh, "LINH", "Đừng nói mấy câu đó trước giờ làm.", -0.45),
		s.say(k, "KHẢI", "Vậy nói câu này: cô bắn giùm cái.", 0.3),
		s.say(linh, "LINH", "Cái đó thì được.", -0.3),
	])
	title(7, "Đêm Rồng Gãy Cánh")
	linh.set_weapon("smg")
	linh.set_meta("cd", 1.5)
	s.allies.append(linh)
	s.place(linh, 6, -46, PI)
	var front := []
	for q in [[-13, -93, "pistol"], [13, -96, "smg"], [-26, -91, "pistol"], [25, -89, "shotgun"], [1, -101, "pistol"]]:
		front.append(s.foe(q[0], q[1], {"look": "sec", "weapon": q[2], "hp": 55.0, "sight": 36.0, "acc": 0.2, "dmg": 3.0 if q[2] == "smg" else (9.0 if q[2] == "shotgun" else 5.0)}))
	await kill(front, "Phá vòng an ninh trước tháp")
	s.allies = []
	await cine([
		s.say(linh, "LINH", "Cửa tháp ăn điện từ ba trạm quanh đây. Để tôi cắt.", 0.4, {"fade": true}),
	])
	s.as_char("linh", 16, -93, -PI / 2)
	g.hero.armor = 100.0
	g.hero.set_weapon("smg")
	s.place(g.chars.khai, -3, -104, 0)
	var stations := [Vector2(-36.4, -124), Vector2(36.4, -124), Vector2(0, -151)]
	for i in 3:
		var at: Vector2 = stations[i]
		s.prop(at.x, at.y + (-1.2 if i == 2 else 0.0))
		var dz := 0.0 if i == 2 else 1.0
		var dx := 1.0 if i == 2 else 0.0
		s.foe(at.x + dx * 8, at.y + dz * 8, {"look": "sec", "weapon": "pistol", "hp": 50.0, "sight": 24.0, "acc": 0.2, "dmg": 5.0})
		s.foe(at.x - dx * 8, at.y - dz * 8, {"look": "sec", "weapon": "smg" if i > 0 else "pistol", "hp": 50.0, "sight": 24.0, "acc": 0.18, "dmg": 3.0 if i > 0 else 5.0})
		await interact(at.x, at.y + (0.4 if i == 2 else 1.4), "Cắt điện trạm %d/3" % (i + 1), 4, "Đang cắt điện")
		g.hud.toast("Trạm %d đã tắt" % (i + 1))
		if i == 0:
			g.security.set_level(3)
	g.security.clear(true)
	g.security.reset()
	for a in s.foes:
		if is_instance_valid(a):
			a.remove()
	s.foes = []
	s.as_char("khai", -0.6, -104.5, 0)
	g.hero.armor = 100.0
	g.hero.set_weapon("shotgun")
	var door := s.place(g.chars.linh, 2.4, -107.6, -0.72)
	door.set_weapon("fists")
	await cine([
		{"from": V(30, 14, -80), "to": V(14, 5, -92), "look": V(0, 3, -109), "who": "DẪN CHUYỆN", "text": "Ba trạm điện tắt ngấm. Chỉ còn một cánh cửa giữa họ và đỉnh tháp.", "fade": true},
		s.say(k, "KHẢI", "Én, cửa mở chưa?", -0.35),
		s.say(door, "LINH", "Cho tôi bốn mươi giây. Giữ sảnh!", 0.35),
	])
	s.place(door, 2.4, -108, PI)
	g.no_heat = true
	var t := 40.0
	var wave := 0
	var next := 0.0
	var attackers := []
	obj("Giữ sảnh tháp cho Én mở cửa")
	while t > 0.0:
		var dt: float = await step_tick
		t -= dt
		next -= dt
		g.hud.timer("GIỮ SẢNH %ds" % ceili(maxf(0.0, t)))
		if next <= 0.0 and t > 6.0 and attackers.filter(func(a): return is_instance_valid(a) and not a.removed and not a.dead).size() < 6:
			next = 9.0
			var pts: Array = [[[-42, -93], [42, -93], [0, -80]], [[-38, -96], [-32, -89], [30, -84]], [[38, -96], [32, -89], [-30, -84]], [[-44, -92], [44, -92], [4, -82]]][wave % 4]
			for i in pts.size():
				var heavy := wave > 1 and i == 0
				var o := {"weapon": "smg" if heavy else ("fists" if i == 2 else "pistol"), "hp": 45.0, "alert": true, "acc": 0.18, "dmg": 3.0 if heavy else (9.0 if i == 2 else 5.0)}
				if i == 0:
					o["look"] = "sec"
				attackers.append(s.foe(pts[i][0], pts[i][1], o))
			wave += 1
		g.marker = null
	g.hud.timer("")
	obj("")
	g.sound.sfx("win")
	for a in s.foes:
		if is_instance_valid(a):
			a.remove()
	s.foes = []
	g.world.set_rain(false)
	# ---- tầng thượng ----
	var R := 104.0
	s.as_char("khai", -2.6, -117.5, PI)
	s.place(k, -2.6, -117.5, PI, R)
	s.place(linh, -0.3, -116.8, PI, R)
	var quyen := s.actor("quyen", 0, -128, 0, R)
	var tung := s.actor("tung", 4.2, -124, -PI * 0.32, R)
	var phong := s.actor("phong", -5.2, -129, PI * 0.18, R)
	var draw_gun := func():
		tung.set_weapon("pistol")
		tung.face_to(k.p)
		tung.aim_t = 60.0
	await cine([
		{"time": 23.4, "from": V(52, 126, -62), "to": V(18, 110, -102), "look": V(0, 105, -124), "who": "DẪN CHUYỆN", "text": "Tầng thượng. Cả Vịnh Rồng nằm dưới chân.", "fade": true, "run": func(): s.fw = 6.0, "dur": 5.0},
		s.say(quyen, "LÃ QUYỀN", "Năm năm trước, một thằng nhóc nhận tội thay bạn. Đêm nay nó leo lên tận đây để nhận thêm?", 0.35),
		s.say(k, "KHẢI", "Tao leo lên để trả lại.", 0.35),
		s.say(quyen, "LÃ QUYỀN", "Tùng. Xử nó đi. Như mày đã xử đời nó.", -0.3),
		{"from": V(-7, 106.2, -114), "to": V(-5.4, 105.9, -115.4), "look": V(4.2, 105.6, -124), "who": "DẪN CHUYỆN", "text": "Tùng Bạc rút súng. Nòng súng chĩa thẳng vào Khải.", "run": draw_gun, "sfx": "hood"},
		s.say(tung, "TÙNG BẠC", "Không. Đêm nay tới lượt tao trả nợ.", 0.6, {"run": func(): tung.face_to(quyen.p)}),
		s.say(tung, "TÙNG BẠC", "Đêm đó tao bỏ chạy, vì tao mà bị bắt thì không còn ai giữ được mạng anh của con nhỏ này.", -0.5),
		s.say(linh, "LINH", "Anh Phong!", -0.6),
		s.say(phong, "PHONG", "Én. Em tới trễ năm năm đó.", 0.25),
		s.say(k, "KHẢI", "Mày nín thinh năm năm trời?", -0.35),
		s.say(tung, "TÙNG BẠC", "Giữ được một mạng người, mất một thằng bạn. Tao tính là lỗ.", 0.3),
		s.say(quyen, "LÃ QUYỀN", "Sổ đen nằm trong tay tụi bây thì sao? Tiền của tao mua được cả đài truyền hình.", 0.15),
		{"from": V(6, 107.6, -106), "to": V(3, 106.8, -110), "look": V(-1, 105.6, -124), "who": "DẪN CHUYỆN", "text": "Quyển sổ đang ở trong tay Khải."},
	])
	var pick := await choice("Kết thúc là của bạn", "Sổ đen và tiền đều nằm trong tay Khải. Bạn chọn gì?", ["Phát sổ đen cho cả thành phố · Công lý", "Ôm tiền, đưa Phong đi trong đêm · Tự do", "Ngồi vào ghế của Lã Quyền · Quyền lực"])
	s.ending = pick
	await cine([
		{"time": 23.8, "from": V(40, 8, -60), "to": V(20, 4, -78), "look": V(0, 4, -100), "who": "DẪN CHUYỆN", "text": "Còi hụ vang khắp khu trung tâm. Lính của Quyền đang kéo tới.", "sfx": "whoosh", "fade": true},
	])
	for a in s.cast:
		if is_instance_valid(a):
			a.remove()
	s.cast = []
	s.as_char("khai", -4, -86, PI / 2)
	g.chars.linh.hidden = true
	g.chars.linh.visible = false
	var car := s.car("sport", 0, -89.4, PI / 2, "#ffd60a")
	car.hp = 320.0
	g.enter_vehicle(car, true)
	g.yaw = PI / 2
	g.snap_camera()
	g.no_heat = false
	g.security.set_level(4)
	g.security.locked = true
	await reach(20, 236, 11, "Phá vòng vây! Chạy ra cầu cảng ở bãi biển phía nam")
	g.security.reset()
	g.exit_vehicle(true)
	car.place(4, 240, PI / 2)
	var a := s.place(k, 18.9, 291, 0)
	var b := s.place(g.chars.linh, 21.2, 291, 0)
	if pick == 0:
		await cine([
			{"time": 6.4, "from": V(20, 4.2, 272), "to": V(20, 2.6, 283), "look": V(20, 2, 330), "who": "DẪN CHUYỆN", "text": "Bảy giờ sáng, cả Vịnh Rồng mở điện thoại đọc cùng một quyển sổ.", "fade": true, "dur": 6.0},
			{"from": V(60, 40, -40), "to": V(40, 70, -60), "look": V(0, 80, -124), "who": "DẪN CHUYỆN", "text": "Lã Quyền bị còng tay ngay sảnh tòa tháp của chính mình. Xóm Chài không mất một viên gạch.", "fade": true},
			s.say(b, "LINH", "Giờ làm gì, tay lái?", -0.5, {"fade": true}),
			s.say(a, "KHẢI", "Ăn hủ tiếu.", 0.5),
			{"from": V(24, 3, 284), "to": V(44, 30, 230), "look": V(20, 1.6, 291), "look_to": V(0, 20, 80), "who": "DẪN CHUYỆN", "text": "KẾT THÚC: ÁNH SÁNG.", "dur": 6.0},
		])
	elif pick == 1:
		await cine([
			{"time": 1.2, "from": V(28, 3, 283), "to": V(24, 2.4, 286), "look": V(20, 1.6, 291), "who": "LINH", "text": "Đừng nhìn lại.", "fade": true},
			s.say(a, "KHẢI", "Cô đang nhìn lại kìa.", 0.5),
			{"from": V(20, 8, 300), "to": V(20, 46, 370), "look": V(0, 30, 40), "who": "DẪN CHUYỆN", "text": "Ba người và ba trăm tỷ biến mất trước khi trời sáng. Hôm sau, Cô Sáu nhận được một thùng tiền không đề tên.", "dur": 7.0},
			{"from": V(40, 112, -80), "to": V(26, 116, -96), "look": V(0, 105, -124), "who": "DẪN CHUYỆN", "text": "KẾT THÚC: CHUYẾN XE ĐÊM. Tòa tháp vẫn sáng đèn, nhưng trên đỉnh không còn ai.", "fade": true, "dur": 6.5},
		])
	else:
		s.place(k, 0, -115, 0, R)
		s.place(linh, 0.4, -105, 0)
		await cine([
			s.say(linh, "LINH", "Anh vừa biến thành đúng thứ mình leo lên để hạ.", 0.4, {"time": 18.8, "fade": true}),
			s.say(k, "KHẢI", "Phải có người giữ cái thành phố này.", 0.3),
			{"from": V(8, 108, -98), "to": V(22, 120, -72), "look": V(0, 105.6, -116), "who": "DẪN CHUYỆN", "text": "Vịnh Rồng có ông chủ mới. Đèn vẫn sáng suốt đêm.", "dur": 6.0},
			{"from": V(60, 50, 30), "to": V(90, 90, 90), "look": V(0, 60, -124), "who": "DẪN CHUYỆN", "text": "KẾT THÚC: NGAI RỒNG. Chỉ là không ai dám ngủ.", "fade": true, "dur": 6.5},
		])
	s.place(k, 20, 250, PI)
	g.yaw = PI
	g.world.set_time(7.0 if pick == 0 else 20.5)

# ================= ĐUA ĐÊM =================
func race_night() -> void:
	s.as_char(g.cur, 151.5, 200, PI)
	var mine := s.car("sport", 151.5, 200, PI, "#ffd60a")
	var rival := s.car("sport", 158.5, 200, PI, "#e0115f")
	g.enter_vehicle(mine, true)
	g.yaw = PI
	g.snap_camera()
	var route := [Vector2(155, 93), Vector2(93, 93), Vector2(93, -31), Vector2(31, -31), Vector2(31, 93), Vector2(31, 155), Vector2(93, 155), Vector2(93, 217), Vector2(155, 217), Vector2(155, 184)]
	var won := await race(route, rival, 31.0 + minf(4.0, g.race_wins))
	if not won:
		await lose("Thua sát nút. Đua lại nha!")
