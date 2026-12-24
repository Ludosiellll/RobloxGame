local Kits=require("../src/shared/data/Kits") local Things=require("../src/shared/data/Things") local Nouns=require("../src/shared/data/Nouns") local Traits=require("../src/shared/data/Traits")
local Recipe=require("../src/shared/Recipe") local Lexicon=require("../src/shared/core/Lexicon")
local kits:any=Kits
local got={ru={},en={}} local ids={ru={},en={}}
local function lang(s) return if s:find("[\128-\255]") then "ru" else "en" end
local function try(w,l,pre) local f=Recipe.build(Recipe.new(pre..w)) 
 if f.id and pre=="" then ids[l][f.id]=ids[l][f.id] or w end for _,k in f.kit do got[l][k]=got[l][k] or (pre..w) end return f end
for _,x in Nouns do for _,s in x.stems do local l=lang(s) local w=s:gsub("-"," ") local f=try(w,l,"") if f.id~=x.id then print("NOUN stem",x.id,s,"->",f.id) end end end
for _,x in Traits.all do for _,s in x.stems do local l=lang(s) local w=s:gsub("-"," ") try(w,l,"")
 local f=try(w,l,if l=="ru" then "кот с " else "cat with ") 
 if x.slot=="item" and x.kit[1] and not table.find(f.kit,x.kit[1]) then print("ITEM with",x.id,x.kit[1],s,"->",table.concat(f.kit,",")) end
 local g=try(w,l,"") if x.slot=="item" and x.kit[1] and kits[x.kit[1]] and kits[x.kit[1]].new and not table.find(g.kit,x.kit[1]) then print("  alone",x.kit[1],s,"->",g.id,table.concat(g.kit,",")) end
 local h=try("cat",l,if l=="en" then w.." " else "кот в ") end end
for k in kits do if not got.ru[k] or not got.en[k] then print("kit",k,kits[k].new,got.ru[k],got.en[k]) end end
for k in Things::any do if not ids.ru[k] or not ids.en[k] then print("thing",k,ids.ru[k],ids.en[k]) end end
