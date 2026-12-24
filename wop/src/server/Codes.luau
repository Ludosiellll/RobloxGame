--!strict
-- Промокоды: заглавными буквами, till — до какого дня (по Гринвичу) включительно. Клиент этого файла не видит.
export type Code = { till: string, tokens: number?, shadow: number? }
return {
	WAR = { till = "2027-03-31", tokens = 300 },
	ROOFTOP = { till = "2027-02-28", tokens = 250, shadow = 1 },
} :: { [string]: Code }
