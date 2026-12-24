--!strict
-- Из чего сделан боец: какими кусками крошится, как они летят и каким звуком отвечает удар.
export type Chip = {
	shape: string, mat: Enum.Material, size: Vector3, spread: number, -- spread: насколько куски разные
	speed: number, up: number, grav: number, drag: number, bounce: number, life: number, spin: number,
	flutter: boolean?, along: boolean?, trans: number?, splat: boolean?, color: string?, -- along: вытянут по полёту; splat: расплющится об пол
}
export type Kind = { sound: string, main: Chip, extra: Chip?, n: number }

local M, v = Enum.Material, Vector3.new
local SPARK: Chip = { shape = "box", mat = M.Neon, size = v(0.05, 0.05, 0.42), spread = 0.6, speed = 13, up = 4, grav = 22, drag = 1.5, bounce = 0.4, life = 0.34, spin = 0, along = true, color = "#ffd98a" }

local STUFF: { [string]: Kind } = {
	skin = { sound = "hit_skin", n = 10, main = { shape = "ball", mat = M.SmoothPlastic, size = v(0.2, 0.2, 0.2), spread = 0.6, speed = 8, up = 5, grav = 26, drag = 0.6, bounce = 0.45, life = 0.7, spin = 6 } },
	fur = { sound = "hit_fur", n = 12, main = { shape = "box", mat = M.Fabric, size = v(0.07, 0.07, 0.38), spread = 0.5, speed = 6, up = 4, grav = 7, drag = 2.4, bounce = 0, life = 1, spin = 4, flutter = true } },
	metal = { sound = "hit_metal", n = 12, main = SPARK, extra = { shape = "wedge", mat = M.Metal, size = v(0.12, 0.26, 0.3), spread = 0.5, speed = 8, up = 5, grav = 34, drag = 0.2, bounce = 0.35, life = 1.1, spin = 14 } },
	gold = { sound = "hit_gold", n = 12, main = { shape = "cyl", mat = M.Metal, size = v(0.06, 0.3, 0.3), spread = 0.2, speed = 8, up = 7, grav = 30, drag = 0.2, bounce = 0.55, life = 1.3, spin = 16, color = "#ffc52e" }, extra = SPARK },
	wood = { sound = "hit_wood", n = 13, main = { shape = "box", mat = M.Wood, size = v(0.08, 0.13, 0.62), spread = 0.6, speed = 9, up = 5, grav = 24, drag = 0.7, bounce = 0.25, life = 1.1, spin = 13 } },
	ice = { sound = "hit_ice", n = 13, main = { shape = "wedge", mat = M.Ice, size = v(0.13, 0.36, 0.3), spread = 0.7, speed = 9, up = 5, grav = 28, drag = 0.2, bounce = 0.3, life = 1.2, spin = 11, trans = 0.18 } },
	glass = { sound = "hit_glass", n = 14, main = { shape = "wedge", mat = M.Glass, size = v(0.04, 0.36, 0.32), spread = 0.8, speed = 10, up = 5, grav = 30, drag = 0.2, bounce = 0.2, life = 1.1, spin = 14, trans = 0.35 } },
	stone = { sound = "hit_stone", n = 11, main = { shape = "box", mat = M.Slate, size = v(0.3, 0.24, 0.28), spread = 0.7, speed = 7, up = 5, grav = 36, drag = 0.1, bounce = 0.25, life = 1.2, spin = 8 }, extra = { shape = "ball", mat = M.Slate, size = v(0.12, 0.12, 0.12), spread = 0.6, speed = 10, up = 6, grav = 36, drag = 0.1, bounce = 0.4, life = 0.9, spin = 0 } },
	cloth = { sound = "hit_cloth", n = 10, main = { shape = "box", mat = M.Fabric, size = v(0.32, 0.05, 0.26), spread = 0.6, speed = 7, up = 6, grav = 6, drag = 2.6, bounce = 0, life = 1.5, spin = 5, flutter = true }, extra = { shape = "ball", mat = M.Fabric, size = v(0.17, 0.17, 0.17), spread = 0.5, speed = 6, up = 5, grav = 9, drag = 2.2, bounce = 0, life = 1.1, spin = 2, color = "#fffaf0" } },
	paper = { sound = "hit_paper", n = 12, main = { shape = "box", mat = M.SmoothPlastic, size = v(0.38, 0.05, 0.28), spread = 0.4, speed = 7, up = 6, grav = 4, drag = 2.8, bounce = 0, life = 1.7, spin = 5, flutter = true } },
	rubber = { sound = "hit_rubber", n = 9, main = { shape = "ball", mat = M.SmoothPlastic, size = v(0.22, 0.22, 0.22), spread = 0.6, speed = 9, up = 8, grav = 26, drag = 0.1, bounce = 0.86, life = 1.6, spin = 0 } },
	wet = { sound = "hit_wet", n = 13, main = { shape = "ball", mat = M.Glass, size = v(0.2, 0.2, 0.2), spread = 0.8, speed = 8, up = 6, grav = 28, drag = 0.2, bounce = 0, life = 1.1, spin = 0, splat = true, trans = 0.15 } },
	food = { sound = "hit_food", n = 12, main = { shape = "box", mat = M.SmoothPlastic, size = v(0.2, 0.16, 0.2), spread = 0.7, speed = 7, up = 6, grav = 28, drag = 0.3, bounce = 0.3, life = 1.1, spin = 9 } },
	bone = { sound = "hit_bone", n = 10, main = { shape = "cyl", mat = M.SmoothPlastic, size = v(0.42, 0.12, 0.12), spread = 0.6, speed = 8, up = 6, grav = 26, drag = 0.3, bounce = 0.4, life = 1.1, spin = 13, color = "#fff1da" } },
	lava = { sound = "hit_lava", n = 12, main = { shape = "ball", mat = M.Neon, size = v(0.22, 0.22, 0.22), spread = 0.8, speed = 7, up = 7, grav = 22, drag = 0.4, bounce = 0, life = 1.1, spin = 0, splat = true, color = "#ff6a2b" }, extra = { shape = "box", mat = M.Slate, size = v(0.26, 0.2, 0.24), spread = 0.6, speed = 7, up = 5, grav = 32, drag = 0.1, bounce = 0.2, life = 1.1, spin = 9, color = "#3a2622" } },
	pixel = { sound = "glitch", n = 14, main = { shape = "box", mat = M.Neon, size = v(0.17, 0.17, 0.17), spread = 0, speed = 7, up = 5, grav = 0, drag = 2.2, bounce = 0, life = 0.7, spin = 0 } },
	cloud = { sound = "normal", n = 10, main = { shape = "ball", mat = M.SmoothPlastic, size = v(0.4, 0.4, 0.4), spread = 0.6, speed = 5, up = 3, grav = -2, drag = 3, bounce = 0, life = 0.8, spin = 0, color = "#ffffff" } },
	leaf = { sound = "hit_leaf", n = 12, main = { shape = "box", mat = M.SmoothPlastic, size = v(0.22, 0.05, 0.36), spread = 0.5, speed = 6, up = 6, grav = 5, drag = 2.4, bounce = 0, life = 1.6, spin = 6, flutter = true, color = "#6fbf45" } },
}

-- слово-материал бойца → чем крошится
local OF: { [string]: string } = {
	iron = "metal", steel = "metal", silver = "metal", bronze = "metal", copper = "metal", metal = "metal", gold = "gold", diamond = "glass", crystal = "glass", glass = "glass", ice = "ice", snow = "cloud", cloud = "cloud", foam = "cloud",
	stone = "stone", brick = "stone", concrete = "stone", marble = "stone", clay = "stone", porcelain = "stone", sand = "stone", mud = "wet", wood = "wood", paper = "paper", cardboard = "paper", rubber = "rubber", plastic = "rubber", bubblegum = "rubber",
	cloth = "cloth", wool = "cloth", leather = "cloth", plush = "cloth", fur = "fur", lava = "lava", fire = "lava", slime = "wet", jelly = "wet", water = "wet", chocolate = "food", candy = "food", cheese = "food", food = "food",
	bone = "bone", neon = "pixel", pixel = "pixel", hologram = "pixel", leaf = "leaf", skin = "skin",
}
local PLAN: { [string]: string } = { biped = "skin", beast = "fur", dragon = "stone", bird = "fur", serpent = "skin", blob = "wet", machine = "metal", thing = "rubber" }

local Stuff = { all = STUFF, spark = SPARK }
function Stuff.key(f: any): string
	local tags = f.tags or {}
	return OF[f.mat or ""] or OF[f.stuff or ""] or (if tags.food then "food" elseif tags.robot or tags.tech then "metal" elseif tags.skeleton then "bone" else PLAN[f.plan]) or "skin"
end
function Stuff.of(f: any): Kind
	return STUFF[Stuff.key(f)]
end
return Stuff
