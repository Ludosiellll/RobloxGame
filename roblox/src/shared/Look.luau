--!strict
-- Цвета и общий свет. Палитра от моржа: охра, тёмно-коричневая кожа, сланцевый синий, тёмная бирюза,
-- кремовый канат, немного золота. Настроение по частям захода меняет клиент (Mood).

local function hex(value: number): Color3
	return Color3.fromRGB(value // 65536, value // 256 % 256, value % 256)
end

local Look = {}

Look.color = {
	ink = hex(0x17131C), -- контур, щели
	shade = hex(0x3A3350), -- сине-фиолетовая тень
	ochre = hex(0xD19A3E),
	ochreDark = hex(0x9A6A2C),
	plank = hex(0xA87445), -- дерево на свету
	plankDark = hex(0x8F6039),
	hull = hex(0x6E4A34), -- обшивка стен
	hullDark = hex(0x553729),
	leather = hex(0x4A3026),
	slate = hex(0x5F7183),
	slateDark = hex(0x3F4D5C),
	teal = hex(0x2C5A5C),
	tealDark = hex(0x173A40),
	rope = hex(0xEBDDBB),
	ropeDark = hex(0xBDA67C),
	gold = hex(0xE9B73F),
	ember = hex(0xFF9A3D), -- огонь в печи
	glow = hex(0x8FE3D6), -- медузы, стёкла иллюминаторов
	sand = hex(0xD9C08C),
	stone = hex(0x7F8790),
}

-- Рисунок света лежит в текстурах, поэтому освещение ровное: высокий общий свет и одно солнце с тенью.
-- Крыша и стены тень не бросают (Build), так что солнце светит и внутрь дома.
-- ShadowSoftness здесь нет нарочно: со стилем Soft движок её не читает.
Look.lighting = {
	Ambient = Color3.fromRGB(180, 172, 176),
	OutdoorAmbient = Color3.fromRGB(180, 172, 176),
	Brightness = 1.5,
	ColorShift_Top = Color3.fromRGB(0, 0, 0),
	ColorShift_Bottom = Color3.fromRGB(0, 0, 0),
	EnvironmentDiffuseScale = 0,
	EnvironmentSpecularScale = 0,
	ExposureCompensation = 0,
	GlobalShadows = true,
	GeographicLatitude = 20,
	ClockTime = 13.5,
	FogColor = Color3.fromRGB(150, 178, 184),
	FogStart = 260,
	FogEnd = 900,
} :: { [string]: any }

return Look
