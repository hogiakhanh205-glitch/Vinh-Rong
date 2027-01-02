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
		# Khải xách túi đi bộ về, đứng lại hít mùi biển
		{"from": V(-158.4, 1.85, 6.6), "to": V(-160.2, 1.65, 5.7), "look": V(-165.2, 1.25, 4.0), "look_to": V(-163.8, 1.4, 4.0), "who": "KHẢI", "text": "Năm năm. Mùi biển vẫn y như cũ.", "fade": true, "dur": 5.0, "talk": k, "do": [
			[0.0, k, "put", Vector2(-166.9, 4.0), PI / 2],
			[0.0, k, "prop", "L", "bag"],
			[0.0, k, "walk", Vector2(-163.8, 4.0), 1.15, PI / 2],
			[2.9, k, "act", "breathe", 1.9]]},
		s.say(k, "KHẢI", "Tùng hứa lo cho má. Để coi nó giữ lời được tới đâu.", 0.4, {"cam": "close", "do": [
			[1.7, k, "act", "fist", 1.8]]}),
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
		# Cô Sáu mừng rỡ chạy ra ôm
		{"time": 18.6, "from": V(-61.4, 2.5, 19.9), "to": V(-63.2, 2.0, 18.4), "look": V(-66.0, 1.3, 15.2), "look_to": V(-66.1, 1.4, 16.5), "who": "CÔ SÁU", "text": "Trời đất ơi, thằng Cáo! Ốm nhách vậy con. Ngồi xuống, cô múc tô hủ tiếu.", "fade": true, "dur": 6.6, "talk": sau, "do": [
			[0.0, sau, "act", "surprise", 1.1],
			[0.9, sau, "walk", Vector2(-66.15, 16.52), 1.7, k],
			[2.7, sau, "hug", k, 2.3],
			[5.2, sau, "step", Vector2(-66.1, 16.35), 0.8],
			[5.3, sau, "act", "reach", 1.3, k]]},
		s.say(k, "KHẢI", "Má con sao rồi cô?", 0.55, {"b": sau, "do": [
			[0.0, sau, "step", Vector2(-66.05, 15.95), 0.8]]}),
		s.say(sau, "CÔ SÁU", "Má mày còn cứng đầu lắm. Nhưng Hắc Long gửi giấy cưỡng chế Xóm Chài rồi. Tụi nó tới ngay trong tuần này.", -0.4, {"b": k, "do": [
			[0.1, sau, "nod", "shake"],
			[1.9, sau, "prop", "R", "paper"],
			[1.9, sau, "act", "show", 2.2],
			[4.3, sau, "hand", k, "paper"],
			[5.9, k, "act", "read"]]}),
		s.say(k, "KHẢI", "Còn Tùng?", -0.6, {"b": sau, "cam": "close", "do": [
			[0.0, k, "prop", "R", ""],
			[0.0, k, "act", "low", 1.4]]}),
		s.say(sau, "CÔ SÁU", "Tùng Bạc giờ mặc vest, đi xe hơi, ngồi bên phải ông Lã Quyền. Đừng tin nó nữa con.", 0.3, {"b": k, "do": [
			[0.0, sau, "act", "crossed", 1.6],
			[1.7, sau, "act", "wag", 2.2],
			[3.0, k, "nod", "down"],
			[4.0, sau, "nod", "shake"]]}),
		{"from": V(-64.6, 1.9, 22.6), "to": V(-67.6, 3.0, 26.5), "look": V(-66.2, 1.45, 17.6), "look_to": V(-65.6, 1.5, 16.0), "who": "KHẢI", "text": "Con đâu có tin. Con tới đòi.", "talk": k, "b": sau, "dur": 5.0, "do": [
			[0.0, k, "act", "palm", 1.3],
			[1.6, k, "walk", Vector2(-66.3, 19.8), 1.15]]},
	])

# ================= CHƯƠNG 2 =================
func m2() -> void:
	g.world.set_time(19.0)
	var k := s.as_char("khai", -62, 27, PI)
	var bike := s.car("scooter", -57, 28, -PI / 2, "#e0232f")
	var sau := s.actor("sau", -62, 23.4, 0)
	await cine([
		s.say(sau, "CÔ SÁU", "Cáo! Tụi nó kéo tới Xóm Chài rồi. Má mày đang đứng chặn trước cửa đó!", 0.5, {"fade": true, "b": k, "do": [
			[0.0, sau, "put", Vector2(-62, 20.6), 0.0],
			[0.0, sau, "walk", Vector2(-62, 25.6), 3.4, k],
			[1.6, sau, "act", "surprise", 1.1],
			[2.8, sau, "act", "point", 2.8, V(-124, 1.5, 120)]]}),
		s.say(k, "KHẢI", "Con tới liền.", -0.5, {"b": sau, "do": [
			[0.0, sau, "step", Vector2(-62, 26.35), 0.9],
			[0.5, k, "act", "reach", 0.9, sau],
			[1.5, k, "walk", Vector2(-58, 27.6), 4.5]]}),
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
	var charge := [[0.0, boss, "act", "laugh", 1.4], [1.6, boss, "prop", "R", ""], [1.6, boss, "act", "point", 2.4, k]]
	for n in thugs.size():
		var a: Actor = thugs[n]
		charge.append([1.8 + n * 0.15, a, "walk", a.p.move_toward(Vector2(-124, 131.4), 1.4), 1.3, k])
		charge.append([3.4, a, "act", "palm" if n % 2 == 0 else "crossed"])
	await cine([
		{"time": 19.3, "from": V(-117.4, 3.4, 127.6), "to": V(-120.8, 2.2, 123.4), "look": V(-124.2, 1.45, 119.2), "who": "HỔ MẬP", "text": "Hạn chót là tối nay nghe bà con! Ký vô, lãnh tiền, dọn đi. Không ký thì anh em dọn giùm.", "fade": true, "talk": boss, "do": [
			[0.0, boss, "prop", "R", "paper"],
			[0.0, boss, "act", "announce", 3.8],
			[0.0, boss, "walk", Vector2(-122.9, 118.8), 0.75, 0.0],
			[3.6, boss, "walk", Vector2(-125.3, 119.0), 0.9, 0.0],
			[0.0, thugs[0], "act", "crossed"],
			[0.0, thugs[1], "act", "palm"],
			[0.0, thugs[2], "act", "hips"],
			[0.0, thugs[3], "act", "crossed"]]},
		s.say(k, "KHẢI", "Nhà này không bán.", 0.4, {"b": boss, "do": [
			[0.0, k, "walk", Vector2(-124, 131.4), 1.3, boss],
			[2.0, k, "act", "crossed"]]}),
		s.say(boss, "HỔ MẬP", "Ủa, thằng tù mới ra hả? Anh em, cho nó một bài.", -0.4, {"b": k, "cam": "low", "do": charge}),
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
		{"from": V(-121.4, 2.3, 116.8), "to": V(-122.4, 1.95, 113.8), "look": V(-123.8, 1.5, 108.4), "who": "HỔ MẬP", "text": "Được lắm. Lấy đồ nghề ra đây!", "fade": true, "talk": boss, "do": [
			[0.0, boss, "act", "go", 1.4],
			[0.8, guns[0], "aim", true],
			[1.1, guns[1], "aim", true],
			[1.4, guns[2], "aim", true],
			[1.5, boss, "act", "pump", 1.8]]},
		# Linh ném súng, Khải chụp
		{"from": V(-119.8, 2.1, 134.6), "to": V(-120.9, 1.7, 133.2), "look": V(-124.5, 1.2, 131.9), "who": "LINH", "text": "Anh tính lấy nắm đấm đỡ đạn hả? Chụp!", "sfx": "whoosh", "talk": linh, "b": k, "dur": 4.6, "do": [
			[0.0, linh, "aim", false],
			[0.0, linh, "walk", Vector2(-123.7, 132.5), 2.3, k],
			[0.9, k, "face", linh],
			[2.0, linh, "holster"],
			[2.3, linh, "throw", k, "pistol"]]},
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
		s.say(k, "KHẢI", "Cô là ai?", 0.45, {"fade": true, "b": linh, "do": [
			[0.0, k, "holster"],
			[0.0, linh, "holster"],
			[0.0, k, "step", Vector2(-124.2, 126), 0.7]]}),
		s.say(linh, "LINH", "Linh. Giang hồ gọi là Én. Anh tôi mất tích khi đang giữ quyển sổ đen của Lã Quyền.", -0.45, {"b": k, "do": [
			[0.1, linh, "act", "self", 1.8],
			[3.4, linh, "nod", "down"],
			[3.4, linh, "act", "sad", 2.2]]}),
		s.say(k, "KHẢI", "Sổ đen?", 0.3, {"b": linh, "cam": "close", "do": [
			[0.0, k, "act", "think"]]}),
		s.say(linh, "LINH", "Tiền hối lộ, tên quan chức, tên đội an ninh. Sổ ra ánh sáng là Hắc Long sập. Tôi cần một tay lái. Anh cần tiền giữ xóm.", -0.3, {"b": k, "do": [
			[0.0, linh, "act", "count_fingers", 2.8],
			[3.0, linh, "act", "chop", 2.0],
			[3.6, k, "nod", "nod"],
			[5.3, linh, "act", "point", 1.4, k],
			[6.8, linh, "act", "self", 1.5]]}),
		s.say(k, "KHẢI", "Cô bắn được đó.", 0.6, {"b": linh, "do": [
			[0.0, k, "nod", "up"],
			[0.2, k, "act", "crossed"]]}),
		s.say(linh, "LINH", "Biết.", -0.6, {"b": k, "cam": "close", "do": [
			[0.0, linh, "act", "hips"],
			[0.3, linh, "nod", "up"]]}),
		# đập tay kiểu giang hồ
		{"from": V(-120.6, 1.75, 129.0), "to": V(-116.5, 6.5, 138.0), "look": V(-123.4, 1.3, 126), "look_to": V(-124, 1.4, 125), "who": "DẪN CHUYỆN", "text": "Một tay lái vừa ra tù. Một cô gái đi tìm anh. Hắc Long chưa biết mình sắp gặp rắc rối.", "dur": 7.5, "do": [
			[0.0, k, "act", ""],
			[0.0, linh, "act", ""],
			[0.0, k, "walk", Vector2(-123.62, 126), 0.8, linh],
			[0.0, linh, "walk", Vector2(-123.08, 126), 0.8, k],
			[0.8, k, "dap", linh, 2.4]]},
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
		{"from": V(90, 30, 80), "to": V(70, 6, 97), "look": V(62, 2, 102.5), "who": "DẪN CHUYỆN", "text": "Đêm đó trời đổ mưa. Cảng số 4 chưa bao giờ đông lính gác đến vậy.", "fade": true, "do": [
			[0.0, l, "act", "check_gun"]]},
		s.say(l, "LINH", "Cảng số 4 có một máy chủ ngầm. Nếu anh Phong để lại dấu vết, nó nằm trong đó.", 0.4, {"do": [
			[0.0, l, "act", "point", 2.6, V(186, 2, 60)],
			[2.8, l, "act", "check_gun", 3.0]]}),
		s.say(l, "KHẢI", "(Bộ đàm) Tôi nghe rõ. Cần gì cứ hú.", -0.7),
		s.say(l, "LINH", "Cần anh đừng nói cái giọng đó.", 0.2, {"dur": 5.0, "do": [
			[0.0, l, "radio", "radio_talk"],
			[1.9, l, "prop", "R", ""],
			[1.9, l, "act", ""],
			[2.0, l, "walk", Vector2(58.9, 98.4), 1.6]]}),
	])
	title(3, "Cánh Én Đêm Mưa")
	await reach(186, 92, 10, "Chạy đến Bến Cảng số 4 ở phía đông")
	for q in [[176, 57, "pistol"], [197, 61, "pistol"], [187, 54, "smg"], [199, 77, "pistol"], [173, 76, "fists"]]:
		s.foe(q[0], q[1], {"weapon": q[2], "hp": 46.0, "sight": 15.0, "acc": 0.24, "dmg": 3.0 if q[2] == "smg" else (8.0 if q[2] == "fists" else 5.0)})
	g.hud.toast("Lính gác phát hiện bạn khi đến gần. Nút KỸ NĂNG làm chậm thời gian.")
	await interact(187, 66, "Tìm máy chủ có đèn xanh và đứng cạnh nó để sao chép", 7, "Đang sao chép dữ liệu")
	await cine([
		{"cam": "med", "a": g.hero, "side": 0.9, "who": "LINH", "text": "Xong rồi... Chết. Báo động.", "sfx": "whoosh", "talk": g.hero, "dur": 4.6, "do": [
			[0.0, g.hero, "holster"],
			[0.0, g.hero, "face", Vector2(187, 66)],
			[0.0, g.hero, "act", "tinker", 1.3],
			[1.4, g.hero, "act", "recoil", 0.9],
			[2.4, g.hero, "act", "look_around", 2.1]]},
	])
	g.security.set_level(2)
	await lose_heat()
	g.exit_vehicle(true)
	var me := s.place(g.hero, 8, -82, PI)
	g.yaw = PI
	await cine([
		{"from": V(11.4, 2.3, -85.6), "to": V(10.2, 2.05, -84.6), "look": s.head(me), "who": "LINH", "text": "Camera tầng bốn mươi của tháp... Anh Phong. Anh ấy còn sống.", "fade": true, "fov": 42.0, "talk": me, "dur": 6.0, "do": [
			[0.0, me, "holster"],
			[0.0, me, "prop", "R", "phone"],
			[0.0, me, "act", "look_phone", 3.0],
			[3.0, me, "act", "gasp", 2.2]]},
		{"from": V(9.6, 2.2, -78.6), "to": V(9.2, 2.4, -77.4), "look": V(7.4, 1.8, -83), "look_to": V(2, 40, -124), "who": "KHẢI", "text": "(Bộ đàm) Vậy mình leo lên đó đón ảnh về.", "listen": me, "do": [
			[0.0, me, "radio"],
			[0.4, me, "face", Vector2(0, -124)],
			[1.6, me, "nod", "up"]]},
		{"from": V(12.2, 2.1, -77.4), "to": V(13.6, 3.0, -74.6), "look": V(9.0, 1.35, -81.4), "who": "LINH", "text": "Cần thẻ VIP của Quyền. Tối thứ bảy Tùng Bạc mở giải đua cho đám nhà giàu. Giải nhất là tấm thẻ đó.", "talk": me, "do": [
			[0.0, me, "radio", "radio_talk"],
			[0.2, me, "walk", Vector2(9.4, -80.2), 0.55]]},
		{"from": V(48, 70, -30), "to": V(30, 92, -66), "look": V(0, 90, -124), "who": "KHẢI", "text": "(Bộ đàm) Tùng... Được. Tối thứ bảy tôi đua.", "fade": true, "listen": me, "do": [
			[0.0, me, "radio"]]},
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
			{"from": V(-96, 5.5, 231), "to": V(-103.5, 2.5, 224.5), "look": V(-110, 1.2, 217), "who": "DẪN CHUYỆN", "text": "Đường biển, chín giờ tối. Cả đám nhà giàu Vịnh Rồng đều đặt cửa cho Tùng Bạc.", "fade": true, "do": [
				[0.0, tung, "act", "crossed"],
				[0.0, k, "put", Vector2(-112.8, 217), PI / 2],
				[0.3, k, "walk", Vector2(-109.2, 217), 1.1, tung]]},
			s.say(tung, "TÙNG BẠC", "Cáo! Ra tù mà không báo anh em một tiếng?", 0.45, {"b": k, "do": [
				[0.0, tung, "act", "open", 1.8],
				[0.3, tung, "step", Vector2(-107.7, 217), 0.7]]}),
			s.say(k, "KHẢI", "Anh em? Năm năm mày không gửi nổi một gói mì.", -0.45, {"b": tung, "do": [
				[0.0, k, "walk", Vector2(-108.3, 217), 1.3, tung],
				[1.5, k, "act", "shove", 0.8],
				[1.75, tung, "act", "recoil", 0.9],
				[1.75, tung, "step", Vector2(-106.9, 217), 3.0],
				[2.6, k, "act", "crossed"]]}),
			s.say(tung, "TÙNG BẠC", "Thắng tao đi rồi nói chuyện. Thẻ VIP của chủ tịch dành cho đứa về nhất.", 0.25, {"b": k, "do": [
				[0.0, tung, "act", "hips", 1.8],
				[1.9, tung, "prop", "R", "card"],
				[1.9, tung, "act", "show", 2.8]]}),
			s.say(k, "KHẢI", "Mày vẫn khoái lấy đồ người khác ra cá.", -0.25, {"b": tung, "dur": 4.8, "do": [
				[0.0, tung, "prop", "R", ""],
				[0.1, k, "act", "point", 1.7, tung],
				[2.1, k, "walk", Vector2(-113.2, 219.2), 1.7]]}),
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
		s.say(t2, "TÙNG BẠC", "...Mày chạy còn điên hơn hồi xưa.", 0.45, {"fade": true, "b": k, "do": [
			[0.0, k, "act", "hips"],
			[0.2, t2, "act", "clap", 1.7],
			[2.0, t2, "nod", "shake"]]}),
		s.say(t2, "TÙNG BẠC", "Nghe tao, Cáo. Đừng leo lên tháp đó. Có chuyện trên đó mày không muốn biết đâu.", 0.2, {"b": k, "do": [
			[0.0, t2, "walk", Vector2(-31.1, 217), 0.9, k],
			[1.7, t2, "act", "look_around", 1.4],
			[3.3, t2, "act", "self", 1.6]]}),
		s.say(k, "KHẢI", "Chuyện đầu tiên tao muốn biết: đêm đó sao mày bỏ chạy.", -0.45, {"b": t2, "do": [
			[0.0, k, "walk", Vector2(-32.05, 217), 0.8, t2],
			[0.9, k, "act", "point", 2.2, t2],
			[1.4, t2, "nod", "down"]]}),
		# đưa thẻ, tay run
		s.say(t2, "TÙNG BẠC", "...Cầm thẻ đi.", 0.6, {"b": k, "cam": "two", "dur": 4.0, "do": [
			[0.0, t2, "prop", "R", "card"],
			[0.0, t2, "act", "tremble", 1.2],
			[1.3, t2, "hand", k, "card"]]}),
		{"from": V(-30.3, 1.75, 219.8), "to": V(-24.5, 5.0, 229), "look": V(-31.6, 1.3, 217), "who": "DẪN CHUYỆN", "text": "Tùng không trả lời. Nhưng tay nó run khi đưa tấm thẻ.", "dur": 5.5, "do": [
			[0.0, k, "prop", "R", "card"],
			[0.0, k, "act", "look_phone"],
			[0.3, t2, "nod", "down"],
			[1.2, t2, "walk", Vector2(-25.4, 215.0), 1.3]]},
	])

# ================= CHƯƠNG 5 =================
func m5() -> void:
	g.world.set_time(16.2)
	var k := s.as_char("khai", -62, 27, PI)
	s.car("sport", -55, 34.5, PI / 2, "#ff5a1f")
	var sau := s.actor("sau", -62, 23.4, 0)
	s.arm("khai", {"pistol": 120})
	await cine([
		s.say(sau, "CÔ SÁU", "Tiền mua đứt Xóm Chài nằm trong xe bọc thép của Hắc Long. Chiều nay nó chạy ngang khu trung tâm.", 0.45, {"fade": true, "b": k, "do": [
			[0.0, k, "holster"],
			[0.0, sau, "put", Vector2(-62, 22.2), 0.0],
			[0.0, sau, "walk", Vector2(-62, 25.5), 1.3, k],
			[3.0, sau, "act", "open", 1.6],
			[4.8, sau, "face", Vector2(0, -124)],
			[5.0, sau, "act", "point", 2.2, V(0, 1.5, -124)]]}),
		s.say(k, "KHẢI", "Tiền của xóm thì phải về lại xóm.", -0.45, {"b": sau, "do": [
			[0.2, k, "act", "chest_thump", 1.4]]}),
		s.say(sau, "CÔ SÁU", "Cẩn thận, có xe hộ tống. Lấy được thì chở thẳng về gara Chú Tư.", 0.2, {"b": k, "do": [
			[0.0, sau, "step", Vector2(-62, 26.35), 0.9],
			[1.0, sau, "act", "reach", 1.5, k],
			[1.6, k, "nod", "nod"],
			[2.7, sau, "act", "wag", 1.6]]}),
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
		{"from": V(bay.x - 2.4, 2.5, bay.y + 7.4), "to": V(bay.x - 3.6, 2.1, bay.y + 5.9), "look": V(bay.x - 3.7, 1.25, bay.y + 1.4), "who": "CHÚ TƯ", "text": "Trời đất, cả một núi tiền! Để chú sơn nó thành xe bán kem, đố ai nhận ra.", "fade": true, "talk": tu, "dur": 6.4, "do": [
			[0.0, k, "act", "hips"],
			[0.0, tu, "walk", Vector2(bay.x - 2.9, bay.y + 0.75), 1.0, PI / 2],
			[0.9, tu, "act", "surprise", 1.5],
			[2.6, tu, "prop", "R", "money"],
			[2.6, tu, "face", k],
			[2.8, tu, "act", "show", 2.4]]},
		s.say(k, "KHẢI", "Chia cho xóm trước. Phần còn lại lo đêm khai trương.", -0.35, {"b": tu, "do": [
			[0.0, tu, "prop", "R", ""],
			[0.0, tu, "walk", Vector2(bay.x - 3.55, bay.y + 2.05), 1.2, k],
			[0.0, k, "walk", Vector2(bay.x - 4.45, bay.y + 2.4), 1.2, tu],
			[1.1, k, "act", "chop", 2.0]]}),
		s.say(tu, "CHÚ TƯ", "Chú biếu mày khẩu Hoa Cải của ổng hồi xưa. Đừng làm trầy.", 0.35, {"b": k, "do": [
			[0.0, tu, "prop", "R", "shotgun"],
			[0.0, tu, "act", "give2", 2.0],
			[2.0, tu, "hand", k, "shotgun"],
			[3.4, k, "act", "check_gun", 2.0],
			[3.8, tu, "act", "reach", 1.6, k]]}),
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
		s.say(vu, "ĐẠI ÚY VŨ", "Chủ tịch muốn con bé đó im miệng. Đêm khai trương, dọn sạch Xóm Chài luôn.", 0.45, {"fade": true, "b": mate, "cam": "low", "do": [
			[0.0, vu, "face", mate],
			[0.0, mate, "face", vu],
			[0.0, vu, "prop", "R", "cig"],
			[0.0, vu, "act", "smoke", 3.0],
			[0.0, k, "act", "crouch"],
			[3.2, vu, "prop", "R", ""],
			[3.2, vu, "act", "cut_throat", 1.8],
			[3.8, mate, "nod", "nod"]]}),
		s.say(k, "LINH", "(Bộ đàm) Khải, hắn giữ sơ đồ an ninh của tháp. Đừng để hắn thoát.", 0.5, {"cam": "full", "do": [
			[0.0, k, "face", vu],
			[0.1, k, "act", "crouch_radio"]]}),
		s.say(k, "KHẢI", "Hắn không thoát được đâu.", -0.35, {"cam": "full", "dur": 4.4, "do": [
			[0.0, k, "radio", "crouch_radio"],
			[0.8, vu, "walk", Vector2(153.4, -61.6), 1.3],
			[1.0, mate, "walk", Vector2(155.2, -60.4), 1.3],
			[1.7, k, "prop", "R", ""],
			[1.7, k, "act", ""],
			[1.8, k, "walk", Vector2(150.4, -103.2), 3.2]]}),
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
	var gy := g.world.ground_y(b.x, b.y)
	var aim := b + fwd * 1.9
	var c0 := b - fwd * 2.1 + side * 1.7
	var c1 := b - fwd * 1.6 + side * 1.5
	if g.world.ray(V(aim.x, gy + 1.0, aim.y), V(c0.x, gy + 1.9, c0.y)) < 1.0:
		c0 = b - fwd * 2.1 - side * 1.7
		c1 = b - fwd * 1.6 - side * 1.5
	await cine([
		s.say(v2, "ĐẠI ÚY VŨ", "Tụi bây tưởng Quyền giữ hết hả? Chìa khóa tầng bốn mươi nằm trong tay thằng Tùng!", 0.45, {"fade": true, "b": k, "from": V(c0.x, gy + 1.9, c0.y), "to": V(c1.x, gy + 1.8, c1.y), "look": V(aim.x, gy + 1.0, aim.y), "do": [
			[0.0, v2, "act", "kneel_up"],
			[0.0, k, "draw", "pistol"],
			[0.0, k, "aim", true]]}),
		s.say(k, "KHẢI", "Tùng...", -0.4, {"b": v2, "cam": "close", "do": [
			[0.2, k, "aim", false],
			[0.3, k, "nod", "down"],
			[0.3, v2, "act", "kneel"]]}),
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
		{"from": V(86, 24, 6), "to": V(56, 62, -22), "look": V(0, 72, -124), "look_to": V(0, 108, -124), "who": "DẪN CHUYỆN", "text": "Đêm khai trương Tháp Hắc Long. Pháo hoa cho khách quý, dùi cui cho người nghèo.", "fade": true, "run": func(): s.fw = 9.0, "dur": 6.5, "do": [
			[0.0, k, "holster"],
			[0.0, linh, "holster"],
			[0.0, k, "act", "look_up"],
			[0.0, linh, "act", "look_up"]]},
		s.say(k, "KHẢI", "Én nè, lỡ có chuyện gì...", 0.45, {"b": linh, "do": [
			[0.0, k, "act", ""],
			[0.0, linh, "act", ""],
			[0.0, linh, "walk", Vector2(-0.4, -41.05), 0.9, k],
			[0.0, k, "face", Vector2(-0.4, -41.05)],
			[0.9, k, "act", "low", 1.5]]}),
		s.say(linh, "LINH", "Đừng nói mấy câu đó trước giờ làm.", -0.45, {"b": k, "cam": "close", "do": [
			[0.2, linh, "act", "shush", 1.8, k]]}),
		s.say(k, "KHẢI", "Vậy nói câu này: cô bắn giùm cái.", 0.3, {"b": linh, "do": [
			[0.1, k, "act", "shrug", 1.8]]}),
		s.say(linh, "LINH", "Cái đó thì được.", -0.3, {"b": k, "cam": "two", "dur": 3.8, "do": [
			[0.0, linh, "nod", "nod"],
			[0.5, linh, "fistbump", k, 1.8]]}),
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
		s.say(linh, "LINH", "Cửa tháp ăn điện từ ba trạm quanh đây. Để tôi cắt.", 0.4, {"fade": true, "b": g.hero, "do": [
			[0.0, linh, "holster"],
			[0.3, linh, "act", "point", 1.7, V(-36.4, 1.5, -124)],
			[2.1, linh, "act", "point", 1.7, V(36.4, 1.5, -124)]]}),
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
		{"from": V(30, 14, -80), "to": V(14, 5, -92), "look": V(0, 3, -109), "who": "DẪN CHUYỆN", "text": "Ba trạm điện tắt ngấm. Chỉ còn một cánh cửa giữa họ và đỉnh tháp.", "fade": true, "do": [
			[0.0, door, "put", Vector2(2.4, -108.3), PI],
			[0.0, door, "act", "tinker"],
			[0.0, k, "holster"]]},
		s.say(k, "KHẢI", "Én, cửa mở chưa?", -0.35, {"b": door, "do": [
			[0.0, k, "face", door]]}),
		s.say(door, "LINH", "Cho tôi bốn mươi giây. Giữ sảnh!", 0.35, {"b": k, "do": [
			[0.0, door, "act", ""],
			[0.0, door, "face", k],
			[0.3, door, "act", "go", 1.4],
			[2.0, door, "face", PI],
			[2.0, door, "act", "tinker"]]}),
	])
	s.place(door, 2.4, -108, PI)
	door.act("tinker")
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
	door.calm()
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
		{"time": 23.4, "from": V(52, 126, -62), "to": V(18, 110, -102), "look": V(0, 105, -124), "who": "DẪN CHUYỆN", "text": "Tầng thượng. Cả Vịnh Rồng nằm dưới chân.", "fade": true, "run": func(): s.fw = 6.0, "dur": 5.0, "do": [
			[0.0, k, "holster"],
			[0.0, linh, "holster"],
			[0.0, k, "put", Vector2(-2.6, -112.4), PI],
			[0.0, linh, "put", Vector2(-0.3, -111.7), PI],
			[0.0, quyen, "put", Vector2(0, -128), PI],
			[0.0, quyen, "act", "back"],
			[0.0, tung, "act", "hips"],
			[0.0, phong, "act", "sad"],
			[0.8, k, "walk", Vector2(-2.6, -117.5), 1.4, quyen],
			[0.8, linh, "walk", Vector2(-0.3, -116.8), 1.4, quyen]]},
		s.say(quyen, "LÃ QUYỀN", "Năm năm trước, một thằng nhóc nhận tội thay bạn. Đêm nay nó leo lên tận đây để nhận thêm?", 0.35, {"b": k, "cam": "low", "do": [
			[0.8, quyen, "face", k],
			[1.2, quyen, "walk", Vector2(0, -125.6), 0.75, k],
			[4.4, quyen, "act", "wag", 2.4]]}),
		s.say(k, "KHẢI", "Tao leo lên để trả lại.", 0.35, {"b": quyen, "do": [
			[0.0, k, "act", "chest_thump", 1.6]]}),
		s.say(quyen, "LÃ QUYỀN", "Tùng. Xử nó đi. Như mày đã xử đời nó.", -0.3, {"b": k, "do": [
			[0.3, quyen, "act", "point", 2.4, k],
			[1.0, tung, "watch", k],
			[1.4, tung, "nod", "down"]]}),
		{"from": V(-5.3, 106.0, -116.2), "to": V(-4.5, 105.9, -116.75), "look": V(3.4, 105.45, -122.6), "fov": 40.0, "who": "DẪN CHUYỆN", "text": "Tùng Bạc rút súng. Nòng súng chĩa thẳng vào Khải.", "run": draw_gun, "sfx": "hood", "do": [
			[0.0, tung, "act", ""],
			[0.4, k, "act", "recoil", 1.2],
			[0.6, linh, "draw", "smg"],
			[0.6, linh, "face", tung],
			[0.7, linh, "aim", true]]},
		s.say(tung, "TÙNG BẠC", "Không. Đêm nay tới lượt tao trả nợ.", 0.6, {"run": func(): tung.face_to(quyen.p), "b": quyen, "do": [
			[0.3, k, "watch", tung],
			[0.5, quyen, "act", "hands_up"]]}),
		s.say(tung, "TÙNG BẠC", "Đêm đó tao bỏ chạy, vì tao mà bị bắt thì không còn ai giữ được mạng anh của con nhỏ này.", -0.5, {"b": k, "do": [
			[0.8, tung, "watch", k],
			[1.0, linh, "watch", tung],
			[3.0, linh, "aim", false],
			[3.8, linh, "holster"],
			[4.4, linh, "nod", "down"]]}),
		# anh em gặp lại
		{"from": V(-0.7, 106.0, -119.2), "to": V(-1.4, 105.75, -120.4), "look": V(-3.8, 105.35, -123.2), "who": "LINH", "text": "Anh Phong!", "talk": linh, "b": phong, "dur": 5.0, "do": [
			[0.0, linh, "act", "gasp", 0.8],
			[0.0, phong, "walk", Vector2(-3.8, -123.4), 2.4, linh],
			[0.7, linh, "walk", Vector2(-3.8, -122.94), 3.6, phong],
			[2.7, linh, "hug", phong, 2.2]]},
		s.say(phong, "PHONG", "Én. Em tới trễ năm năm đó.", 0.25, {"b": linh, "cam": "two", "do": [
			[0.0, linh, "step", Vector2(-3.8, -122.7), 0.5],
			[0.5, phong, "act", "reach", 2.0, linh]]}),
		s.say(k, "KHẢI", "Mày nín thinh năm năm trời?", -0.35, {"b": tung, "dur": 4.6, "do": [
			[0.0, k, "walk", Vector2(1.4, -121.6), 2.0, tung],
			[2.8, k, "act", "open", 1.6]]}),
		s.say(tung, "TÙNG BẠC", "Giữ được một mạng người, mất một thằng bạn. Tao tính là lỗ.", 0.3, {"b": k, "do": [
			[0.0, tung, "aim", false],
			[0.1, tung, "holster"],
			[0.2, tung, "face", k],
			[0.8, tung, "act", "sad", 2.2],
			[3.3, tung, "act", "shrug", 1.4]]}),
		s.say(quyen, "LÃ QUYỀN", "Sổ đen nằm trong tay tụi bây thì sao? Tiền của tao mua được cả đài truyền hình.", 0.15, {"b": k, "cam": "low", "do": [
			[0.0, quyen, "act", "laugh", 1.7],
			[0.2, quyen, "face", k],
			[1.9, quyen, "act", "open", 2.2],
			[4.3, quyen, "act", "back"]]}),
		{"from": V(-3.0, 107.6, -106.5), "to": V(-0.6, 106.3, -114.2), "look": V(1.4, 105.4, -121.6), "who": "DẪN CHUYỆN", "text": "Quyển sổ đang ở trong tay Khải.", "dur": 4.5, "do": [
			[0.0, k, "face", Vector2(-0.6, -114.2)],
			[0.0, k, "prop", "R", "book"],
			[0.3, k, "act", "show"]]},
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
		var boss2 := s.actor("quyen", 0, -99.0, 0.0)
		var cops := [s.actor("sec", -0.85, -99.9, 0.0), s.actor("sec", 0.85, -99.9, 0.0)]
		await cine([
			{"time": 6.4, "from": V(20, 4.2, 272), "to": V(20, 2.6, 283), "look": V(20, 2, 330), "who": "DẪN CHUYỆN", "text": "Bảy giờ sáng, cả Vịnh Rồng mở điện thoại đọc cùng một quyển sổ.", "fade": true, "dur": 6.0, "do": [
				[0.0, a, "holster"],
				[0.0, b, "holster"],
				[0.0, a, "prop", "R", "phone"],
				[0.0, b, "prop", "R", "phone"],
				[0.0, a, "act", "look_phone"],
				[0.3, b, "act", "look_phone"]]},
			{"from": V(4.5, 2.1, -90.0), "to": V(3.0, 1.9, -90.8), "look": V(0, 1.1, -97.0), "look_to": V(0, 34, -112), "hold": 0.6, "who": "DẪN CHUYỆN", "text": "Lã Quyền bị còng tay ngay sảnh tòa tháp của chính mình. Xóm Chài không mất một viên gạch.", "fade": true, "dur": 6.5, "do": [
				[0.0, boss2, "act", "cuffed"],
				[0.0, boss2, "walk", Vector2(0, -95.2), 0.5],
				[0.0, cops[0], "walk", Vector2(-0.75, -95.9), 0.5],
				[0.0, cops[1], "walk", Vector2(0.75, -95.9), 0.5]]},
			s.say(b, "LINH", "Giờ làm gì, tay lái?", -0.5, {"fade": true, "b": a, "do": [
				[0.0, a, "prop", "R", ""],
				[0.0, b, "prop", "R", ""],
				[0.0, a, "act", ""],
				[0.0, b, "act", ""],
				[0.0, b, "walk", Vector2(19.9, 291), 0.8, a],
				[1.4, b, "act", "hips"]]}),
			s.say(a, "KHẢI", "Ăn hủ tiếu.", 0.5, {"b": b, "do": [
				[0.0, a, "act", "shrug", 1.6],
				[1.5, b, "nod", "shake"]]}),
			{"from": V(24, 3, 284), "to": V(44, 30, 230), "look": V(20, 1.6, 291), "look_to": V(0, 20, 80), "who": "DẪN CHUYỆN", "text": "KẾT THÚC: ÁNH SÁNG.", "dur": 6.0, "do": [
				[0.0, b, "act", ""],
				[0.0, a, "walk", Vector2(18.9, 281.0), 1.1],
				[0.2, b, "walk", Vector2(19.9, 281.4), 1.1]]},
		])
	elif pick == 1:
		var phong2 := s.actor("phong", 20.3, 299.4, PI)
		await cine([
			{"time": 1.2, "from": V(28, 3, 283), "to": V(24, 2.4, 286), "look": V(20, 1.6, 292), "who": "LINH", "text": "Đừng nhìn lại.", "fade": true, "talk": b, "dur": 4.8, "do": [
				[0.0, a, "holster"],
				[0.0, b, "holster"],
				[0.0, a, "prop", "L", "bag"],
				[0.0, b, "prop", "L", "bag"],
				[0.0, phong2, "act", "wave"],
				[0.3, a, "walk", Vector2(19.2, 296.2), 1.0],
				[0.3, b, "walk", Vector2(21.0, 296.2), 1.0]]},
			s.say(a, "KHẢI", "Cô đang nhìn lại kìa.", 0.5, {"b": b, "do": [
				[0.0, phong2, "act", ""],
				[0.0, b, "face", Vector2(20, 200)],
				[0.5, a, "act", "point", 1.6, b]]}),
			{"from": V(20, 8, 300), "to": V(20, 46, 370), "look": V(0, 30, 40), "who": "DẪN CHUYỆN", "text": "Ba người và ba trăm tỷ biến mất trước khi trời sáng. Hôm sau, Cô Sáu nhận được một thùng tiền không đề tên.", "dur": 7.0},
			{"from": V(40, 112, -80), "to": V(26, 116, -96), "look": V(0, 105, -124), "who": "DẪN CHUYỆN", "text": "KẾT THÚC: CHUYẾN XE ĐÊM. Tòa tháp vẫn sáng đèn, nhưng trên đỉnh không còn ai.", "fade": true, "dur": 6.5},
		])
	else:
		s.place(k, 0, -115, 0, R)
		s.place(linh, 0.4, -105, PI)
		await cine([
			s.say(linh, "LINH", "Anh vừa biến thành đúng thứ mình leo lên để hạ.", 0.4, {"time": 18.8, "fade": true, "cam": "close", "do": [
				[0.0, linh, "watch", V(0, 105.8, -115)],
				[1.4, linh, "nod", "shake"]]}),
			s.say(k, "KHẢI", "Phải có người giữ cái thành phố này.", 0.3, {"do": [
				[0.0, k, "act", "back"]]}),
			{"from": V(8, 108, -98), "to": V(22, 120, -72), "look": V(0, 105.6, -116), "who": "DẪN CHUYỆN", "text": "Vịnh Rồng có ông chủ mới. Đèn vẫn sáng suốt đêm.", "dur": 6.0, "do": [
				[0.0, k, "walk", Vector2(0, -110.4), 0.7],
				[0.5, linh, "walk", Vector2(3.5, -92), 1.0]]},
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
