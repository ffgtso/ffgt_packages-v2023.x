-- From the repository root: lua 4830-mapped-email/tests/test_mapping.lua [path/to/mapped_email]
local dir = arg[0]:match('^(.*)tests/[^/]+$')
package.path = dir .. 'luasrc/usr/lib/lua/?.lua;' .. package.path
local mapped_email = require 'mapped_email'
local suffix = '@contacts.4830.org'
local command = arg[1]

local function shell_quote(value)
	return "'" .. value:gsub("'", "'\\''") .. "'"
end

local function check_map(input, expected)
	assert(mapped_email.map(input) == expected, input)
	if command then
		local process = assert(io.popen(shell_quote(command) .. ' ' .. shell_quote(input)))
		local output = process:read('*a')
		assert(process:close())
		assert(output == (input == '' and '' or expected .. '\n'), input)
	end
end

local function check_roundtrip(address, alias)
	assert(mapped_email.is_alias(alias))
	assert(mapped_email.encode(address) == alias)
	assert(mapped_email.encode(alias) == alias)
	assert(mapped_email.decode(alias) == address)
	assert(mapped_email.decode(address) == address)
	check_map(address, alias)
	check_map(alias, address)
	check_map(alias:sub(1, -#suffix - 1), address)
end

check_roundtrip('Knoten.GT+42@example.net', 'Xhesoh_TG*?$/odmawfo_hos' .. suffix)
check_roundtrip('team/ops@example.org', 'soma/2Fewt/40odmawfo_euc/' .. suffix)

for _, plain in ipairs({
	'a_b-c=2@example.org', "O'Neil&info%25@example.net", 'grün@example.org',
	'post@contacts.4830.org.example', '"two@@signs"@example.org',
}) do
	local stored = assert(mapped_email.encode(plain))
	check_roundtrip(plain, stored)
end

local atom = "^[a-zA-Z0-9!#$%%&'*+/%-=?%^_`{|}~]+$"
for _, plain in ipairs({
	'/ops@example.org', 'ops/@example.org', '//a///b//@example.org', 'a/2f/40%2F@example.org',
	"_a__b/9+o'neil@example.net", '"ops/@night shift"@example.org',
	'früh/spät@example.org', 'a/b@contacts.4830.org.example',
}) do
	local alias = assert(mapped_email.encode(plain))
	local payload = alias:sub(1, -#suffix - 1)
	assert(payload:match(atom) and payload:sub(-1) == '/')
	check_roundtrip(plain, alias)
end

-- The old C encoder left this value without the alias domain.
local old = 'soma@ewt/odmawfo_euc'
check_map(old, 'team/ops@example.org')
assert(mapped_email.decode(old) == 'team/ops@example.org')
assert(mapped_email.encode(mapped_email.decode(old)) == 'soma/2Fewt/40odmawfo_euc/' .. suffix)
local internal = 'support' .. suffix
assert(mapped_email.encode(internal) == mapped_email.map(internal))
assert(mapped_email.decode(mapped_email.encode(internal)) == internal)
assert(mapped_email.encode('ops@example.org/inbox') == nil)
assert(mapped_email.encode('ops/\n@example.org') == nil)
for _, hex in ipairs({'00', '0A', '0D', '7F'}) do
	local invalid = 'x/2F/40/' .. hex .. '/' .. suffix
	local result = mapped_email.map(invalid)
	assert(not result:find('%c'))
	check_map(invalid, result)
end
assert(mapped_email.encode(nil) == nil)
assert(mapped_email.decode(nil) == nil)
assert(mapped_email.encode('') == '')
assert(mapped_email.decode('') == '')
check_map('', '')
