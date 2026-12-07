-- SPDX-License-Identifier: BSD-2-Clause
-- SPDX-FileCopyrightText: 2026 Kai 'wusel' Siering <wusel+src@uu.org>
-- Must not be used outside an 4830.org-firmware and/or to decipher contact
-- details from data provided by 4830.org e. V.
local M = {}
local suffix = '@contacts.4830.org'

-- Keep the byte substitutions in sync with src/mapped_email.c.
local source = 'qmvzjypkhtxanrslfgeuicwobdABCDEFGHIJKLMNOPQRSTUVWXYZ-.@+=_/*0123456789!#$&?^{|}~'
local target = 'zabqkiwjnsdmhutflcorygpevxNOPQRSTUVWXYZABCDEFGHIJKLM=_/*-.@+!#$&?^{|}~0123456789'
local replacements = {}
for i = 1, #source do
	replacements[source:sub(i, i)] = target:sub(i, i)
end

-- A classic alias cannot end in '/' before the suffix (empty original domain).
-- In marked aliases, use the classic substitution where it yields ASCII atext.
-- Reserve '/' as an escape and write other original bytes as /HH in hex.
local atom = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+-=?^_`{|}~"

local function encode_slash_byte(c)
	local mapped = replacements[c] or c
	if atom:find(mapped, 1, true) then return mapped end
	return string.format('/%02X', c:byte())
end

local function decode_slash_alias(body)
	if body:sub(-1) ~= '/' then return nil end
	local out, i = {}, 1
	local slash, at = false, false
	while i < #body do
		local c = body:sub(i, i)
		if c == '/' then
			local hex = body:sub(i + 1, i + 2)
			if not hex:match('^%x%x$') then return nil end
			c = string.char(tonumber(hex, 16))
			if c:match('%c') then return nil end
			slash = slash or c == '/'
			at = at or c == '@'
			i = i + 3
		else
			if not atom:find(c, 1, true) then return nil end
			c = replacements[c] or c
			i = i + 1
		end
		out[#out + 1] = c
	end
	if slash and at then return table.concat(out) end
end

function M.is_alias(value)
	if type(value) ~= 'string' then return false end
	local at = value:find('@', 1, true)
	return at ~= nil and at > 1 and value:sub(at) == suffix
end

-- Bidirectional command-line semantics, also accepting a bare alias local part.
function M.map(value)
	if not value or value == '' then return value end
	local at = value:find('@', 1, true)
	local alias = at and value:sub(at) == suffix
	-- A slash after the last '@' belongs to an old, unsuffixed CLI result.
	if not alias and at and value:match('/[^/]*@[^@/]*$') and not value:find('%c') then
		return (value:gsub('.', encode_slash_byte)) .. '/' .. suffix
	end
	local body = alias and value:sub(1, at - 1) or value
	if not at or alias then
		local plain = decode_slash_alias(body)
		if plain then return plain end
	end
	local mapped = body:gsub('.', replacements)
	if mapped:find('@', 1, true) then return mapped end
	return mapped .. suffix
end

function M.decode(value)
	if M.is_alias(value) then return M.map(value) end
	-- The old C program omitted the suffix for slash addresses. The mapped
	-- domain follows the last slash and its original dot is an underscore.
	if type(value) == 'string' and value:match('@[^@]*/[^@/]+_[^@/]+$') then
		return M.map(value)
	end
	return value -- includes unset and legacy plaintext contacts
end

function M.encode(value)
	if type(value) ~= 'string' or value == '' then return value end
	if value:find('%c') then return nil end
	if M.is_alias(value) and value:find('/', 1, true) then return value end
	if not value:match('@[^@/]+$') then return nil end
	return M.map(value)
end

return M
