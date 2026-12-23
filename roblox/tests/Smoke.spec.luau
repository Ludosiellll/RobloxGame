--!strict
return function(t: any)
	t.test("eq compares tables deeply", function()
		t.eq({ a = { 1, 2 } }, { a = { 1, 2 } })
	end)
end
