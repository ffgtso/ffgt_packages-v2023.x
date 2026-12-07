-- SPDX-License-Identifier: Apache-2.0
local M = {}

-- The existing wizard validation, shared by the form and both overviews.
-- https://gist.github.com/james2doyle/67846afd05335822c149
function M.validate(address)
	if type(address) ~= 'string' or address:find('%c') then
		return nil, 'Email pattern test failed'
	end
	local local_part, domain = address:match('^(.+)@([^@]+)$')
	if not local_part then return nil, 'Invalid @ symbol usage' end
	if #local_part > 64 then return nil, 'Local name must be less than 64 characters' end
	if #domain > 253 then return nil, 'Domain must be less than 253 characters' end
	local quote = local_part:find('"', 1, true)
	if quote and quote > 1 then return nil, 'Invalid usage of quotes' end
	if not quote and local_part:find('[%s<>]') then return nil, 'Local name is invalid' end
	if local_part:find('@', 1, true) and not quote then
		return nil, 'Invalid @ symbol usage in local part'
	end
	if domain:find('[%s<>/]') then return nil, 'Domain is invalid' end
	if not domain:find('.', 1, true) then return nil, 'No TLD found in domain' end
	if domain:find('..', 1, true) then return nil, 'Too many periods in domain' end
	if local_part:find('..', 1, true) then return nil, 'Too many periods in local part' end
	return true
end

function M.link(address)
	local urlencode = require('gluon.web.http.protocol').urlencode
	local pcdata = require('gluon.web.util').pcdata
	local local_part, domain = address:match('^(.+)@([^@]+)$')
	return string.format('<a href="mailto:%s@%s">%s</a>',
		urlencode(local_part), urlencode(domain), pcdata(address))
end

return M
