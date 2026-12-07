--[[
Copyright 2008 Steven Barth <steven@midlink.org>
Copyright 2008 Jo-Philipp Wich <xm@leipzig.freifunk.net>

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

	http://www.apache.org/licenses/LICENSE-2.0
]]--

package 'ffgt-config-mode-wizard'

local mapped_email = require 'mapped_email'
local contact_info = require 'ffgt.contact'
local uci = require('simple-uci').cursor()
local config = 'gluon-node-info'
local pkg = 'ffgt-config-mode-wizard'

local function action_contact(http, renderer)
	local step = tonumber(http:getenv('REQUEST_METHOD') == 'POST' and http:formvalue('step')) or 1
	local owner = uci:get_first(config, 'owner')

	if step == 1 then
		local stored = owner and uci:get(config, owner, 'contact')
		renderer.render_layout('admin/contact', {contact = mapped_email.decode(stored)}, pkg)
	elseif step > 1 then
		local input = (http:formvalue('contact') or ''):match('^%s*(.-)%s*$')
		local alias = mapped_email.encode(input)
		local contact = alias and mapped_email.decode(alias) or input
		local valid, err = contact_info.validate(contact)
		if not valid or not alias then
			renderer.render_layout('admin/contact', {
				contact = input,
				error_message = err or 'This address cannot be mapped to a contact alias.',
			}, pkg)
			return
		end

		owner = owner or assert(uci:section(config, 'owner'))
		assert(uci:set(config, owner, 'contact', alias))
		assert(uci:commit(config))
		renderer.render_layout('admin/contact_done', {contact = contact}, pkg)
	end
end

entry({'admin', 'contact'}, call(action_contact), _('Contact'), 3)
